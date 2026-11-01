import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final navigatorKey = GlobalKey<NavigatorState>();

class PushService {
  static final _local = FlutterLocalNotificationsPlugin();
  static final _db = Supabase.instance.client;

  static const _channel = AndroidNotificationChannel(
    'queue_updates',
    'Queue Updates',
    description: 'Your position in the clinic queue',
    importance: Importance.high,
  );

  /// Set true while the queue screen is visible (websocket already shows live data)
  static bool onQueueScreen = false;

  static Future<void> init() async {
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (_) => _openQueue(),
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    final androidPlugin = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(_channel);

    final granted = await androidPlugin?.requestNotificationsPermission();
    debugPrint('Android notification permission granted: $granted');

    final perm = await FirebaseMessaging.instance.requestPermission();
    debugPrint('FCM permission: ${perm.authorizationStatus}');

    // App in foreground: show it ourselves (unless user is already on the queue screen)
    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n == null || onQueueScreen) return;
      _local.show(
        id: 1,
        title: n.title,
        body: n.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            importance: Importance.high,
            priority: Priority.high,
            onlyAlertOnce: true,
            styleInformation: BigTextStyleInformation(n.body ?? ''),
          ),
          iOS: const DarwinNotificationDetails(threadIdentifier: 'queue'),
        ),
      );
    });

    // Tapped while app in background
    FirebaseMessaging.onMessageOpenedApp.listen((_) => _openQueue());

    // Tapped while app was killed
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openQueue());
    }

    // Token rotates -> save the new one
    FirebaseMessaging.instance.onTokenRefresh.listen((_) => registerToken());

    // Register whenever a user logs in
    _db.auth.onAuthStateChange.listen((s) {
      if (s.event == AuthChangeEvent.signedIn) registerToken();
    });
    if (_db.auth.currentUser != null) registerToken();
  }

  static Future<void> registerToken() async {
    final user = _db.auth.currentUser;
    final token = await FirebaseMessaging.instance.getToken();
    if (user == null || token == null) return;
    debugPrint('FCM token: $token'); // copy this for the Firebase test message
    await _db.from('device_tokens').upsert({
      'fcm_token': token,
      'user_id': user.id,
      'platform': Platform.isIOS ? 'ios' : 'android',
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  /// Call this BEFORE supabase.auth.signOut()
  static Future<void> unregisterToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      await _db.from('device_tokens').delete().eq('fcm_token', token);
    }
    await FirebaseMessaging.instance.deleteToken();
  }

  static void _openQueue() => navigatorKey.currentState?.pushNamed('/queue');
}
