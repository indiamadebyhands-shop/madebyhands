const { getFirebaseAdmin, requireUser } = require('../server/auth');
const { isAdminCaller } = require('../server/admin');
const { applyCors, readBody } = require('../server/http');
const { MAX_BODY, MAX_TITLE, androidOptions, clean } = require('../server/push');

const ANNOUNCEMENTS_TOPIC = 'announcements';
const MAX_BATCH = 500; // Firestore's limit

/** Adds the announcement to the in-app notifications of every account. */
async function addToInboxes(admin, firestore, { title, message }) {
  const users = await firestore.collection('users').select().get();
  for (let start = 0; start < users.docs.length; start += MAX_BATCH) {
    const batch = firestore.batch();
    for (const { id } of users.docs.slice(start, start + MAX_BATCH)) {
      batch.set(firestore.collection('notifications').doc(), {
        // Someone who both buys and sells sees it on either side.
        userId: id,
        creatorUid: id,
        type: 'announcement',
        category: 'announcement',
        title,
        message,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        isRead: false,
      });
    }
    await batch.commit();
  }
}

/**
 * POST /api/broadcast-push
 * Body: { title, message }
 *
 * Admin-only announcement to every installed app. Devices subscribe to the
 * `announcements` topic when the app starts (see
 * notification_messaging_service.dart), so no device list is needed. Each
 * send is also added to everyone's in-app notifications and recorded in
 * `broadcasts` for the admin's history.
 */
module.exports = async (req, res) => {
  if (applyCors(req, res)) return;
  if (req.method !== 'POST') return res.status(405).json({ error: 'Method Not Allowed' });

  try {
    const caller = await requireUser(req, res);
    if (!caller) return;

    const body = readBody(req);
    const title = clean(body.title, MAX_TITLE);
    const message = clean(body.message, MAX_BODY);
    if (!title || !message) return res.status(400).json({ error: 'A title and a message are required' });

    const admin = getFirebaseAdmin();
    const firestore = admin.firestore();
    if (!(await isAdminCaller(firestore, caller))) {
      return res.status(403).json({ error: 'Only admins can send announcements' });
    }

    await admin.messaging().send({
      topic: ANNOUNCEMENTS_TOPIC,
      notification: { title, body: message },
      data: { category: 'announcement', targetId: '' },
      android: androidOptions(),
    });

    const profile = await firestore.collection('users').doc(caller.uid).get();
    await firestore.collection('broadcasts').doc().set({
      title,
      message,
      sentBy: caller.uid,
      sentByName: profile.exists ? String(profile.data().name || '') : '',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    try {
      await addToInboxes(admin, firestore, { title, message });
    } catch (error) {
      // The push is out already, so a second try would send it twice.
      console.error('broadcast-push inbox failed:', error.message || error);
      return res.status(500).json({
        error: 'The phone notification was sent, but it could not be added to everyone\'s notifications in the app. Sending again will notify phones twice.',
      });
    }

    return res.status(200).json({ sent: true });
  } catch (error) {
    console.error('broadcast-push failed:', error.message || error);
    return res.status(500).json({ error: 'Could not send the announcement' });
  }
};
