import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_colors.dart';
import 'providers/alert_provider.dart';
import 'providers/app_provider.dart';
import 'providers/emergency_contact_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/realtime_provider.dart';
import 'screens/main_wrapper.dart';

class FallDetectionApp extends StatelessWidget {
  const FallDetectionApp({super.key});

  @override
  Widget build(BuildContext context) {
    final serverUrl =
        dotenv.env['SOCKET_SERVER_URL'] ??
        dotenv.env['SERVER_URL'] ??
        'http://10.0.2.2:3000';

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider(create: (_) => AlertProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => EmergencyContactProvider()),
        ChangeNotifierProxyProvider<AlertProvider, RealtimeProvider>(
          create: (context) => RealtimeProvider(
            serverUrl: serverUrl,
            alertProvider: context.read<AlertProvider>(),
          ),
          update: (context, alertProvider, realtimeProvider) {
            realtimeProvider?.attachAlertProvider(alertProvider);
            return realtimeProvider!;
          },
        ),
      ],
      child: MaterialApp(
        title: 'Fall Detection',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
          scaffoldBackgroundColor: Colors.white,
          useMaterial3: true,
        ),
        home: const MainWrapper(),
      ),
    );
  }
}
