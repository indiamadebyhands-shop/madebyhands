const STORAGE_BUCKET = 'madebyhands-77f87.firebasestorage.app';

/** How long a deleted account can still be restored (Privacy Policy 12.1). */
const GRACE_DAYS = 30;
/** Creator tax and payout records are kept this long (Privacy Policy 12.3). */
const PAYOUT_RECORD_YEARS = 8;
/** At most this many accounts are deleted per run. */
const BATCH = 50;

const CLOSED_STATUSES = ['delivered', 'rejected', 'cancelled', 'canceled'];
const SETTLED_PAYOUTS = ['paid', 'released', 'cancelled'];
/** Kept for PAYOUT_RECORD_YEARS when the creator was ever paid. */
const CREATOR_RECORDS = ['creator_bank_accounts', 'creator_verifications'];

const lower = (value) => String(value || '').trim().toLowerCase();

function toDate(value) {
  if (!value) return null;
  if (typeof value.toDate === 'function') return value.toDate();
  return value instanceof Date ? value : null;
}

/**
 * What the orders say about closing an account: whether something is still
 * open (an order under way, or money owed to the creator), and when the
 * creator was last paid.
 */
function settlement(uid, orders) {
  let isOpen = false;
  let lastPayout = null;
  for (const order of orders) {
    if (!CLOSED_STATUSES.includes(lower(order.status))) isOpen = true;
    if (order.creatorId !== uid || order.isSample === true) continue;
    const payout = lower(order.payoutStatus);
    if (payout === 'paid' || payout === 'released') {
      const paidAt = toDate(order.payoutReleasedAt) || toDate(order.createdAt);
      if (paidAt && (!lastPayout || paidAt > lastPayout)) lastPayout = paidAt;
    } else if (
      lower(order.status) === 'delivered' &&
      lower(order.paymentStatus) === 'paid' &&
      !SETTLED_PAYOUTS.includes(payout)
    ) {
      isOpen = true;
    }
  }
  return { isOpen, lastPayout };
}

function yearsAfter(date, years) {
  const result = new Date(date.getTime());
  result.setFullYear(result.getFullYear() + years);
  return result;
}

async function deleteWhere(firestore, collection, field, uid) {
  const found = await firestore.collection(collection).where(field, '==', uid).get();
  // Recursive: a product's reviews go with it.
  for (const doc of found.docs) await firestore.recursiveDelete(doc.ref);
}

async function setSignIn(admin, uid, disabled) {
  try {
    await admin.auth().updateUser(uid, { disabled });
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
  }
}

/** Deletes one account. Returns 'deleted', 'restored' or 'waiting'. */
async function purgeAccount({ admin, firestore, uid, cutoff, now }) {
  const userRef = firestore.collection('users').doc(uid);
  const orders = firestore.collection('orders');
  const [bought, sold] = await Promise.all([
    orders.where('buyerId', '==', uid).get(),
    orders.where('creatorId', '==', uid).get(),
  ]);
  const { isOpen, lastPayout } = settlement(
    uid,
    [...bought.docs, ...sold.docs].map((doc) => doc.data()),
  );
  if (isOpen) return 'waiting';

  // Close the door first, then look again: the owner may have come back while
  // this was running.
  await setSignIn(admin, uid, true);
  const user = (await userRef.get()).data();
  const requestedAt = toDate(user && user.deletionRequestedAt);
  if (!requestedAt || requestedAt > cutoff) {
    // A suspended account stays locked.
    await setSignIn(admin, uid, Boolean(user && user.isSuspended));
    return 'restored';
  }

  const bucket = admin.storage().bucket(STORAGE_BUCKET);
  await deleteWhere(firestore, 'products', 'creatorUid', uid);
  await deleteWhere(firestore, 'notifications', 'creatorUid', uid);
  await deleteWhere(firestore, 'notifications', 'userId', uid);
  await firestore.collection('cart_snapshots').doc(uid).delete();
  await firestore.collection('creator_profiles').doc(uid).delete();
  await bucket.deleteFiles({ prefix: `products/${uid}/`, force: true });

  const profileFolder = `creator_profiles/${uid}/`;
  const documentsFolder = `${profileFolder}verification/`;
  const [files] = await bucket.getFiles({ prefix: profileFolder });
  for (const file of files) {
    if (lastPayout && file.name.startsWith(documentsFolder)) continue;
    await file.delete({ ignoreNotFound: true });
  }
  for (const name of CREATOR_RECORDS) {
    const ref = firestore.collection(name).doc(uid);
    if (!lastPayout) {
      await ref.delete();
    } else if ((await ref.get()).exists) {
      await ref.update({ retainUntil: yearsAfter(lastPayout, PAYOUT_RECORD_YEARS) });
    }
  }

  await firestore.collection('account_deletions').doc(uid).set({
    uid,
    email: user.email || '',
    role: user.role || '',
    roles: user.roles || [],
    reason: user.deletionReason || '',
    requestedAt: user.deletionRequestedAt,
    deletedAt: now,
  });
  try {
    await admin.auth().deleteUser(uid);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
  }
  // Last, so that a run that fails halfway is picked up again tomorrow.
  await firestore.recursiveDelete(userRef);
  return 'deleted';
}

/** Removes creator records whose retention period is over. */
async function dropExpiredRecords({ admin, firestore, now }) {
  let expired = 0;
  for (const name of CREATOR_RECORDS) {
    const found = await firestore
      .collection(name)
      .where('retainUntil', '<=', now)
      .limit(BATCH)
      .get();
    for (const doc of found.docs) {
      if (name === 'creator_verifications') {
        await admin.storage().bucket(STORAGE_BUCKET).deleteFiles({
          prefix: `creator_profiles/${doc.id}/verification/`,
          force: true,
        });
      }
      await doc.ref.delete();
      expired += 1;
    }
  }
  return expired;
}

/**
 * Deletes the accounts whose 30 days are over. Orders, invoices and support
 * messages stay for the periods the Privacy Policy names. Returns counts for
 * the log.
 */
async function runAccountPurge({ admin, firestore, now = new Date() }) {
  const cutoff = new Date(now.getTime() - GRACE_DAYS * 24 * 60 * 60 * 1000);
  const due = await firestore
    .collection('users')
    .where('deletionRequestedAt', '<=', cutoff)
    .limit(BATCH)
    .get();
  const result = { due: due.docs.length, deleted: 0, restored: 0, waiting: 0, failed: 0 };
  for (const doc of due.docs) {
    try {
      const outcome = await purgeAccount({ admin, firestore, uid: doc.id, cutoff, now });
      result[outcome] += 1;
    } catch (error) {
      result.failed += 1;
      console.warn('purge-accounts: one account failed:', error.message || error);
    }
  }
  result.expiredRecords = await dropExpiredRecords({ admin, firestore, now });
  return result;
}

module.exports = { GRACE_DAYS, runAccountPurge, settlement };
