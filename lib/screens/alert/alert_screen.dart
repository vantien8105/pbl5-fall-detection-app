import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/alert_provider.dart';
import '../../providers/app_provider.dart';
import '../../providers/emergency_contact_provider.dart';
import '../../providers/realtime_provider.dart';
import '../../services/sequential_call_manager.dart';

final _callFlow = _CallFlowCoordinator();

class AlertScreen extends StatelessWidget {
  const AlertScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppProvider>();
    final alertState = context.watch<AlertProvider>();
    final realtimeState = context.watch<RealtimeProvider>();
    final contactState = context.watch<EmergencyContactProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Fall Alert')),
      body: appState.role == UserRole.owner
          ? _buildOwnerUi(context, alertState, realtimeState, contactState)
          : _buildRelativeUi(context, alertState, realtimeState),
    );
  }

  // ── Owner UI ─────────────────────────────────────────────────────────

  Widget _buildOwnerUi(
    BuildContext context,
    AlertProvider state,
    RealtimeProvider realtime,
    EmergencyContactProvider contacts,
  ) {
    final emergencyNumbers = _extractNumbers(contacts);

    switch (state.status) {
      case AlertStatus.normal:
        return _statusTemplate(
          color: Colors.greenAccent,
          icon: Icons.check_circle_outline,
          title: 'Everything is OK',
          subtitle: 'Keep moving!',
        );

      case AlertStatus.pending:
        return Container(
          color: const Color(0xFFFF5252),
          width: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Fall Detected!',
                style: TextStyle(
                  fontSize: 28,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '${state.remainingSeconds}s',
                style: const TextStyle(fontSize: 80, color: Colors.white),
              ),
              const SizedBox(height: 12),
              _numbersText(emergencyNumbers),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: () {
                  _callFlow.stop();
                  state.markAcknowledged(
                    eventId: realtime.lastFallEvent?.eventId,
                  );
                  realtime.sendFallResponse(
                    action: 'acknowledge',
                    note: 'Owner acknowledged and marked safe',
                    source: 'owner_app',
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.red,
                ),
                child: const Text("I'm OK - Cancel Alert"),
              ),
              const SizedBox(height: 10),
              _callControl(
                numbers: emergencyNumbers,
                alertState: state,
                onBeforeStart: () async {
                  await realtime.sendFallResponse(
                    action: 'confirm',
                    note: 'Owner confirmed fall and started emergency calling',
                    source: 'owner_app',
                  );
                  await realtime.triggerEscalation(
                    callContacts: contacts.data.priorityCallContactsJson(),
                    smsContacts: contacts.data.broadcastSmsContactsJson(),
                    location: realtime.lastFallEvent?.location,
                    reason: 'owner_confirmed_fall',
                    source: 'owner_app',
                  );
                },
              ),
            ],
          ),
        );

      case AlertStatus.alerted:
        return _statusTemplate(
          color: Colors.deepOrange,
          icon: Icons.warning_amber_rounded,
          title: 'Emergency Alert Sent',
          subtitle:
              'Relatives are being notified.\n${_numbersLine(emergencyNumbers)}',
          action: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _callControl(numbers: emergencyNumbers, alertState: state),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () {
                  _callFlow.stop();
                  state.markAcknowledged(
                    eventId: realtime.lastFallEvent?.eventId,
                  );
                  realtime.sendFallResponse(
                    action: 'acknowledge',
                    note: 'Owner acknowledged after alerting',
                    source: 'owner_app',
                  );
                },
                child: const Text('Acknowledge Alert'),
              ),
            ],
          ),
        );

      case AlertStatus.acknowledged:
        return _statusTemplate(
          color: Colors.greenAccent,
          icon: Icons.check_circle_outline,
          title: 'Everything is OK',
          subtitle: 'Keep moving!',
        );
    }
  }

  // ── Relative UI ──────────────────────────────────────────────────────

  Widget _buildRelativeUi(
    BuildContext context,
    AlertProvider state,
    RealtimeProvider realtime,
  ) {
    switch (state.status) {
      case AlertStatus.alerted:
        final location = realtime.lastFallEvent?.location;
        return _statusTemplate(
          color: Colors.red,
          icon: Icons.error,
          title: 'EMERGENCY!',
          subtitle: 'The owner has fallen. ${_locationText(location)}',
          action: ElevatedButton(
            onPressed: () {
              state.markAcknowledged(eventId: realtime.lastFallEvent?.eventId);
              realtime.sendFallResponse(
                action: 'acknowledge',
                note: 'Relative acknowledged emergency alert',
                source: 'relative_app',
              );
            },
            child: const Text('Acknowledge Fall'),
          ),
        );

      case AlertStatus.pending:
        return _statusTemplate(
          color: Colors.orange,
          icon: Icons.pending_actions,
          title: 'Monitoring Incident',
          subtitle: 'Waiting for owner to confirm.',
        );

      default:
        return _statusTemplate(
          color: Colors.green,
          icon: Icons.health_and_safety,
          title: 'Owner is Safe',
          subtitle: 'No fall detected',
        );
    }
  }

  // ── Call control ─────────────────────────────────────────────────────

  Widget _callControl({
    required List<String> numbers,
    required AlertProvider alertState,
    Future<void> Function()? onBeforeStart,
  }) {
    return ValueListenableBuilder<bool>(
      valueListenable: _callFlow.running,
      builder: (context, running, _) {
        if (running) {
          return ElevatedButton.icon(
            onPressed: _callFlow.stop,
            icon: const Icon(Icons.call_end),
            label: const Text('Stop Calling'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              minimumSize: const Size(240, 56),
              textStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }
        return ElevatedButton.icon(
          onPressed: numbers.isEmpty
              ? null
              : () => _callFlow.start(
                  numbers: numbers,
                  alertState: alertState,
                  onBeforeStart: onBeforeStart,
                ),
          icon: const Icon(Icons.call),
          label: const Text('Start Calling'),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(240, 56),
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      },
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────

  List<String> _extractNumbers(EmergencyContactProvider contacts) {
    return contacts.data
        .priorityCallContactsJson()
        .map((e) => (e['phone'] ?? '').trim())
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
  }

  Widget _numbersText(List<String> numbers) => Text(
    _numbersLine(numbers),
    style: const TextStyle(color: Colors.white70),
    textAlign: TextAlign.center,
  );

  String _numbersLine(List<String> numbers) => numbers.isEmpty
      ? 'No emergency numbers configured'
      : 'Emergency calls: ${numbers.join(', ')}';

  String _locationText(Map<String, dynamic>? location) {
    if (location == null) return 'Location unavailable.';
    final text = location['text']?.toString().trim();
    if (text != null && text.isNotEmpty) return 'Location: $text';
    final lat = location['lat'];
    final lng = location['lng'];
    if (lat == null || lng == null) return 'Location unavailable.';
    return 'Location: $lat, $lng';
  }

  Widget _statusTemplate({
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? action,
  }) {
    return Container(
      color: color,
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 100, color: Colors.white),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white70),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 30), action],
        ],
      ),
    );
  }
}

