import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'providers/app_provider.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  runApp(const FallDetectionApp());

  // Fire-and-forget startup to keep first frame responsive.
  _bootstrapNotifications();
}

Future<void> _bootstrapNotifications() async {
  final serverUrl = await _resolveBootstrapServerUrl();

  final savedRole = await AppProvider.loadSavedRoleName();

  try {
    await NotificationService.instance.initialize(
      serverUrl: serverUrl,
      role: savedRole,
    );
  } catch (e) {
    // Keep app boot resilient if Firebase is not configured yet.
    debugPrint('Notification bootstrap skipped: $e');
  }
}

Future<String> _resolveBootstrapServerUrl() async {
  const fallback = 'http://10.195.218.150:3000';
  final envUrl =
      dotenv.env['SERVER_URL'] ?? dotenv.env['SOCKET_SERVER_URL'] ?? fallback;

  final prefs = await SharedPreferences.getInstance();
  final savedUrl = prefs.getString('server_url')?.trim();
  final resolved = (savedUrl != null && savedUrl.isNotEmpty)
      ? savedUrl
      : envUrl;

  if (!kIsWeb && Platform.isAndroid && resolved.contains('10.0.2.2')) {
    debugPrint(
      'FCM bootstrap is using 10.0.2.2. This works only on emulator; set LAN server URL on physical phone.',
    );
  }

  return resolved;
}
