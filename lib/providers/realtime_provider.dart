import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../services/api_service.dart';
import '../services/location_service.dart';
import 'alert_provider.dart';

class RealtimeProvider extends ChangeNotifier {
  RealtimeProvider({
    required String serverUrl,
    required AlertProvider alertProvider,
    String? authToken,
  }) : _alertProvider = alertProvider,
       _authToken = authToken,
       _serverUrl = serverUrl,
       _apiService = ApiService(serverUrl: serverUrl) {
    _bootstrap();
  }

  ApiService _apiService;
  final LocationService _locationService = LocationService();
  final String? _authToken;
  String _serverUrl;
  String _role = 'owner';

  late AlertProvider _alertProvider;
  StreamSubscription<FallDetectedEvent>? _fallSubscription;
  StreamSubscription<HeartRateUpdate>? _heartRateSubscription;
  StreamSubscription<bool>? _connectionSubscription;
  Timer? _consistencyTimer;
  Timer? _deviceStatusTimer;
  Timer? _wearerLocationTimer;

  bool _started = false;
  bool _disposed = false;
  bool _isConnected = false;
  bool _deviceStatusInFlight = false;
  bool _wearerLocationInFlight = false;
  DateTime? _lastAlertSyncAt;
  FallDetectedEvent? _lastFallEvent;
  int? _latestBpm;
  DateTime? _latestBpmAt;
  Map<String, dynamic>? _wearerLocation;
  DateTime? _wearerLocationAt;
  String? _lastError;

  bool get isConnected => _isConnected;
  FallDetectedEvent? get lastFallEvent => _lastFallEvent;
  int? get latestBpm => _latestBpm;
  DateTime? get latestBpmAt => _latestBpmAt;
  Map<String, dynamic>? get wearerLocation => _wearerLocation;
  DateTime? get wearerLocationAt => _wearerLocationAt;
  String? get lastError => _lastError;
  String get serverUrl => _serverUrl;

  void attachAlertProvider(AlertProvider provider) {
    _alertProvider = provider;
  }

  void updateRole(String role) {
    final normalized = role.toLowerCase() == 'relative' ? 'relative' : 'owner';
    if (_role == normalized || _disposed) return;
    _role = normalized;
    unawaited(_syncWearerLocation());
  }

  Future<void> reconnect() async {
    if (_disposed) return;
    _apiService.connect(token: _authToken);
  }

  Future<void> syncAlertState({bool force = false}) async {
    if (_disposed) {
      return;
    }
    await _syncAlertStateFromServer(force: force);
  }

  Future<void> updateServerUrl(String serverUrl) async {
    final cleaned = serverUrl.trim();
    if (cleaned.isEmpty || cleaned == _serverUrl || _disposed) return;

    _serverUrl = cleaned;
    _fallSubscription?.cancel();
    _heartRateSubscription?.cancel();
    _connectionSubscription?.cancel();
    _apiService.dispose();

    _apiService = ApiService(serverUrl: _serverUrl);
    _bindApiStreams();
    await startSession();
    await _syncAlertStateFromServer();
    await _syncDeviceStatus();
    await _syncWearerLocation();
    _apiService.connect(token: _authToken);
    notifyListeners();
  }

  Future<void> startSession() async {
    try {
      await _apiService.startSession();
      _lastError = null;
      notifyListeners();
    } catch (e) {
      _lastError = 'startSession failed: $e';
      notifyListeners();
    }
  }

  Future<String> testServerConnection() async {
    try {
      final response = await _apiService.getServerStatus();
      final status = response['status']?.toString() ?? 'ok';
      _lastError = null;
      notifyListeners();
      return 'Server reachable: $status';
    } catch (e) {
      _lastError = 'server test failed: $e';
      notifyListeners();
      return 'Server unreachable: $e';
    }
  }

  Future<void> sendFallResponse({
    required String action,
    String? note,
    String source = 'mobile_app',
  }) async {
    try {
      final targetEventId = _resolveActiveEventId();
      await _apiService.sendFallResponse(
        action: action,
        eventId: targetEventId,
        note: note,
        source: source,
      );

      final normalized = action.toLowerCase();
      if (normalized == 'dismiss' || normalized == 'acknowledge') {
        await _alertProvider.markAcknowledged(eventId: targetEventId);
      }
      // No local state change for 'confirm' — server processes it and emits
      // fallResponseUpdated with status='alerted' back through the socket,
      // which _bindApiStreams handles automatically.

      _lastError = null;
      notifyListeners();
    } catch (e) {
      _lastError = 'sendFallResponse failed: $e';
      notifyListeners();
    }
  }

