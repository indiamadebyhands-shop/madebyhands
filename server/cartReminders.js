const { clean, deviceTokens, sendToDevices } = require('./push');

const HOUR_MS = 60 * 60 * 1000;
/** A cart is "forgotten" once nothing has happened to it for this long. */
const IDLE_MS = 24 * HOUR_MS;
/** Carts older than this are left alone: the moment has passed. */
const MAX_AGE_MS = 7 * 24 * HOUR_MS;
/** At most this many carts are handled per run. */
const BATCH = 300;

function millis(value) {
  if (!value) return null;
  if (typeof value.toMillis === 'function') return value.toMillis();
  if (value instanceof Date) return value.getTime();
  return Number.isFinite(value) ? value : null;
}

/**
 * True when a cart summary should get its (single) reminder now: nothing
 * happened for a day, it is not ancient, and this version of the cart has not
 * been reminded about yet. A changed cart gets a new `updatedAt`, so it can be
 * reminded about once more; merely reopening the app does not.
 */
function isDue(data, nowMs) {
  const seen = millis(data.lastSeenAt);
  const updated = millis(data.updatedAt);
  const reminded = millis(data.reminderSentAt);
  if (seen === null || updated === null) return false;
  if (nowMs - seen < IDLE_MS || nowMs - seen > MAX_AGE_MS) return false;
  return reminded === null || reminded < updated;
}

/** The notification text for a cart summary. */
function reminderMessage(data) {
  const count = Math.max(1, Number(data.itemCount) || 1);
  const name = clean(data.firstItemName, 60);
  if (!name) {
    return {
      title: 'Your cart is waiting',
      body: count === 1
        ? 'You left an item in your cart. Ready to check out?'
        : `You left ${count} items in your cart. Ready to check out?`,
    };
  }
  const more = count - 1;
  return {
    title: 'Your cart is waiting',
    body: more > 0
      ? `${name} and ${more} more ${more === 1 ? 'item is' : 'items are'} still in your cart. Ready to check out?`
      : `${name} is still in your cart. Ready to check out?`,
  };
}

/**
 * Sends one reminder push per forgotten cart and records it, so the same cart
 * is never reminded about twice. Returns counts for the log.
 */
async function runCartReminders({ admin, firestore, now = new Date() }) {
  const nowMs = now.getTime();
  const snapshot = await firestore
    .collection('cart_snapshots')
    .where('lastSeenAt', '<=', new Date(nowMs - IDLE_MS))
    .where('lastSeenAt', '>=', new Date(nowMs - MAX_AGE_MS))
    .limit(BATCH)
    .get();

  const result = { checked: snapshot.docs.length, due: 0, sent: 0, failed: 0, noDevice: 0 };
  for (const doc of snapshot.docs) {
    const data = doc.data();
    if (!isDue(data, nowMs)) continue;
    result.due += 1;
    try {
      const devices = await deviceTokens(firestore, [doc.id]);
      if (devices.length === 0) {
        result.noDevice += 1;
      } else {
        const { title, body } = reminderMessage(data);
        const outcome = await sendToDevices(admin, devices, {
          title,
          body,
          data: { category: 'cart', targetId: '' },
        });
        result.sent += outcome.sent;
        result.failed += outcome.failed;
      }
      // Recorded either way: a cart with no device is not retried every day.
      await doc.ref.update({ reminderSentAt: now });
    } catch (error) {
      console.warn('cart-reminders: one cart failed:', error.message || error);
    }
  }
  return result;
}

module.exports = { IDLE_MS, MAX_AGE_MS, isDue, reminderMessage, runCartReminders };
