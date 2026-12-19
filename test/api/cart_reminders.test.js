const assert = require('node:assert/strict');
const { test } = require('node:test');
const { isDue, reminderMessage, runCartReminders } = require('../../server/cartReminders');

const HOUR = 60 * 60 * 1000;
const NOW = new Date('2026-12-20T13:30:00Z');
const ago = (hours) => new Date(NOW.getTime() - hours * HOUR);

test('a cart is due after a quiet day and only once per version', () => {
  const base = { lastSeenAt: ago(25), updatedAt: ago(25) };
  assert.equal(isDue(base, NOW.getTime()), true);
  assert.equal(isDue({ ...base, lastSeenAt: ago(5) }, NOW.getTime()), false);
  assert.equal(isDue({ ...base, lastSeenAt: ago(24 * 8) }, NOW.getTime()), false);
  assert.equal(isDue({ ...base, reminderSentAt: ago(1) }, NOW.getTime()), false);
  // The cart changed after the last reminder: it can be reminded once more.
  assert.equal(
    isDue({ lastSeenAt: ago(25), updatedAt: ago(25), reminderSentAt: ago(60) }, NOW.getTime()),
    true,
  );
  assert.equal(isDue({ itemCount: 1 }, NOW.getTime()), false);
});

test('the message names the first item and counts the rest', () => {
  assert.match(reminderMessage({ itemCount: 1, firstItemName: 'Clay Moon' }).body, /^Clay Moon is still/);
  assert.match(reminderMessage({ itemCount: 3, firstItemName: 'Clay Moon' }).body, /and 2 more items are/);
  assert.match(reminderMessage({ itemCount: 2, firstItemName: 'Clay Moon' }).body, /and 1 more item is/);
  assert.match(reminderMessage({ itemCount: 2 }).body, /2 items/);
  assert.equal(reminderMessage({ itemCount: 1 }).title, 'Your cart is waiting');
});

// ---------------------------------------------------------- Firestore double
function makeFirestore(initial) {
  const carts = new Map(Object.entries(initial.carts));
  const devices = new Map(Object.entries(initial.devices || {}));
  const updates = [];
  const cartDoc = (id) => ({
    id,
    data: () => ({ ...carts.get(id) }),
    ref: {
      async update(data) {
        updates.push({ id, data });
        carts.set(id, { ...carts.get(id), ...data });
      },
    },
  });
  const firestore = {
    collection(name) {
      if (name === 'cart_snapshots') {
        let filters = [];
        const query = {
          where(field, op, value) { filters.push([field, op, value]); return query; },
          limit() { return query; },
          async get() {
            const docs = [...carts.keys()]
              .filter((id) => filters.every(([field, op, value]) => {
                const actual = carts.get(id)[field].getTime();
                return op === '<=' ? actual <= value.getTime() : actual >= value.getTime();
              }))
              .map(cartDoc);
            return { docs };
          },
        };
        return query;
      }
      assert.equal(name, 'users');
      return {
        doc: (uid) => ({
          collection: () => ({
            async get() {
              const tokens = devices.get(uid) || [];
              return {
                docs: tokens.map((token) => ({ data: () => ({ token }), ref: { async delete() {} } })),
              };
            },
          }),
        }),
      };
    },
  };
  return { firestore, updates };
}

function makeAdmin() {
  const sent = [];
  return {
    sent,
    messaging: () => ({
      async sendEachForMulticast(message) {
        sent.push(message);
        return { successCount: message.tokens.length, failureCount: 0, responses: message.tokens.map(() => ({ success: true })) };
      },
    }),
  };
}

test('forgotten carts get one push each and are marked as reminded', async () => {
  const { firestore, updates } = makeFirestore({
    carts: {
      forgotten: { itemCount: 2, firstItemName: 'Clay Moon', lastSeenAt: ago(26), updatedAt: ago(26) },
      fresh: { itemCount: 1, firstItemName: 'Vase', lastSeenAt: ago(2), updatedAt: ago(2) },
      already: { itemCount: 1, firstItemName: 'Lamp', lastSeenAt: ago(30), updatedAt: ago(30), reminderSentAt: ago(5) },
      nodevice: { itemCount: 1, firstItemName: 'Bowl', lastSeenAt: ago(40), updatedAt: ago(40) },
    },
    devices: { forgotten: ['tok-1'], already: ['tok-3'] },
  });
  const admin = makeAdmin();

  const result = await runCartReminders({ admin, firestore, now: NOW });

  assert.equal(admin.sent.length, 1);
  assert.deepEqual(admin.sent[0].tokens, ['tok-1']);
  assert.equal(admin.sent[0].notification.title, 'Your cart is waiting');
  assert.match(admin.sent[0].notification.body, /Clay Moon and 1 more item is/);
  assert.equal(admin.sent[0].data.category, 'cart');
  assert.equal(result.due, 2);
  assert.equal(result.sent, 1);
  assert.equal(result.noDevice, 1);
  assert.deepEqual(updates.map((u) => u.id).sort(), ['forgotten', 'nodevice']);

  // Running again the same day sends nothing new.
  const again = await runCartReminders({ admin, firestore, now: NOW });
  assert.equal(again.due, 0);
  assert.equal(admin.sent.length, 1);
});

test('the cron endpoint stays closed without the right secret', async () => {
  const handler = require('../../api/cart-reminders');
  const reply = () => {
    const res = { statusCode: 0, body: null };
    res.status = (code) => { res.statusCode = code; return res; };
    res.json = (body) => { res.body = body; return res; };
    return res;
  };
  const previous = process.env.CRON_SECRET;
  try {
    delete process.env.CRON_SECRET;
    let res = reply();
    await handler({ headers: {} }, res);
    assert.equal(res.statusCode, 503);

    process.env.CRON_SECRET = 'right-secret';
    res = reply();
    await handler({ headers: { authorization: 'Bearer wrong' } }, res);
    assert.equal(res.statusCode, 401);
    res = reply();
    await handler({ headers: {} }, res);
    assert.equal(res.statusCode, 401);
  } finally {
    if (previous === undefined) delete process.env.CRON_SECRET;
    else process.env.CRON_SECRET = previous;
  }
});