  Future<void> triggerEscalation({
    required List<Map<String, String>> callContacts,
    required List<Map<String, String>> smsContacts,
    Map<String, dynamic>? location,
    String reason = 'owner_timeout',
    String source = 'mobile_app',
  }) async {
    try {
      final targetEventId = _resolveActiveEventId();
      await _apiService.triggerEscalation(
        eventId: targetEventId,
        callContacts: callContacts,
        smsContacts: smsContacts,
        location: location,
        reason: reason,
        source: source,
      );
      await _alertProvider.markAlerted(eventId: targetEventId);
      _lastError = null;
      notifyListeners();
    } catch (e) {
      _lastError = 'triggerEscalation failed: $e';
      notifyListeners();
    }
  }

  Future<void> _bootstrap() async {
    if (_started || _disposed) return;
    _started = true;

    await _alertProvider.initialize();
    _bindApiStreams();

    await startSession();
    await _syncAlertStateFromServer();
    await _syncDeviceStatus();
    _apiService.connect(token: _authToken);
    _startConsistencySync();
    _startTelemetrySync();
  }

  void _startConsistencySync() {
    _consistencyTimer ??= Timer.periodic(const Duration(seconds: 5), (_) {
      if (_disposed || !_isConnected) {
        return;
      }
      unawaited(_syncAlertStateFromServer());
    });
  }

