const crypto = require('node:crypto');
const { getFirebaseAdmin } = require('../server/auth');
const { runCartReminders } = require('../server/cartReminders');

function sameSecret(given, expected) {
  const a = Buffer.from(String(given));
  const b = Buffer.from(String(expected));
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

/**
 * GET /api/cart-reminders
 *
 * Called once a day by Vercel Cron (see vercel.json). Vercel sends
 * `Authorization: Bearer <CRON_SECRET>`; without the CRON_SECRET environment
 * variable the endpoint stays closed, so nobody else can trigger pushes.
 */
module.exports = async (req, res) => {
  const secret = process.env.CRON_SECRET;
  if (!secret) return res.status(503).json({ error: 'CRON_SECRET is not set' });
  const header = String(req.headers.authorization || '');
  if (!header.startsWith('Bearer ') || !sameSecret(header.slice(7), secret)) {
    return res.status(401).json({ error: 'Unauthorized' });
  }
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
