import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/health_stat_model.dart';
import '../../models/server_fall_history_item.dart';
import '../../providers/fall_history_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FallHistoryProvider>().initialize();
    });
  }

  static const List<WeeklyHeartRateStat> _weeklyHeartRate = [
    WeeklyHeartRateStat(dayLabel: 'Mon', averageBpm: 74),
    WeeklyHeartRateStat(dayLabel: 'Tue', averageBpm: 78),
    WeeklyHeartRateStat(dayLabel: 'Wed', averageBpm: 76),
    WeeklyHeartRateStat(dayLabel: 'Thu', averageBpm: 80),
    WeeklyHeartRateStat(dayLabel: 'Fri', averageBpm: 75),
    WeeklyHeartRateStat(dayLabel: 'Sat', averageBpm: 72),
    WeeklyHeartRateStat(dayLabel: 'Sun', averageBpm: 73),
  ];

  @override
  Widget build(BuildContext context) {
    final historyProvider = context.watch<FallHistoryProvider>();
    final weeklyAverage =
        _weeklyHeartRate.map((e) => e.averageBpm).reduce((a, b) => a + b) ~/
        _weeklyHeartRate.length;

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: RefreshIndicator(
        onRefresh: () =>
            context.read<FallHistoryProvider>().refresh(force: true),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionTitle('Average Heart Rate (Weekly)'),
            const SizedBox(height: 10),
            _summaryCard(weeklyAverage),
            const SizedBox(height: 12),
            _heartRateChartCard(),
            const SizedBox(height: 20),
            _sectionTitle('Fall History (Server)'),
            const SizedBox(height: 10),
            if (historyProvider.error != null &&
                historyProvider.items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  historyProvider.error!,
                  style: const TextStyle(color: Color(0xFFB42318)),
                ),
              ),
            if (historyProvider.isLoading && historyProvider.items.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (historyProvider.items.isEmpty)
              _emptyHistoryCard(historyProvider.error)
            else
              ...historyProvider.items.map(_serverFallHistoryTile),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    );
  }

  Widget _summaryCard(int weeklyAverage) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFFFFF2F2),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFE53935),
            child: Icon(Icons.favorite, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Weekly average heart rate'),
              Text(
                '$weeklyAverage bpm',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFD32F2F),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heartRateChartCard() {
    const minBpm = 60;
    const maxBpm = 90;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: _weeklyHeartRate.map((item) {
          final ratio = ((item.averageBpm - minBpm) / (maxBpm - minBpm))
              .clamp(0, 1)
              .toDouble();
          final height = 40 + (ratio * 120);

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${item.averageBpm}',
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: height,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFE57373), Color(0xFFD32F2F)],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.dayLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _serverFallHistoryTile(ServerFallHistoryItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _severityColor(item.status),
          child: const Icon(Icons.warning_amber_rounded, color: Colors.white),
        ),
        title: Text('Fall event - ${_statusLabel(item.status)}'),
        subtitle: Text(
          '${_formatDate(item.timestamp)} • ${item.locationText}\n'
          'Confidence: ${(item.confidence * 100).toStringAsFixed(1)}% • Source: ${item.source}',
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _emptyHistoryCard(String? error) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'No server fall history yet.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(error ?? 'Pull down to refresh when server is running.'),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                context.read<FallHistoryProvider>().refresh(force: true);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Color _severityColor(String status) {
    switch (status.toLowerCase()) {
      case 'alerted':
      case 'escalated':
        return const Color(0xFFE53935);
      case 'acknowledged':
      case 'dismissed':
        return const Color(0xFF43A047);
      case 'confirmed':
        return const Color(0xFFEF6C00);
      case 'pending':
        return const Color(0xFFF9A825);
      default:
        return const Color(0xFF546E7A);
    }
  }

  String _statusLabel(String status) {
    final normalized = status.toLowerCase();
    if (normalized.isEmpty) {
      return 'Unknown';
    }
    return normalized[0].toUpperCase() + normalized.substring(1);
  }

  String _formatDate(DateTime? dateTime) {
    if (dateTime == null) {
      return '--';
    }
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year;
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }
}