  void _startTelemetrySync() {
    _deviceStatusTimer ??= Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(_syncDeviceStatus());
    });

    _wearerLocationTimer ??= Timer.periodic(const Duration(seconds: 10), (_) {
      unawaited(_syncWearerLocation());
    });
  }

  void _bindApiStreams() {
    _connectionSubscription = _apiService.connectionStream.listen((connected) {
      _isConnected = connected;
      if (connected) {
        unawaited(_syncAlertStateFromServer());
      }
      notifyListeners();
    });

    _heartRateSubscription = _apiService.heartRateStream.listen((update) {
      _latestBpm = update.bpm;
      _latestBpmAt = update.timestamp ?? DateTime.now();
      _lastError = null;
      notifyListeners();
    });

    _fallSubscription = _apiService.fallDetectedStream.listen((event) async {
      final eventId = event.eventId;
      if (eventId != null && eventId.isNotEmpty) {
        _lastFallEvent = event;
      }
      _lastError = null;
      final status = (event.status ?? 'pending').toLowerCase();

      if (eventId != null && status == 'pending') {
        await _alertProvider.startPending(
          eventId: eventId,
          eventTimestamp: event.timestamp,
        );
      } else if (eventId != null &&
          (status == 'confirmed' || status == 'alerted')) {
        // 'confirmed' from old server data remapped to alerted
        await _alertProvider.markAlerted(eventId: eventId);
      } else if (eventId != null &&
          (status == 'acknowledged' || status == 'dismissed')) {
        await _alertProvider.markAcknowledged(eventId: eventId);
      }

      notifyListeners();
    });
  }

  Future<void> _syncDeviceStatus() async {
    if (_disposed || _deviceStatusInFlight) return;
    _deviceStatusInFlight = true;

    try {
      final response = await _apiService.getDeviceStatus();
      final device = response['device'];
      if (device is Map) {
        final rawBpm = device['last_bpm'];
        final bpm = rawBpm is num ? rawBpm.round() : int.tryParse('$rawBpm');
        if (bpm != null) {
          _latestBpm = bpm;
          final ts = device['last_seen']?.toString();
          _latestBpmAt = ts == null ? DateTime.now() : DateTime.tryParse(ts);
        }
      }
    } catch (e) {
      _lastError = 'device status sync failed: $e';
    } finally {
      _deviceStatusInFlight = false;
      notifyListeners();
    }
  }

  Future<void> _syncWearerLocation() async {
    if (_disposed || _wearerLocationInFlight) return;
    _wearerLocationInFlight = true;

    try {
      if (_role == 'owner') {
        await _publishOwnerLocation();
      } else {
        await _fetchWearerLocation();
      }
    } catch (e) {
      _lastError = 'wearer location sync failed: $e';
    } finally {
      _wearerLocationInFlight = false;
      notifyListeners();
    }
  }

  Future<void> _publishOwnerLocation() async {
    final serviceEnabled = await _locationService.isServiceEnabled();
    if (!serviceEnabled) return;

    final permission = await _locationService.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    final position = await _locationService.getCurrentPosition();
    await _apiService.updateWearerLocation(
      lat: position.latitude,
      lng: position.longitude,
      accuracy: position.accuracy,
      speed: position.speed,
      heading: position.heading,
      source: 'owner_phone',
    );

    _wearerLocation = _locationFromPosition(position);
    _wearerLocationAt = DateTime.now();
  }

  Future<void> _fetchWearerLocation() async {
    final response = await _apiService.getWearerLocation();
    final location = _normalizeLocation(response['location']);
    if (location == null) return;

    _wearerLocation = location;
    final updatedAtRaw = location['updated_at']?.toString();
    _wearerLocationAt = updatedAtRaw == null
        ? DateTime.now()
        : DateTime.tryParse(updatedAtRaw);
  }

  Map<String, dynamic>? _normalizeLocation(dynamic raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final lat = _toDouble(map['lat'] ?? map['latitude']);
    final lng = _toDouble(map['lng'] ?? map['longitude']);
    if (lat == null || lng == null) return null;

    return {...map, 'lat': lat, 'lng': lng};
  }

  Map<String, dynamic> _locationFromPosition(Position position) {
    return {
      'lat': position.latitude,
      'lng': position.longitude,
      'accuracy_m': position.accuracy,
      'speed_mps': position.speed,
      'heading': position.heading,
      'updated_at': DateTime.now().toIso8601String(),
      'source': 'owner_phone',
    };
  }

  double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value');
  }

  Future<void> _syncAlertStateFromServer({bool force = false}) async {
    try {
      if (!force && _lastAlertSyncAt != null) {
        final elapsed = DateTime.now().difference(_lastAlertSyncAt!);
        if (elapsed.inSeconds < 3) {
          return;
        }
      }

      final rows = await _apiService.getFallHistory(limit: 20);
      if (rows.isEmpty) return;

      final active = rows.firstWhere((entry) {
        final status = (entry['status']?.toString() ?? '').toLowerCase();
        return status == 'pending' ||
            status == 'alerted' ||
            status == 'confirmed';
      }, orElse: () => rows.first);
      if (active.isEmpty) return;

      final status = (active['status']?.toString() ?? '').toLowerCase();
      final eventId =
          active['id']?.toString() ?? active['event_id']?.toString();
      final timestampRaw = active['timestamp']?.toString();
      final ts = timestampRaw == null ? null : DateTime.tryParse(timestampRaw);

      _lastFallEvent = FallDetectedEvent.fromSocketData(active);

      if (eventId == null || eventId.isEmpty) return;

      if (status == 'pending') {
        await _alertProvider.startPending(eventId: eventId, eventTimestamp: ts);
      } else if (status == 'confirmed' || status == 'alerted') {
        // 'confirmed' from old server data remapped to alerted
        await _alertProvider.markAlerted(eventId: eventId);
      } else if (status == 'acknowledged' || status == 'dismissed') {
        await _alertProvider.markAcknowledged(eventId: eventId);
      } else {
        _alertProvider.reset();
      }

      _lastAlertSyncAt = DateTime.now();

      notifyListeners();
    } catch (e) {
      _lastError = 'syncAlertState failed: $e';
      notifyListeners();
    }
  }

  String? _resolveActiveEventId() {
    return _lastFallEvent?.eventId ?? _alertProvider.activeEventId;
  }

  @override
  void dispose() {
    _disposed = true;
    _consistencyTimer?.cancel();
    _deviceStatusTimer?.cancel();
    _wearerLocationTimer?.cancel();
    _fallSubscription?.cancel();
    _heartRateSubscription?.cancel();
    _connectionSubscription?.cancel();
    _apiService.dispose();
    super.dispose();
  }
}
