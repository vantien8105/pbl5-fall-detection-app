import 'package:flutter/material.dart';

import '../../models/health_stat_model.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  static const List<WeeklyHeartRateStat> _weeklyHeartRate = [
    WeeklyHeartRateStat(dayLabel: 'Mon', averageBpm: 74),
    WeeklyHeartRateStat(dayLabel: 'Tue', averageBpm: 78),
    WeeklyHeartRateStat(dayLabel: 'Wed', averageBpm: 76),
    WeeklyHeartRateStat(dayLabel: 'Thu', averageBpm: 80),
    WeeklyHeartRateStat(dayLabel: 'Fri', averageBpm: 75),
    WeeklyHeartRateStat(dayLabel: 'Sat', averageBpm: 72),
    WeeklyHeartRateStat(dayLabel: 'Sun', averageBpm: 73),
  ];

  static final List<FallHistoryItem> _fallHistory = [
    FallHistoryItem(
      time: DateTime(2026, 3, 20, 8, 40),
      location: 'Hoa Khanh Bac, Da Nang',
      severity: 'Cancelled',
    ),
    FallHistoryItem(
      time: DateTime(2026, 2, 12, 19, 12),
      location: 'Hoa Khanh Bac, Da Nang',
      severity: 'Called for help',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final weeklyAverage =
        _weeklyHeartRate.map((e) => e.averageBpm).reduce((a, b) => a + b) ~/
        _weeklyHeartRate.length;

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Average Heart Rate (Weekly)'),
          const SizedBox(height: 10),
          _summaryCard(weeklyAverage),
          const SizedBox(height: 12),
          _heartRateChartCard(),
          const SizedBox(height: 20),
          _sectionTitle('Fall History'),
          const SizedBox(height: 10),
          ..._fallHistory.map(_fallHistoryTile),
        ],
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
          final ratio =
              ((item.averageBpm - minBpm) / (maxBpm - minBpm)).clamp(
                0,
                1,
              ).toDouble();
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

  Widget _fallHistoryTile(FallHistoryItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _severityColor(item.severity),
          child: const Icon(Icons.warning_amber_rounded, color: Colors.white),
        ),
        title: Text('Fall event - ${item.severity}'),
        subtitle: Text('${_formatDate(item.time)} • ${item.location}'),
      ),
    );
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'Called for help':
        return const Color(0xFFE53935);
      default:
        return const Color(0xFF43A047);
    }
  }

  String _formatDate(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year;
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }
}
