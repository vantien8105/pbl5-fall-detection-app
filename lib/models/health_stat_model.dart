class HealthStatModel {
  const HealthStatModel({
    required this.timestamp,
    required this.heartRate,
    required this.steps,
  });

  final DateTime timestamp;
  final int heartRate;
  final int steps;
}

class WeeklyHeartRateStat {
  const WeeklyHeartRateStat({required this.dayLabel, required this.averageBpm});

  final String dayLabel;
  final int averageBpm;
}

class FallHistoryItem {
  const FallHistoryItem({
    required this.time,
    required this.location,
    required this.severity,
  });

  final DateTime time;
  final String location;
  final String severity;
}
