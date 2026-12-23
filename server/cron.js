const crypto = require('node:crypto');

function sameSecret(given, expected) {
  const a = Buffer.from(String(given));
  const b = Buffer.from(String(expected));
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

/**
 * Lets only Vercel Cron through (see vercel.json). Vercel sends
 * `Authorization: Bearer <CRON_SECRET>`; without the CRON_SECRET environment
 * variable the daily jobs stay closed. Responds and returns false otherwise.
 */
function requireCron(req, res) {
  const secret = process.env.CRON_SECRET;
  if (!secret) {
    res.status(503).json({ error: 'CRON_SECRET is not set' });
    return false;
  }
  const header = String(req.headers.authorization || '');
  if (!header.startsWith('Bearer ') || !sameSecret(header.slice(7), secret)) {
    res.status(401).json({ error: 'Unauthorized' });
    return false;
  }
  return true;
}

module.exports = { requireCron };
