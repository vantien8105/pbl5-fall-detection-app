import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/alert_provider.dart';
import '../providers/app_provider.dart';
import '../providers/emergency_contact_provider.dart';
import '../providers/fall_history_provider.dart';
import '../providers/network_config_provider.dart';
import '../providers/realtime_provider.dart';
import '../services/notification_service.dart';
import 'alert/alert_screen.dart';
import 'history/history_screen.dart';
import 'home/home_screen.dart';
import 'settings/settings_screen.dart';

class MainWrapper extends StatelessWidget {
  const MainWrapper({super.key});

  static const List<Widget> _tabs = [
    HomeScreen(),
    AlertScreen(),
    HistoryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return _NotificationRoleSync(
      child: Consumer<AppProvider>(
        builder: (context, appProvider, _) {
          return Scaffold(
            body: _tabs[appProvider.currentTab],
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: appProvider.currentTab,
              onTap: appProvider.setCurrentTab,
              type: BottomNavigationBarType.fixed,
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
                BottomNavigationBarItem(
                  icon: Icon(Icons.warning),
                  label: 'Alert',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.history),
                  label: 'History',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NotificationRoleSync extends StatefulWidget {
  const _NotificationRoleSync({required this.child});

  final Widget child;

  @override
  State<_NotificationRoleSync> createState() => _NotificationRoleSyncState();
}

class _NotificationRoleSyncState extends State<_NotificationRoleSync> {
  String? _lastRole;
  String? _lastServerUrl;
  int? _lastTabIndex;
  bool _timeoutEscalationInFlight = false;
  bool _registrationSyncInFlight = false;
  DateTime? _lastRegistrationAttemptAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_lifecycleObserver);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);
    super.dispose();
  }

  late final WidgetsBindingObserver _lifecycleObserver = _AppLifecycleHandler(
    onResumed: () async {
      if (!mounted) {
        return;
      }
      await context.read<RealtimeProvider>().syncAlertState(force: true);
    },
  );

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final networkProvider = context.watch<NetworkConfigProvider>();
    final alertProvider = context.watch<AlertProvider>();
    final realtimeProvider = context.read<RealtimeProvider>();
    final contactProvider = context.read<EmergencyContactProvider>();
    final historyProvider = context.read<FallHistoryProvider>();

    final role = appProvider.role == UserRole.owner ? 'owner' : 'relative';
    final serverUrl = networkProvider.serverUrl;
    final shouldOpenAlertTab =
        (appProvider.role == UserRole.owner &&
            alertProvider.status == AlertStatus.pending) ||
        (appProvider.role == UserRole.relative &&
            alertProvider.status == AlertStatus.alerted);

    final registrationService = NotificationService.instance;
    final registrationOutdated = !registrationService.isRegisteredFor(
      serverUrl: serverUrl,
      role: role,
    );
    final shouldTryRegistration =
        (_lastRole != role ||
            _lastServerUrl != serverUrl ||
            registrationOutdated) &&
        !_registrationSyncInFlight &&
        (_lastRegistrationAttemptAt == null ||
            DateTime.now().difference(_lastRegistrationAttemptAt!).inSeconds >=
                10);

    if (shouldTryRegistration) {
      _lastRole = role;
      _lastServerUrl = serverUrl;
      _registrationSyncInFlight = true;
      _lastRegistrationAttemptAt = DateTime.now();
      Future.microtask(() async {
        try {
          await registrationService.syncRegistration(
            serverUrl: serverUrl,
            role: role,
          );
        } finally {
          _registrationSyncInFlight = false;
        }
      });
    }

    if (shouldOpenAlertTab && appProvider.currentTab != 1) {
      Future.microtask(() {
        appProvider.setCurrentTab(1);
      });
    }

    final enteredHistoryTab = _lastTabIndex != 2 && appProvider.currentTab == 2;
    _lastTabIndex = appProvider.currentTab;

    if (enteredHistoryTab) {
      Future.microtask(() {
        historyProvider.refresh(force: true);
      });
    }

    if (appProvider.role == UserRole.owner &&
        !_timeoutEscalationInFlight &&
        alertProvider.takeTimeoutEscalationRequest()) {
      final callContacts = contactProvider.data.priorityCallContactsJson();
      final smsContacts = contactProvider.data.broadcastSmsContactsJson();
      final location = realtimeProvider.lastFallEvent?.location;

      _timeoutEscalationInFlight = true;
      Future.microtask(() async {
        try {
          await realtimeProvider.sendFallResponse(
            action: 'confirm',
            note: 'Owner did not respond in time; escalating automatically',
            source: 'owner_app_timeout',
          );
          await realtimeProvider.triggerEscalation(
            callContacts: callContacts,
            smsContacts: smsContacts,
            location: location,
            reason: 'owner_timeout',
            source: 'owner_app_timeout',
          );
        } finally {
          _timeoutEscalationInFlight = false;
        }
      });
    }

    return widget.child;
  }
}

class _AppLifecycleHandler extends WidgetsBindingObserver {
  _AppLifecycleHandler({required this.onResumed});

  final Future<void> Function() onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Future.microtask(onResumed);
    }
  }
}
