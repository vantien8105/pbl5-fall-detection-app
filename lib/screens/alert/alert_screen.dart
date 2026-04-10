import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timer_count_down/timer_count_down.dart';

import '../../providers/alert_provider.dart';
import '../../providers/app_provider.dart';
import '../../providers/realtime_provider.dart';

class AlertScreen extends StatelessWidget {
  const AlertScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppProvider>();
    final alertState = context.watch<AlertProvider>();
    final realtimeState = context.watch<RealtimeProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Fall Alert')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      realtimeState.isConnected
                          ? 'Realtime: Connected'
                          : 'Realtime: Disconnected',
                      style: TextStyle(
                        color: realtimeState.isConnected
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      realtimeState.lastFallEvent == null
                          ? 'Last fall event: none'
                          : 'Last fall event: ${realtimeState.lastFallEvent?.timestamp?.toIso8601String() ?? 'received'}',
                    ),
                    if (realtimeState.lastError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        realtimeState.lastError!,
                        style: TextStyle(color: Colors.orange.shade800),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: realtimeState.startSession,
                          child: const Text('Start Session'),
                        ),
                        OutlinedButton(
                          onPressed: realtimeState.reconnect,
                          child: const Text('Reconnect Socket'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: appState.role == UserRole.owner
                ? _buildOwnerUi(alertState)
                : _buildRelativeUi(alertState),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => appState.setRole(UserRole.owner),
                  child: const Text('Owner'),
                ),
                OutlinedButton(
                  onPressed: () => appState.setRole(UserRole.relative),
                  child: const Text('Relative'),
                ),
                OutlinedButton(
                  onPressed: () => alertState.setStatus(AlertStatus.normal),
                  child: const Text('Normal'),
                ),
                OutlinedButton(
                  onPressed: () => alertState.setStatus(AlertStatus.countdown),
                  child: const Text('Countdown'),
                ),
                OutlinedButton(
                  onPressed: () => alertState.setStatus(AlertStatus.alerting),
                  child: const Text('Alerting'),
                ),
                OutlinedButton(
                  onPressed: () => alertState.setStatus(AlertStatus.cancelled),
                  child: const Text('Cancelled'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOwnerUi(AlertProvider state) {
    switch (state.status) {
      case AlertStatus.normal:
        return _statusTemplate(
          color: Colors.greenAccent,
          icon: Icons.check_circle_outline,
          title: 'Everything is OK',
          subtitle: 'Keep moving!',
        );
      case AlertStatus.countdown:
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
              Countdown(
                seconds: 60,
                build: (_, time) => Text(
                  '${time.toInt()}s',
                  style: const TextStyle(fontSize: 80, color: Colors.white),
                ),
                onFinished: () => state.setStatus(AlertStatus.alerting),
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: () => state.setStatus(AlertStatus.cancelled),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.red,
                ),
                child: const Text("I'm OK - Cancel Alert"),
              ),
              TextButton(
                onPressed: () => state.setStatus(AlertStatus.alerting),
                child: const Text(
                  'Send Help Now',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        );
      case AlertStatus.alerting:
        return _statusTemplate(
          color: Colors.orangeAccent,
          icon: Icons.warning_amber_rounded,
          title: 'Emergency Alerting!!',
          subtitle: 'Help is on the way',
          action: ElevatedButton(
            onPressed: () => state.setStatus(AlertStatus.cancelled),
            child: const Text('Cancel Alert'),
          ),
        );
      case AlertStatus.cancelled:
        return _statusTemplate(
          color: Colors.tealAccent,
          icon: Icons.sentiment_very_satisfied,
          title: 'Alert Cancelled',
          subtitle: 'Have a nice day!',
          action: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => state.setStatus(AlertStatus.normal),
          ),
        );
    }
  }

  Widget _buildRelativeUi(AlertProvider state) {
    if (state.status == AlertStatus.alerting) {
      return _statusTemplate(
        color: Colors.red,
        icon: Icons.error,
        title: 'EMERGENCY!',
        subtitle: 'The owner has fallen. Location shared below.',
      );
    }
    return _statusTemplate(
      color: Colors.green,
      icon: Icons.health_and_safety,
      title: 'Owner is Safe',
      subtitle: 'No fall detected',
    );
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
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
