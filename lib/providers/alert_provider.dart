import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AlertStatus { normal, pending, alerted, acknowledged }

class AlertProvider extends ChangeNotifier {
  static const _statusKey = 'alert_status_v1';
  static const _eventIdKey = 'alert_event_id_v1';
  static const _deadlineEpochMsKey = 'alert_deadline_epoch_ms_v1';
  static const _timeoutEscalationKey = 'alert_timeout_escalation_v1';

  AlertStatus _status = AlertStatus.normal;
  String? _activeEventId;
  DateTime? _countdownDeadlineUtc;
  bool _needsTimeoutEscalation = false;
  Timer? _ticker;
  bool _initialized = false;

  AlertStatus get status => _status;
  String? get activeEventId => _activeEventId;
  bool get initialized => _initialized;

  int get remainingSeconds {
    if (_status != AlertStatus.pending || _countdownDeadlineUtc == null) {
      return 0;
    }
    final now = DateTime.now().toUtc();
    final diff = _countdownDeadlineUtc!.difference(now).inSeconds;
    return diff > 0 ? diff : 0;
  }

  Future<void> initialize() async {
    if (_initialized) return;

    final prefs = await SharedPreferences.getInstance();
    _activeEventId = prefs.getString(_eventIdKey);
    _needsTimeoutEscalation = prefs.getBool(_timeoutEscalationKey) ?? false;

    final statusRaw = prefs.getString(_statusKey);
    _status = _parseStatus(statusRaw) ?? AlertStatus.normal;

    final deadlineEpoch = prefs.getInt(_deadlineEpochMsKey);
    if (deadlineEpoch != null) {
      _countdownDeadlineUtc = DateTime.fromMillisecondsSinceEpoch(
        deadlineEpoch,
        isUtc: true,
      );
    }

    _initialized = true;
    _ensureTicker();
    notifyListeners();
  }

  void setStatus(AlertStatus status) {
    _status = status;
    if (status != AlertStatus.pending) {
      _countdownDeadlineUtc = null;
      _stopTicker();
    } else {
      _ensureTicker();
    }
    unawaited(_persist());
    notifyListeners();
  }

  Future<void> startPending({
    required String eventId,
    DateTime? eventTimestamp,
    int durationSeconds = 60,
  }) async {
    _activeEventId = eventId;

    final nowUtc = DateTime.now().toUtc();
    final baseUtc = eventTimestamp?.toUtc() ?? nowUtc;
    final candidateDeadline = baseUtc.add(Duration(seconds: durationSeconds));

    if (_countdownDeadlineUtc == null ||
        _activeEventId != eventId ||
        _status != AlertStatus.pending) {
      _countdownDeadlineUtc = candidateDeadline;
    }

    _needsTimeoutEscalation = false;
    _status = AlertStatus.pending;
    _ensureTicker();
    await _persist();
    notifyListeners();
  }

  Future<void> markAlerted({String? eventId, bool timedOut = false}) async {
    if (eventId != null) _activeEventId = eventId;
    _status = AlertStatus.alerted;
    _countdownDeadlineUtc = null;
    _stopTicker();
    _needsTimeoutEscalation = timedOut;
    await _persist();
    notifyListeners();
  }

  Future<void> markAcknowledged({String? eventId}) async {
    if (eventId != null) _activeEventId = eventId;
    _status = AlertStatus.acknowledged;
    _countdownDeadlineUtc = null;
    _needsTimeoutEscalation = false;
    _stopTicker();
    await _persist();
    notifyListeners();

    await Future.delayed(const Duration(seconds: 3));
    if (_status == AlertStatus.acknowledged) {
      _status = AlertStatus.normal;
      await _persist();
      notifyListeners();
    }
  }

  bool takeTimeoutEscalationRequest() {
    if (!_needsTimeoutEscalation) return false;
    _needsTimeoutEscalation = false;
    unawaited(_persist());
    return true;
  }

  void reset() => setStatus(AlertStatus.normal);

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_statusKey, _status.name);

    if (_activeEventId == null || _activeEventId!.isEmpty) {
      await prefs.remove(_eventIdKey);
    } else {
      await prefs.setString(_eventIdKey, _activeEventId!);
    }

    if (_countdownDeadlineUtc == null) {
      await prefs.remove(_deadlineEpochMsKey);
    } else {
      await prefs.setInt(
        _deadlineEpochMsKey,
        _countdownDeadlineUtc!.millisecondsSinceEpoch,
      );
    }

    await prefs.setBool(_timeoutEscalationKey, _needsTimeoutEscalation);
  }

  void _ensureTicker() {
    if (_status != AlertStatus.pending) return;
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (_status != AlertStatus.pending || _countdownDeadlineUtc == null) {
        _stopTicker();
        return;
      }

      if (remainingSeconds <= 0) {
        _status = AlertStatus.alerted;
        _countdownDeadlineUtc = null;
        _needsTimeoutEscalation = true;
        _stopTicker();
        unawaited(_persist());
      }

      notifyListeners();
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  // Remaps any old persisted 'confirmed' value to alerted on load
  AlertStatus? _parseStatus(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    if (raw == 'confirmed') return AlertStatus.alerted;
    return AlertStatus.values
        .where((v) => v.name == raw)
        .cast<AlertStatus?>()
        .firstWhere((v) => v != null, orElse: () => null);
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}