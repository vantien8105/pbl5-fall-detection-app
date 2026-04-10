import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/api_service.dart';
import 'alert_provider.dart';

class RealtimeProvider extends ChangeNotifier {
  RealtimeProvider({
    required String serverUrl,
    required AlertProvider alertProvider,
    String? authToken,
  })  : _alertProvider = alertProvider,
        _authToken = authToken,
        _apiService = ApiService(serverUrl: serverUrl) {
    _bootstrap();
  }

  final ApiService _apiService;
  final String? _authToken;

  late AlertProvider _alertProvider;
  StreamSubscription<FallDetectedEvent>? _fallSubscription;
  StreamSubscription<bool>? _connectionSubscription;

  bool _started = false;
  bool _isConnected = false;
  FallDetectedEvent? _lastFallEvent;
  String? _lastError;

  bool get isConnected => _isConnected;
  FallDetectedEvent? get lastFallEvent => _lastFallEvent;
  String? get lastError => _lastError;

  void attachAlertProvider(AlertProvider provider) {
    _alertProvider = provider;
  }

  Future<void> reconnect() async {
    _apiService.disconnect();
    _apiService.connect(token: _authToken);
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

  Future<void> _bootstrap() async {
    if (_started) {
      return;
    }
    _started = true;

    _connectionSubscription = _apiService.connectionStream.listen((connected) {
      _isConnected = connected;
      notifyListeners();
    });

    _fallSubscription = _apiService.fallDetectedStream.listen((event) {
      _lastFallEvent = event;
      _lastError = null;
      _alertProvider.setStatus(AlertStatus.alerting);
      notifyListeners();
    });

    await startSession();
    _apiService.connect(token: _authToken);
  }

  @override
  void dispose() {
    _fallSubscription?.cancel();
    _connectionSubscription?.cancel();
    _apiService.dispose();
    super.dispose();
  }
}
