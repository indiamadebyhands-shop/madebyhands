const assert = require('node:assert/strict');
const { test } = require('node:test');
const { runAccountPurge, settlement } = require('../../server/accountPurge');

const DAY = 24 * 60 * 60 * 1000;
const NOW = new Date('2027-03-01T21:30:00Z');
const ago = (days) => new Date(NOW.getTime() - days * DAY);

/** Firestore, Auth and Storage in memory; `data` maps document path to fields. */
function makeBackend(data, files = []) {
  const docs = new Map(Object.entries(data));
  const auth = { disabled: {}, deleted: [] };
  const stored = new Set(files);
  const ref = (path) => ({
    path,
    id: path.split('/').pop(),
    async get() {
      return { id: this.id, ref: this, exists: docs.has(path), data: () => docs.get(path) };
    },
    async set(value) { docs.set(path, value); },
    async update(value) { docs.set(path, { ...docs.get(path), ...value }); },
    async delete() { docs.delete(path); },
  });
  const collection = (name, filters = []) => {
    const query = {
      doc: (id) => ref(`${name}/${id}`),
      where: (field, op, value) => collection(name, [...filters, [field, op, value]]),
      limit: () => query,
      async get() {
        const depth = name.split('/').length + 1;
        const found = [...docs.keys()].filter((path) =>
          path.startsWith(`${name}/`) &&
          path.split('/').length === depth &&
          filters.every(([field, op, value]) => {
            const actual = docs.get(path)[field];
            if (actual === undefined) return false;
            return op === '==' ? actual === value : actual <= value;
          }));
        return { docs: await Promise.all(found.map((path) => ref(path).get())) };
      },
    };
    return query;
  };
  const drop = (prefix) => stored.forEach((name) => {
    if (name.startsWith(prefix)) stored.delete(name);
  });
  return {
    docs,
    auth,
    stored,
    firestore: {
      collection,
      async recursiveDelete(target) {
        for (const path of [...docs.keys()]) {
          if (path === target.path || path.startsWith(`${target.path}/`)) docs.delete(path);
        }
      },
    },
    admin: {
      auth: () => ({
        async updateUser(uid, { disabled }) { auth.disabled[uid] = disabled; },
        async deleteUser(uid) { auth.deleted.push(uid); },
      }),
      storage: () => ({
        bucket: () => ({
          async deleteFiles({ prefix }) { drop(prefix); },
          async getFiles({ prefix }) {
            return [[...stored].filter((name) => name.startsWith(prefix)).map((name) => ({
              name,
              async delete() { stored.delete(name); },
            }))];
          },
        }),
      }),
    },
  };
}

test('an account is deleted 30 days after the request, and not before', async () => {
  const backend = makeBackend({
    'users/old': { email: 'old@example.com', role: 'buyer', deletionRequestedAt: ago(31), deletionReason: 'Moving' },
    'users/old/addresses/a': { city: 'Jaipur' },
    'users/recent': { role: 'buyer', deletionRequestedAt: ago(29) },
    'users/active': { role: 'buyer' },
    'cart_snapshots/old': { itemCount: 1 },
    'notifications/n1': { userId: 'old' },
    'notifications/n2': { userId: 'active' },
    'orders/o1': { buyerId: 'old', creatorId: 'c', status: 'Delivered', payoutStatus: 'pending', paymentStatus: 'paid' },
  });
  const result = await runAccountPurge({ ...backend, now: NOW });

  assert.equal(result.deleted, 1);
  assert.deepEqual(backend.auth.deleted, ['old']);
  assert.deepEqual([...backend.docs.keys()].sort(), [
    'account_deletions/old', 'notifications/n2', 'orders/o1', 'users/active', 'users/recent',
  ]);
  assert.equal(backend.docs.get('account_deletions/old').reason, 'Moving');
});

