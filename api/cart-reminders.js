const { getFirebaseAdmin } = require('../server/auth');
const { runCartReminders } = require('../server/cartReminders');
const { requireCron } = require('../server/cron');

/** GET /api/cart-reminders, called once a day by Vercel Cron. */
module.exports = async (req, res) => {
  if (!requireCron(req, res)) return undefined;
  try {
    const admin = getFirebaseAdmin();
    const result = await runCartReminders({ admin, firestore: admin.firestore() });
    console.log('cart-reminders:', JSON.stringify(result));
    return res.status(200).json(result);
  } catch (error) {
    console.error('cart-reminders failed:', error.message || error);
    return res.status(500).json({ error: 'Could not send the reminders' });
  }
};
