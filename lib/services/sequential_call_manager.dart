import 'dart:async';
import 'package:flutter/material.dart';

import 'call_service.dart';

enum CallSequenceStatus { idle, calling, failed }

class SequentialCallManager {
  final List<String> numbers;
  final Duration noAnswerTimeout;
  final Duration betweenCallDelay;

  SequentialCallManager({
    required this.numbers,
    this.noAnswerTimeout = const Duration(seconds: 30),
    this.betweenCallDelay = const Duration(seconds: 10),
  });

  final _statusController = StreamController<CallUpdate>.broadcast();
  Stream<CallUpdate> get updates => _statusController.stream;

  StreamSubscription? _stateSub;
  Timer? _noAnswerTimer;
  bool _running = false;
  bool _wasOffhook = false;
  bool _advancing = false;
  int _currentIndex = 0;
  int _cycleCount = 0;
  String _currentNumber = '';

  // ── Public ───────────────────────────────────────────────────────────

  Future<void> start() async {
    if (numbers.isEmpty || _running) return;

    final granted = await CallService.requestPermissions();
    if (!granted) {
      _emit(CallSequenceStatus.failed, message: 'Permission denied');
      return;
    }

    _running = true;
    _advancing = false;
    _currentIndex = 0;
    _cycleCount = 0;

    // Subscribe once for the entire session
    _stateSub?.cancel();
    _stateSub = CallService.callStateStream.listen(_onCallState);

    await _callCurrent();
  }

  void stop() {
    _running = false;
    _advancing = false;
    _wasOffhook = false;
    _noAnswerTimer?.cancel();
    _stateSub?.cancel();
    _stateSub = null;
    _emit(CallSequenceStatus.idle, message: 'Stopped');
  }

  void dispose() {
    stop();
    _statusController.close();
  }

  // ── Call state ───────────────────────────────────────────────────────

  void _onCallState(String state) {
    if (!_running) return;

    if (state == 'offhook') {
      _wasOffhook = true;
      _noAnswerTimer?.cancel(); // call connected, cancel no-answer timer
    }

    if (state == 'idle' && _wasOffhook) {
      _wasOffhook = false;
      _noAnswerTimer?.cancel();
      _advance();
    }
  }

  // ── Calling ──────────────────────────────────────────────────────────

  Future<void> _callCurrent() async {
    if (!_running) return;

    // Delay BEFORE every call — gives system time to settle
    // and prevents the state stream from carrying over events
    await Future.delayed(betweenCallDelay);

    if (!_running) return; // check again after delay

    _currentNumber = numbers[_currentIndex];
    _wasOffhook = false;
    _advancing = false;

    debugPrint('[SCM] Calling $_currentNumber (index=$_currentIndex cycle=$_cycleCount)');

    _emit(
      CallSequenceStatus.calling,
      message: 'Calling $_currentNumber',
      number: _currentNumber,
      index: _currentIndex,
      cycle: _cycleCount,
    );

    final success = await CallService.makeCall(_currentNumber);

    if (!_running) return;

    if (!success) {
      debugPrint('[SCM] makeCall failed for $_currentNumber, skipping');
      _emit(
        CallSequenceStatus.calling,
        message: 'Could not call $_currentNumber, skipping...',
        number: _currentNumber,
      );
      _advance();
      return;
    }

    // No-answer timeout — if never went offhook, skip
    _noAnswerTimer?.cancel();
    _noAnswerTimer = Timer(noAnswerTimeout, () async {
      if (!_running || _advancing) return;
      debugPrint('[SCM] No answer timeout for $_currentNumber');
      await CallService.endCall();
      _advance();
    });
  }

  // ── Advance — single entry point ─────────────────────────────────────

  void _advance() {
    if (!_running || _advancing) return;
    _advancing = true;
    _noAnswerTimer?.cancel();

    _currentIndex++;
    if (_currentIndex >= numbers.length) {
      _currentIndex = 0;
      _cycleCount++;
      debugPrint('[SCM] Cycle $_cycleCount — looping back to start');
      _emit(
        CallSequenceStatus.calling,
        message: 'Cycle $_cycleCount — looping...',
        cycle: _cycleCount,
      );
    }

    debugPrint('[SCM] Advancing to index=$_currentIndex');
    _callCurrent(); // delay is inside _callCurrent
  }

  // ── Emit ─────────────────────────────────────────────────────────────

  void _emit(
    CallSequenceStatus status, {
    String message = '',
    String? number,
    int? index,
    int? cycle,
  }) {
    if (!_statusController.isClosed) {
      _statusController.add(CallUpdate(
        status: status,
        message: message,
        currentNumber: number ?? _currentNumber,
        currentIndex: index ?? _currentIndex,
        cycleCount: cycle ?? _cycleCount,
      ));
    }
  }
}

class CallUpdate {
  final CallSequenceStatus status;
  final String message;
  final String currentNumber;
  final int currentIndex;
  final int cycleCount;

  const CallUpdate({
    required this.status,
    required this.message,
    required this.currentNumber,
    required this.currentIndex,
    required this.cycleCount,
  });
}