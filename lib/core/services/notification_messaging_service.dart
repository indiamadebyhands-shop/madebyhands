import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:madebyhands/core/services/push_api.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Android shows the notification itself while the app is closed; this only
  // makes sure Firebase is ready if the app process is woken up.
  await Firebase.initializeApp();
}

/// Phone (push) notifications.
///
/// Delivery is done by the server through Firebase Cloud Messaging:
///  * [sendPushNotification] asks `/api/send-push` to notify a user or the
///    admin team, and works even when the recipient's app is closed.
///  * Each signed-in device stores its FCM token in `users/{uid}/devices`.
///  * Every device subscribes to the `announcements` topic for messages sent
///    from the admin panel.
/// While the app is open on Android, FCM does not show anything by itself, so
/// incoming messages are shown here as local notifications.
///
/// The in-app notification lists are separate (Firestore `notifications`) and
/// are not replayed as phone notifications.
class NotificationMessagingService {
  static final NotificationMessagingService instance =
      NotificationMessagingService._internal();

  factory NotificationMessagingService() => instance;

  NotificationMessagingService._internal();

  static const String announcementsTopic = 'announcements';

  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
        'high_importance_channel',
        'High Importance Notifications',
        description: 'This channel is used for important notifications.',
        importance: Importance.high,
      );

  /// Replaced in tests.
  @visibleForTesting
  static PushApi pushApi = PushApi();

  bool _systemInitialized = false;
  String? _registeredUserId;
  String? _registeredToken;
  String? _currentUserRole;
  void Function(Map<String, dynamic> data)? _onNotificationTap;
  Map<String, dynamic>? _pendingInitialData;

  StreamSubscription<String>? _tokenRefreshSubscription;

  // Push needs a service worker and VAPID key on the web build, which this
  // project does not set up; the web app shows the in-app lists only (it still
  // sends pushes to phones).
  static bool get _supported => !kIsWeb;

  String? get currentUserRole => _currentUserRole;

  /// One-time setup at app start. Never throws.
  static Future<void> initializeSystem() async {
    if (instance._systemInitialized) return;
    instance._systemInitialized = true;
    if (!_supported) return;

    try {
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      await FirebaseMessaging.instance.requestPermission();
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );

      await _localNotificationsPlugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (details) {
          final payload = details.payload;
          if (payload == null || payload.isEmpty) return;
          try {
            instance._handleTap(jsonDecode(payload) as Map<String, dynamic>);
          } catch (_) {}
        },
      );

      final androidPlugin = _localNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(_androidChannel);

      FirebaseMessaging.onMessage.listen(instance._showForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => instance._handleTap(message.data),
      );

      final initialMessage = await FirebaseMessaging.instance
          .getInitialMessage();
      if (initialMessage != null) {
        instance._pendingInitialData = initialMessage.data;
      }

      await FirebaseMessaging.instance.subscribeToTopic(announcementsTopic);
    } catch (error) {
      debugPrint('Push setup skipped: $error');
    }
  }

  /// Registers this device for [userId]'s notifications. Safe to call on every
  /// rebuild: it only does work when the signed-in user changes.
  Future<void> initialize({
    required String userId,
    String? role,
    void Function(Map<String, dynamic> data)? onNotificationTap,
  }) async {
    _currentUserRole = role;
    _onNotificationTap = onNotificationTap;

    if (!_systemInitialized) await initializeSystem();
    if (!_supported || userId.isEmpty) return;

    if (_registeredUserId != userId) {
      _registeredUserId = userId;
      await _registerDeviceToken(userId);
    }

    final pending = _pendingInitialData;
    if (pending != null) {
      _pendingInitialData = null;
      Future.microtask(() => _handleTap(Map<String, dynamic>.from(pending)));
    }
  }

  Future<void> _registerDeviceToken(String userId) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveToken(userId, token);
      }
      await _tokenRefreshSubscription?.cancel();
      _tokenRefreshSubscription = FirebaseMessaging.instance.onTokenRefresh
          .listen((newToken) => _saveToken(userId, newToken));
      // Signing out deletes the token, and its topics with it.
      await FirebaseMessaging.instance.subscribeToTopic(announcementsTopic);
    } catch (error) {
      debugPrint('Could not register this device for push: $error');
      // Tried again the next time the app rebuilds or comes back.
      if (_registeredUserId == userId) _registeredUserId = null;
    }
  }

  Future<void> _saveToken(String userId, String token) async {
    try {
      _registeredToken = token;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('devices')
          .doc(token)
          .set({
            'token': token,
            'platform': defaultTargetPlatform.name,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (error) {
      debugPrint('Could not save the push token: $error');
    }
  }

  /// Stops this device receiving the signed-in user's notifications. Call it
  /// before signing out (the token is deleted while the user can still write).
  Future<void> unregister() async {
    final knownUserId = _registeredUserId;
    _registeredUserId = null;
    final knownToken = _registeredToken;
    _registeredToken = null;
    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
    if (!_supported) return;
    try {
      // Bounded so a bad connection can never hold up signing out.
      await _removeDevice(knownUserId, knownToken).timeout(
        const Duration(seconds: 6),
      );
    } catch (error) {
      debugPrint('Push unregister skipped: $error');
    }
  }

  Future<void> _removeDevice(String? userId, String? token) async {
    final uid = userId ?? FirebaseAuth.instance.currentUser?.uid;
    final deviceToken = token ?? await FirebaseMessaging.instance.getToken();
    if (uid != null && deviceToken != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(deviceToken)
          .delete();
    }
    // A fresh token is issued for the next account that signs in here.
    await FirebaseMessaging.instance.deleteToken();
  }

  void _showForegroundMessage(RemoteMessage message) {
    // iOS already presents the banner (see the foreground options above).
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final notification = message.notification;
    if (notification == null) return;
    final title = notification.title ?? '';
    final body = notification.body ?? '';
    if (title.isEmpty && body.isEmpty) return;

    _localNotificationsPlugin.show(
      message.hashCode,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          icon: 'ic_stat_notification',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _handleTap(Map<String, dynamic> data) => _onNotificationTap?.call(data);

  /// Notifies [targetUserId], or the admin team when it is `'admin'`. Runs in
  /// the background and never throws: a failed push must not break the action
  /// that triggered it.
  static Future<void> sendPushNotification({
    required String targetUserId,
    required String title,
    required String message,
    String? category,
    String? targetId,
  }) async {
    // Also on the website: the other person may be on a phone.
    try {
      await pushApi.send(
        targetUserId: targetUserId,
        title: title,
        message: message,
        category: category,
        targetId: targetId,
      );
    } catch (error) {
      debugPrint('Push notification not sent: $error');
    }
  }
}
