import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api_service.dart';

const AndroidNotificationChannel _fallAlertsChannel =
    AndroidNotificationChannel(
      'fall_alerts',
      'Fall Alerts',
      description: 'Urgent fall detection notifications',
      importance: Importance.max,
    );

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // App may already be initialized in some execution paths.
  }
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  Future<void>? _initializing;
  String? _registeredRole;
  String? _registeredServerUrl;
  String? _desiredRole;
  String? _desiredServerUrl;
  bool _syncInFlight = false;
  Timer? _retryTimer;

  bool isRegisteredFor({required String serverUrl, required String role}) {
    return _registeredServerUrl == serverUrl && _registeredRole == role;
  }

  Future<void> initialize({
    required String serverUrl,
    required String role,
  }) async {
    if (_initialized) {
      return;
    }

    if (_initializing != null) {
      await _initializing;
      return;
    }

    _initializing = _initializeInternal(serverUrl: serverUrl, role: role);
    try {
      await _initializing;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _initializeInternal({
    required String serverUrl,
    required String role,
  }) async {
    if (_initialized) {
      return;
    }

    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    await _configureLocalNotifications();

    await _syncRegistrationInternal(serverUrl: serverUrl, role: role);

    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      final effectiveServerUrl = _registeredServerUrl ?? serverUrl;
      final effectiveRole = _registeredRole ?? role;
      final registered = await _registerDeviceToken(
        serverUrl: effectiveServerUrl,
        role: effectiveRole,
        token: newToken,
      );
      if (registered) {
        _registeredRole = effectiveRole;
        _registeredServerUrl = effectiveServerUrl;
        _cancelRetryIfUpToDate();
      } else {
        _scheduleRetry();
      }
    });

    FirebaseMessaging.onMessage.listen((message) async {
      final title = message.notification?.title ?? 'Fall detected';
      final body =
          message.notification?.body ??
          'Potential fall detected. Please check now.';
      await showLocalNotification(title: title, body: body);
    });

    _initialized = true;
  }

  Future<void> syncRegistration({
    required String serverUrl,
    required String role,
  }) async {
    await initialize(serverUrl: serverUrl, role: role);
    await _syncRegistrationInternal(serverUrl: serverUrl, role: role);
  }

  Future<void> _syncRegistrationInternal({
    required String serverUrl,
    required String role,
  }) async {
    _desiredRole = role;
    _desiredServerUrl = serverUrl;

    if (_syncInFlight) {
      return;
    }
    _syncInFlight = true;

    try {
      if (_registeredRole == role && _registeredServerUrl == serverUrl) {
        _cancelRetryIfUpToDate();
        return;
      }

      final token = await _getTokenWithRetry();
      if (token == null || token.isEmpty) {
        _scheduleRetry();
        return;
      }

      final registered = await _registerDeviceToken(
        serverUrl: serverUrl,
        role: role,
        token: token,
      );

      if (registered) {
        _registeredRole = role;
        _registeredServerUrl = serverUrl;
        _cancelRetryIfUpToDate();
      } else {
        _scheduleRetry();
      }
    } finally {
      _syncInFlight = false;
    }
  }

  void _scheduleRetry() {
    if (_retryTimer != null) {
      return;
    }

    _retryTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      final serverUrl = _desiredServerUrl;
      final role = _desiredRole;
      if (serverUrl == null || role == null) {
        return;
      }
      await _syncRegistrationInternal(serverUrl: serverUrl, role: role);
    });
  }

  void _cancelRetryIfUpToDate() {
    if (_desiredServerUrl == null || _desiredRole == null) {
      return;
    }

    if (_registeredServerUrl == _desiredServerUrl &&
        _registeredRole == _desiredRole) {
      _retryTimer?.cancel();
      _retryTimer = null;
    }
  }

  Future<String?> _getTokenWithRetry({
    int maxAttempts = 5,
    Duration initialDelay = const Duration(seconds: 1),
  }) async {
    Duration delay = initialDelay;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) {
          return token;
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('FCM getToken failed (attempt $attempt): $e');
        }
      }

      if (attempt < maxAttempts) {
        await Future<void>.delayed(delay);
        delay = Duration(milliseconds: delay.inMilliseconds * 2);
      }
    }

    return null;
  }

  Future<void> _configureLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const settings = InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(settings);

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_fallAlertsChannel);
  }

  Future<bool> _registerDeviceToken({
    required String serverUrl,
    required String role,
    required String token,
  }) async {
    try {
      final api = ApiService(serverUrl: serverUrl);
      await api.registerDevice(
        token: token,
        role: role,
        platform: _platformName(),
        deviceName: 'flutter-app',
      );
      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FCM token registration failed: $e');
      }
      return false;
    }
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'fall_alerts',
      'Fall Alerts',
      channelDescription: 'Urgent fall detection notifications',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const details = NotificationDetails(android: androidDetails);
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }

  String _platformName() {
    if (kIsWeb) {
      return 'web';
    }
    if (Platform.isAndroid) {
      return 'android';
    }
    if (Platform.isIOS) {
      return 'ios';
    }
    return 'unknown';
  }
}
