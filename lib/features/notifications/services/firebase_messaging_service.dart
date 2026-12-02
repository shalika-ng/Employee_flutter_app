import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Received background push message: ${message.messageId}');
}

class FirebaseMessagingService {
  FirebaseMessagingService._();

  static final FirebaseMessagingService instance = FirebaseMessagingService._();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final StreamController<void> _localNotificationTaps =
      StreamController<void>.broadcast();

  StreamSubscription<RemoteMessage>? _foregroundMessages;
  bool _initialized = false;

  bool get isInitialized => _initialized;

  // The backend expects FCM registration tokens; the newer registration API
  // emits Firebase Installation IDs instead.
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  Stream<RemoteMessage> get onNotificationOpened =>
      FirebaseMessaging.onMessageOpenedApp;

  Stream<void> get onLocalNotificationTap => _localNotificationTaps.stream;

  Future<void> initialize() async {
    if (_initialized) return;
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      debugPrint('Push notifications are currently supported on Android/iOS.');
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: false,
      sound: false,
    );
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (_) {
        _localNotificationTaps.add(null);
      },
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'employee_updates',
            'Employee updates',
            description: 'Attendance and employee account notifications.',
            importance: Importance.high,
          ),
        );

    _foregroundMessages = FirebaseMessaging.onMessage.listen(
      _showForegroundNotification,
      onError: (Object error) {
        debugPrint('Receiving foreground push message failed: $error');
      },
    );
    _initialized = true;
  }

  Future<String?> requestPermissionAndGetToken() async {
    if (!_initialized) return null;

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      debugPrint('Push notification permission was not granted.');
      return null;
    }
    // ignore: deprecated_member_use
    return _messaging.getToken();
  }

  Future<RemoteMessage?> getInitialMessage() => _messaging.getInitialMessage();

  Future<bool> didLocalNotificationLaunchApp() async =>
      (await _localNotifications.getNotificationAppLaunchDetails())
          ?.didNotificationLaunchApp ??
      false;

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final title =
        message.notification?.title ?? message.data['title']?.toString();
    final body = message.notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    try {
      await _localNotifications.show(
        id: message.hashCode & 0x7fffffff,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'employee_updates',
            'Employee updates',
            channelDescription:
                'Attendance and employee account notifications.',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message.messageId,
      );
    } on PlatformException catch (error) {
      debugPrint('Showing foreground push notification failed: $error');
    }
  }

  Future<void> dispose() async {
    await _foregroundMessages?.cancel();
    await _localNotificationTaps.close();
  }
}
