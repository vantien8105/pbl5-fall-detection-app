class ServerFallHistoryItem {
  const ServerFallHistoryItem({
    required this.id,
    required this.timestamp,
    required this.status,
    required this.source,
    required this.confidence,
    required this.locationText,
  });

  final String id;
  final DateTime? timestamp;
  final String status;
  final String source;
  final double confidence;
  final String locationText;

  factory ServerFallHistoryItem.fromServerJson(Map<String, dynamic> json) {
    final location = json['location'];
    String locationText = 'Unknown location';

    if (location is Map) {
      final text = location['text']?.toString().trim();
      if (text != null && text.isNotEmpty) {
        locationText = text;
      } else {
        final lat = location['lat'];
        final lng = location['lng'];
        if (lat != null && lng != null) {
          locationText = '$lat, $lng';
        }
      }
    }

    final ts = json['timestamp']?.toString();
    return ServerFallHistoryItem(
      id: json['id']?.toString() ?? json['event_id']?.toString() ?? 'unknown',
      timestamp: ts == null ? null : DateTime.tryParse(ts),
      status: json['status']?.toString() ?? 'unknown',
      source: json['source']?.toString() ?? 'unknown',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      locationText: locationText,
    );
  }

  factory ServerFallHistoryItem.fromCacheJson(Map<String, dynamic> json) {
    final ts = json['timestamp']?.toString();
    return ServerFallHistoryItem(
      id: json['id']?.toString() ?? 'unknown',
      timestamp: ts == null ? null : DateTime.tryParse(ts),
      status: json['status']?.toString() ?? 'unknown',
      source: json['source']?.toString() ?? 'unknown',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      locationText: json['locationText']?.toString() ?? 'Unknown location',
    );
  }

  Map<String, dynamic> toCacheJson() {
    return {
      'id': id,
      'timestamp': timestamp?.toIso8601String(),
      'status': status,
      'source': source,
      'confidence': confidence,
      'locationText': locationText,
    };
  }
}