// ── Call flow coordinator ────────────────────────────────────────────────────

class _CallFlowCoordinator {
  final ValueNotifier<bool> running = ValueNotifier(false);

  SequentialCallManager? _manager;
  StreamSubscription? _sub;
  List<String> _lastNumbers = const [];
  bool _starting = false;

  AlertProvider? _watchedAlert;
  VoidCallback? _alertListener;

  Future<void> start({
    required List<String> numbers,
    required AlertProvider alertState,
    Future<void> Function()? onBeforeStart,
  }) async {
    if (numbers.isEmpty || _starting || running.value) return;
    _starting = true;

    try {
      if (!_sameNumbers(numbers)) {
        await _sub?.cancel();
        _manager?.dispose();

        _lastNumbers = List.from(numbers);
        _manager = SequentialCallManager(
          numbers: _lastNumbers,
          noAnswerTimeout: const Duration(seconds: 30),
          betweenCallDelay: const Duration(seconds: 8),
        );

        _sub = _manager!.updates.listen((update) {
          running.value = update.status == CallSequenceStatus.calling;
        });
      }

      _clearAlertListener();
      _watchedAlert = alertState;
      _alertListener = () {
        if (alertState.status == AlertStatus.acknowledged) stop();
      };
      alertState.addListener(_alertListener!);

      if (onBeforeStart != null) await onBeforeStart();
      running.value = true;
      await _manager!.start();
    } finally {
      _starting = false;
    }
  }

  void stop() {
    _clearAlertListener();
    _manager?.stop();
    running.value = false;
  }

  void _clearAlertListener() {
    if (_watchedAlert != null && _alertListener != null) {
      _watchedAlert!.removeListener(_alertListener!);
    }
    _watchedAlert = null;
    _alertListener = null;
  }

  bool _sameNumbers(List<String> next) {
    if (next.length != _lastNumbers.length) return false;
    for (var i = 0; i < next.length; i++) {
      if (next[i] != _lastNumbers[i]) return false;
    }
    return true;
  }
}
