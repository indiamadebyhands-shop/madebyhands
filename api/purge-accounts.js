const { getFirebaseAdmin } = require('../server/auth');
const { runAccountPurge } = require('../server/accountPurge');
const { requireCron } = require('../server/cron');

/**
 * GET /api/purge-accounts, called once a day by Vercel Cron. Deletes accounts
 * whose owners asked for it 30 days ago; see server/accountPurge.js.
 */
module.exports = async (req, res) => {
  if (!requireCron(req, res)) return undefined;
  try {
    const admin = getFirebaseAdmin();
    const result = await runAccountPurge({ admin, firestore: admin.firestore() });
    console.log('purge-accounts:', JSON.stringify(result));
    return res.status(200).json(result);
  } catch (error) {
    console.error('purge-accounts failed:', error.message || error);
    return res.status(500).json({ error: 'Could not delete the accounts' });
  }
};
