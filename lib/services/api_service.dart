import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class FallDetectedEvent {
  const FallDetectedEvent({
    required this.sessionId,
    required this.timestamp,
    required this.fsmState,
    required this.features,
    required this.raw,
  });

  final String? sessionId;
  final DateTime? timestamp;
  final String? fsmState;
  final Map<String, dynamic>? features;
  final Map<String, dynamic> raw;

  factory FallDetectedEvent.fromSocketData(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final ts = map['timestamp'];
      return FallDetectedEvent(
        sessionId: map['session_id']?.toString(),
        timestamp: ts is String ? DateTime.tryParse(ts) : null,
        fsmState: map['fsm_state']?.toString(),
        features: map['features'] is Map
            ? Map<String, dynamic>.from(map['features'] as Map<dynamic, dynamic>)
            : null,
        raw: map,
      );
    }

    return FallDetectedEvent(
      sessionId: null,
      timestamp: null,
      fsmState: null,
      features: null,
      raw: {'data': data},
    );
  }
}

class ApiService {
  ApiService({
    required this.serverUrl,
    this.sessionStartPath = '/api/session/start',
    this.fallbackSessionStartPath = '/api/session/new',
  });

  final String serverUrl;
  final String sessionStartPath;
  final String fallbackSessionStartPath;

  final StreamController<FallDetectedEvent> _fallDetectedController =
      StreamController<FallDetectedEvent>.broadcast();
  final StreamController<bool> _connectionController =
      StreamController<bool>.broadcast();

  IO.Socket? _socket;
  Timer? _reconnectTimer;
  bool _manuallyDisconnected = false;
  bool _disposed = false;
  int _manualReconnectAttempt = 0;

  Stream<FallDetectedEvent> get fallDetectedStream =>
      _fallDetectedController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;
  bool get isConnected => _socket?.connected ?? false;

  void connect({
    String? token,
    Map<String, dynamic>? query,
    Duration timeout = const Duration(seconds: 10),
  }) {
    if (_disposed) {
      throw StateError('ApiService is already disposed.');
    }

    _manuallyDisconnected = false;
    _reconnectTimer?.cancel();
    _createAndConnectSocket(token: token, query: query, timeout: timeout);
  }

  Future<Map<String, dynamic>> startSession({
    Map<String, dynamic>? payload,
    Map<String, String>? headers,
  }) async {
    final body = payload ?? <String, dynamic>{};

    try {
      return await _postJson(
        path: sessionStartPath,
        body: body,
        headers: headers,
      );
    } on HttpException catch (e) {
      if (e.message.contains('404')) {
        return _postJson(
          path: fallbackSessionStartPath,
          body: body,
          headers: headers,
        );
      }
      rethrow;
    }
  }

  void disconnect() {
    _manuallyDisconnected = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _connectionController.add(false);
    _disposeSocket();
  }

  void dispose() {
    if (_disposed) {
      return;
    }

    _disposed = true;
    disconnect();
    _fallDetectedController.close();
    _connectionController.close();
  }

  void _createAndConnectSocket({
    String? token,
    Map<String, dynamic>? query,
    required Duration timeout,
  }) {
    _disposeSocket();

    final optionsBuilder = IO.OptionBuilder()
        .setTransports(['websocket'])
        .disableAutoConnect()
        .setTimeout(timeout.inMilliseconds)
        .enableReconnection()
        .setReconnectionAttempts(999999)
        .setReconnectionDelay(1000)
        .setReconnectionDelayMax(10000);

    if (query != null && query.isNotEmpty) {
      optionsBuilder.setQuery(query);
    }

    if (token != null && token.isNotEmpty) {
      optionsBuilder.setExtraHeaders({'Authorization': 'Bearer $token'});
    }

    final socket = IO.io(serverUrl, optionsBuilder.build());
    _socket = socket;

    socket.onConnect((_) {
      _manualReconnectAttempt = 0;
      _safeDebugLog('Socket connected');
      _connectionController.add(true);
    });

    socket.onDisconnect((_) {
      _safeDebugLog('Socket disconnected');
      _connectionController.add(false);
      _scheduleManualReconnect();
    });

    socket.onConnectError((error) {
      _safeDebugLog('Socket connect error: $error');
      _connectionController.add(false);
      _scheduleManualReconnect();
    });

    socket.onError((error) {
      _safeDebugLog('Socket error: $error');
      _connectionController.add(false);
    });

    socket.on('fallDetected', (data) {
      final event = FallDetectedEvent.fromSocketData(data);
      if (!_fallDetectedController.isClosed) {
        _fallDetectedController.add(event);
      }
    });

    socket.connect();
  }

  Future<Map<String, dynamic>> _postJson({
    required String path,
    required Map<String, dynamic> body,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$serverUrl$path');
    final client = HttpClient();

    try {
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');

      headers?.forEach(request.headers.set);
      request.write(jsonEncode(body));

      final response = await request.close();
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'HTTP ${response.statusCode} for $path. Body: $responseBody',
          uri: uri,
        );
      }

      if (responseBody.trim().isEmpty) {
        return <String, dynamic>{};
      }

      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      return <String, dynamic>{'data': decoded};
    } finally {
      client.close();
    }
  }

  void _scheduleManualReconnect() {
    if (_disposed || _manuallyDisconnected || isConnected) {
      return;
    }

    if (_reconnectTimer?.isActive ?? false) {
      return;
    }

    _manualReconnectAttempt++;
    final nextSeconds = (_manualReconnectAttempt * 2).clamp(2, 30);
    _reconnectTimer = Timer(Duration(seconds: nextSeconds), () {
      if (_disposed || _manuallyDisconnected || isConnected) {
        return;
      }

      _safeDebugLog('Manual reconnect attempt: $_manualReconnectAttempt');
      _socket?.connect();
    });
  }

  void _disposeSocket() {
    final socket = _socket;
    if (socket == null) {
      return;
    }

    socket.clearListeners();
    socket.dispose();
    socket.disconnect();
    _socket = null;
  }

  void _safeDebugLog(String message) {
    if (kDebugMode) {
      debugPrint('[ApiService] $message');
    }
  }
}