test('a paid creator loses the studio but the payout records stay for 8 years', async () => {
  const backend = makeBackend({
    'users/c1': { role: 'creator', deletionRequestedAt: ago(40) },
    'creator_profiles/c1': { name: 'Asha' },
    'creator_bank_accounts/c1': { panNumber: 'X' },
    'creator_verifications/c1': { address: 'Y' },
    'products/p1': { creatorUid: 'c1' },
    'products/p1/reviews/b': { rating: 5 },
    'products/p2': { creatorUid: 'other' },
    'orders/o1': { buyerId: 'b', creatorId: 'c1', status: 'Delivered', paymentStatus: 'paid', payoutStatus: 'paid', payoutReleasedAt: new Date('2027-01-10T00:00:00Z') },
  }, ['products/c1/a.jpg', 'creator_profiles/c1/me.jpg', 'creator_profiles/c1/verification/id.jpg', 'products/other/b.jpg']);
  await runAccountPurge({ ...backend, now: NOW });

  assert.deepEqual([...backend.docs.keys()].sort(), [
    'account_deletions/c1', 'creator_bank_accounts/c1', 'creator_verifications/c1', 'orders/o1', 'products/p2',
  ]);
  assert.deepEqual([...backend.stored].sort(), ['creator_profiles/c1/verification/id.jpg', 'products/other/b.jpg']);
  assert.equal(backend.docs.get('creator_bank_accounts/c1').retainUntil.getFullYear(), 2035);

  // Eight years on, the records go too.
  const later = await runAccountPurge({ ...backend, now: new Date('2035-02-01T00:00:00Z') });
  assert.equal(later.expiredRecords, 2);
  assert.equal(backend.docs.has('creator_bank_accounts/c1'), false);
  assert.deepEqual([...backend.stored], ['products/other/b.jpg']);
});

test('a creator who was never paid leaves nothing behind', async () => {
  const backend = makeBackend({
    'users/c1': { role: 'creator', deletionRequestedAt: ago(40) },
    'creator_bank_accounts/c1': { panNumber: 'X' },
  }, ['creator_profiles/c1/verification/id.jpg']);
  await runAccountPurge({ ...backend, now: NOW });
  assert.deepEqual([...backend.docs.keys()], ['account_deletions/c1']);
  assert.equal(backend.stored.size, 0);
});

test('money owed to the creator is paid before the account goes', async () => {
  const backend = makeBackend({
    'users/c1': { role: 'creator', deletionRequestedAt: ago(40) },
    'orders/o1': { buyerId: 'b', creatorId: 'c1', status: 'Delivered', paymentStatus: 'paid', payoutStatus: 'pending' },
  });
  const result = await runAccountPurge({ ...backend, now: NOW });
  assert.equal(result.waiting, 1);
  assert.equal(backend.docs.has('users/c1'), true);
  assert.deepEqual(backend.auth.disabled, {});
});

test('someone who comes back at the last moment keeps the account', async () => {
  const backend = makeBackend({ 'users/b': { role: 'buyer', deletionRequestedAt: ago(31) } });
  const lock = backend.admin.auth().updateUser;
  let first = true;
  backend.admin.auth = () => ({
    async updateUser(uid, change) {
      if (first) backend.docs.set('users/b', { role: 'buyer' });
      first = false;
      await lock(uid, change);
    },
    async deleteUser() { assert.fail('the account must stay'); },
  });
  const result = await runAccountPurge({ ...backend, now: NOW });
  assert.equal(result.restored, 1);
  assert.equal(backend.auth.disabled.b, false);
  assert.equal(backend.docs.has('users/b'), true);
});

test('orders under way keep an account open; sample orders do not', () => {
  assert.equal(settlement('c', [{ creatorId: 'c', status: 'Shipped' }]).isOpen, true);
  assert.equal(settlement('c', [{ creatorId: 'c', status: 'Rejected', paymentStatus: 'paid' }]).isOpen, false);
  assert.equal(
    settlement('c', [{ creatorId: 'c', status: 'Delivered', paymentStatus: 'paid', payoutStatus: 'pending', isSample: true }]).isOpen,
    false,
  );
});

test('the job stays closed without the cron secret', async () => {
  const handler = require('../../api/purge-accounts');
  const previous = process.env.CRON_SECRET;
  const call = async (headers) => {
    const res = { status(code) { res.code = code; return res; }, json() { return res; } };
    await handler({ headers }, res);
    return res.code;
  };
  try {
    delete process.env.CRON_SECRET;
    assert.equal(await call({}), 503);
    process.env.CRON_SECRET = 'right';
    assert.equal(await call({ authorization: 'Bearer wrong' }), 401);
  } finally {
    if (previous === undefined) delete process.env.CRON_SECRET;
    else process.env.CRON_SECRET = previous;
  }
});
