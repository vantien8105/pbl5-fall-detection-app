import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class FallDetectedEvent {
  const FallDetectedEvent({
    required this.eventId,
    required this.sessionId,
    required this.timestamp,
    required this.status,
    required this.fsmState,
    required this.features,
    required this.location,
    required this.raw,
  });

  final String? eventId;
  final String? sessionId;
  final DateTime? timestamp;
  final String? status;
  final String? fsmState;
  final Map<String, dynamic>? features;
  final Map<String, dynamic>? location;
  final Map<String, dynamic> raw;

  factory FallDetectedEvent.fromSocketData(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final ts = map['timestamp'];
      return FallDetectedEvent(
        eventId: map['event_id']?.toString() ?? map['id']?.toString(),
        sessionId: map['session_id']?.toString(),
        timestamp: ts is String ? DateTime.tryParse(ts) : null,
        status: map['status']?.toString(),
        fsmState: map['fsm_state']?.toString(),
        features: map['features'] is Map
            ? Map<String, dynamic>.from(
                map['features'] as Map<dynamic, dynamic>,
              )
            : null,
        location: map['location'] is Map
            ? Map<String, dynamic>.from(
                map['location'] as Map<dynamic, dynamic>,
              )
            : null,
        raw: map,
      );
    }

    return FallDetectedEvent(
      eventId: null,
      sessionId: null,
      timestamp: null,
      status: null,
      fsmState: null,
      features: null,
      location: null,
      raw: {'data': data},
    );
  }
}

class HeartRateUpdate {
  const HeartRateUpdate({
    required this.bpm,
    required this.timestamp,
    required this.raw,
  });

  final int bpm;
  final DateTime? timestamp;
  final Map<String, dynamic> raw;

  factory HeartRateUpdate.fromSocketData(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final rawBpm = map['bpm'];
      final bpm = rawBpm is num ? rawBpm.round() : int.tryParse('$rawBpm') ?? 0;
      final ts = map['timestamp'];
      return HeartRateUpdate(
        bpm: bpm,
        timestamp: ts is String ? DateTime.tryParse(ts) : null,
        raw: map,
      );
    }

    return HeartRateUpdate(bpm: 0, timestamp: null, raw: {'data': data});
  }
}

class ApiService {
  static const bool _enableVerboseLogs = bool.fromEnvironment(
    'API_VERBOSE_LOGS',
    defaultValue: false,
  );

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
  final StreamController<HeartRateUpdate> _heartRateController =
      StreamController<HeartRateUpdate>.broadcast();
  final StreamController<bool> _connectionController =
      StreamController<bool>.broadcast();

  IO.Socket? _socket;
  bool _manuallyDisconnected = false;
  bool _disposed = false;

  Stream<FallDetectedEvent> get fallDetectedStream =>
      _fallDetectedController.stream;
  Stream<HeartRateUpdate> get heartRateStream => _heartRateController.stream;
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

    // Keep existing active socket to avoid unnecessary disconnect/connect churn.
    if (_socket != null && (_socket?.connected ?? false)) {
      _manuallyDisconnected = false;
      return;
    }

    _manuallyDisconnected = false;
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

  Future<Map<String, dynamic>> getServerStatus({
    String path = '/api/status',
    Map<String, String>? headers,
  }) async {
    return _getJson(path: path, headers: headers);
  }

  Future<Map<String, dynamic>> getDeviceStatus({
    Map<String, String>? headers,
  }) async {
    return _getJson(path: '/api/device/status', headers: headers);
  }

  Future<Map<String, dynamic>> getWearerLocation({
    Map<String, String>? headers,
  }) async {
    return _getJson(path: '/api/wearer-location', headers: headers);
  }

  Future<Map<String, dynamic>> updateWearerLocation({
    required double lat,
    required double lng,
    double? accuracy,
    double? speed,
    double? heading,
    String source = 'owner_phone',
    Map<String, String>? headers,
  }) {
    return _postJson(
      path: '/api/wearer-location',
      headers: headers,
      body: {
        'lat': lat,
        'lng': lng,
        'accuracy': accuracy,
        'speed': speed,
        'heading': heading,
        'source': source,
      },
    );
  }

  Future<List<Map<String, dynamic>>> getFallHistory({
    int limit = 50,
    Map<String, String>? headers,
  }) async {
    final normalizedLimit = limit.clamp(1, 200);
    final response = await _getJson(
      path: '/api/fall-history?limit=$normalizedLimit',
      headers: headers,
    );

    final falls = response['falls'];
    if (falls is! List) {
      return const <Map<String, dynamic>>[];
    }

    return falls
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> registerDevice({
    required String token,
    required String role,
    required String platform,
    String? deviceName,
    Map<String, String>? headers,
  }) {
    return _postJson(
      path: '/api/register-device',
      headers: headers,
      body: {
        'fcm_token': token,
        'role': role,
        'platform': platform,
        'device_name': deviceName,
      },
    );
  }

  Future<Map<String, dynamic>> sendFallResponse({
    required String action,
    String? eventId,
    String? note,
    String source = 'mobile_app',
    Map<String, String>? headers,
  }) {
    return _postJson(
      path: '/api/fall-response',
      headers: headers,
      body: {
        'event_id': eventId,
        'action': action,
        'note': note,
        'source': source,
      },
    );
  }

  Future<Map<String, dynamic>> triggerEscalation({
    required String? eventId,
    required List<Map<String, String>> callContacts,
    required List<Map<String, String>> smsContacts,
    Map<String, dynamic>? location,
    String reason = 'owner_timeout',
    String source = 'mobile_app',
    Map<String, String>? headers,
  }) {
    return _postJson(
      path: '/api/fall-escalation',
      headers: headers,
      body: {
        'event_id': eventId,
        'reason': reason,
        'source': source,
        'location': location,
        'call_contacts': callContacts,
        'sms_contacts': smsContacts,
      },
    );
  }

  void disconnect() {
    _manuallyDisconnected = true;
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
    _heartRateController.close();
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
      _safeDebugLog('Socket connected');
      _connectionController.add(true);
    });

    socket.onDisconnect((_) {
      _safeDebugLog('Socket disconnected');
      _connectionController.add(false);
    });

    socket.onConnectError((error) {
      _safeDebugLog('Socket connect error: $error');
      _connectionController.add(false);
    });

    socket.onError((error) {
      _safeDebugLog('Socket error: $error');
      _connectionController.add(false);
    });

    socket.on('fallDetected', (data) {
      _emitFallEvent(data);
    });

    socket.on('fallResponseUpdated', (data) {
      _emitFallEvent(data);
    });

    socket.on('fallProcessingUpdated', (data) {
      _emitFallEvent(data);
    });

    socket.on('heartRateUpdated', (data) {
      _emitHeartRate(data);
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

  Future<Map<String, dynamic>> _getJson({
    required String path,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$serverUrl$path');
    final client = HttpClient();

    try {
      final request = await client.getUrl(uri);
      headers?.forEach(request.headers.set);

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

  void _emitFallEvent(dynamic data) {
    final event = FallDetectedEvent.fromSocketData(data);
    if (!_fallDetectedController.isClosed) {
      _fallDetectedController.add(event);
    }
  }

  void _emitHeartRate(dynamic data) {
    final update = HeartRateUpdate.fromSocketData(data);
    if (_heartRateController.isClosed) {
      return;
    }
    _heartRateController.add(update);
  }

  void _safeDebugLog(String message) {
    if (kDebugMode && _enableVerboseLogs) {
      debugPrint('[ApiService] $message');
    }
  }
}
