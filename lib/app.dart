import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_colors.dart';
import 'providers/alert_provider.dart';
import 'providers/app_provider.dart';
import 'providers/emergency_contact_provider.dart';
import 'providers/fall_history_provider.dart';
import 'providers/network_config_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/realtime_provider.dart';
import 'services/notification_service.dart';
import 'screens/main_wrapper.dart';

class FallDetectionApp extends StatelessWidget {
  const FallDetectionApp({super.key});

  @override
  Widget build(BuildContext context) {
    final defaultServerUrl =
        dotenv.env['SOCKET_SERVER_URL'] ??
        dotenv.env['SERVER_URL'] ??
        'http://10.195.218.150:3000';

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider(create: (_) => AlertProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => EmergencyContactProvider()),
        ChangeNotifierProvider(
          create: (_) =>
              FallHistoryProvider(serverUrl: defaultServerUrl)..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              NetworkConfigProvider(defaultServerUrl: defaultServerUrl)
                ..initialize(),
        ),
        ChangeNotifierProxyProvider3<
          AlertProvider,
          NetworkConfigProvider,
          AppProvider,
          RealtimeProvider
        >(
          create: (context) => RealtimeProvider(
            serverUrl: defaultServerUrl,
            alertProvider: context.read<AlertProvider>(),
          ),
          update:
              (
                context,
                alertProvider,
                networkProvider,
                appProvider,
                realtimeProvider,
              ) {
                realtimeProvider?.attachAlertProvider(alertProvider);
                realtimeProvider?.updateServerUrl(networkProvider.serverUrl);
                context.read<FallHistoryProvider>().updateServerUrl(
                  networkProvider.serverUrl,
                );

                final role = appProvider.role == UserRole.owner
                    ? 'owner'
                    : 'relative';
                realtimeProvider?.updateRole(role);
                Future.microtask(() async {
                  await NotificationService.instance.syncRegistration(
                    serverUrl: networkProvider.serverUrl,
                    role: role,
                  );
                });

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
