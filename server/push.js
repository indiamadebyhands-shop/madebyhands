const { ADMIN_ROLES, SUPER_ADMIN_EMAILS } = require('./admin');

const ANDROID_CHANNEL_ID = 'high_importance_channel';
const MAX_TITLE = 100;
const MAX_BODY = 400;
const DEAD_TOKEN_CODES = [
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
];

/** Trims and caps a notification string. */
function clean(value, max) {
  return typeof value === 'string' ? value.trim().slice(0, max) : '';
}

/** Firestore `in` queries accept at most 30 values; ours are far fewer. */
async function adminUids(firestore) {
  const uids = new Set();
  const byRole = await firestore.collection('users').where('role', 'in', ADMIN_ROLES).get();
  byRole.docs.forEach((doc) => uids.add(doc.id));
  const byEmail = await firestore.collection('users').where('email', 'in', SUPER_ADMIN_EMAILS).get();
  byEmail.docs.forEach((doc) => uids.add(doc.id));
  return [...uids];
}

/** Every registered device token for [uids], as { token, ref } pairs. */
async function deviceTokens(firestore, uids) {
  const devices = [];
  for (const uid of uids) {
    const snapshot = await firestore.collection('users').doc(uid).collection('devices').get();
    snapshot.docs.forEach((doc) => {
      const token = doc.data().token;
      if (typeof token === 'string' && token) devices.push({ token, ref: doc.ref });
    });
  }
  return devices;
}

function androidOptions() {
  return {
    priority: 'high',
    notification: { channelId: ANDROID_CHANNEL_ID, sound: 'default' },
  };
}

/**
 * Sends one notification to every device in [devices] and deletes the devices
 * whose tokens FCM says are gone (app uninstalled, token rotated).
 * Returns { sent, failed }.
 */
async function sendToDevices(admin, devices, { title, body, data }) {
  if (devices.length === 0) return { sent: 0, failed: 0 };
  let sent = 0;
  let failed = 0;
  // sendEachForMulticast accepts at most 500 tokens per call.
  for (let start = 0; start < devices.length; start += 500) {
    const batch = devices.slice(start, start + 500);
    const result = await admin.messaging().sendEachForMulticast({
      tokens: batch.map((device) => device.token),
      notification: { title, body },
      data,
      android: androidOptions(),
    });
    sent += result.successCount;
    failed += result.failureCount;
    await Promise.all(result.responses.map(async (response, index) => {
      if (!response.success && DEAD_TOKEN_CODES.includes(response.error && response.error.code)) {
        try { await batch[index].ref.delete(); } catch (_) { /* best effort */ }
      }
    }));
  }
  return { sent, failed };
}

/**
 * Best-effort push to one user, or to the admin team when [target] is
 * 'admin'. Used by the API handlers right after they write the matching
 * in-app notification; it never throws, so it can't affect the response.
 */
async function pushTo(admin, firestore, target, { title, message, category, targetId }) {
  try {
    const uids = target === 'admin' ? await adminUids(firestore) : [target];
    const devices = await deviceTokens(firestore, uids);
    await sendToDevices(admin, devices, {
      title: clean(title, MAX_TITLE) || 'MadeByHands',
      body: clean(message, MAX_BODY),
      data: { category: clean(category, 40) || 'general', targetId: clean(targetId, 128) },
    });
  } catch (error) {
    console.warn('Push not sent:', error.message || error);
  }
}

/**
 * Tells one user, or the admin team when [target] is 'admin', both ways: an
 * entry in their in-app notifications and a push. Best-effort: it never
 * throws, and one half failing does not stop the other. Entries land in the
 * creator inbox; [asBuyer] adds them to the buyer inbox too.
 */
async function notify(admin, firestore, target, { title, message, type, category, targetId, asBuyer = false }) {
  const toAdmins = target === 'admin';
  const entry = {
    ...(toAdmins ? { type: 'admin', category } : { creatorUid: target, type }),
    ...(asBuyer ? { userId: target } : {}),
    title,
    message,
    targetId: targetId || '',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    isRead: false,
  };
  const save = async () => {
    try {
      await firestore.collection('notifications').add(entry);
    } catch (error) {
      console.error('In-app notification not saved:', error.message || error);
    }
  };
  await Promise.all([
    save(),
    pushTo(admin, firestore, target, { title, message, category: category || type, targetId }),
  ]);
}

module.exports = {
  notify,
  pushTo,
  ANDROID_CHANNEL_ID, MAX_TITLE, MAX_BODY,
  clean, adminUids, deviceTokens, androidOptions, sendToDevices,
};
