import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/api_service.dart';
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
  final String? _authToken;
  String _serverUrl;

  late AlertProvider _alertProvider;
  StreamSubscription<FallDetectedEvent>? _fallSubscription;
  StreamSubscription<bool>? _connectionSubscription;
  Timer? _consistencyTimer;

  bool _started = false;
  bool _disposed = false;
  bool _isConnected = false;
  DateTime? _lastAlertSyncAt;
  FallDetectedEvent? _lastFallEvent;
  String? _lastError;

  bool get isConnected => _isConnected;
  FallDetectedEvent? get lastFallEvent => _lastFallEvent;
  String? get lastError => _lastError;
  String get serverUrl => _serverUrl;

  void attachAlertProvider(AlertProvider provider) {
    _alertProvider = provider;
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
    _connectionSubscription?.cancel();
    _apiService.dispose();

    _apiService = ApiService(serverUrl: _serverUrl);
    _bindApiStreams();
    await startSession();
    await _syncAlertStateFromServer();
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
    _apiService.connect(token: _authToken);
    _startConsistencySync();
  }

  void _startConsistencySync() {
    _consistencyTimer ??= Timer.periodic(const Duration(seconds: 5), (_) {
      if (_disposed || !_isConnected) {
        return;
      }
      unawaited(_syncAlertStateFromServer());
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
    _fallSubscription?.cancel();
    _connectionSubscription?.cancel();
    _apiService.dispose();
    super.dispose();
  }
}
