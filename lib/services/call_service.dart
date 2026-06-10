import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class CallService {
  static const _callChannel = MethodChannel('com.example.fall_detection/call');
  static const _stateChannel = EventChannel(
    'com.example.fall_detection/call_state',
  );

  static Stream<String> get callStateStream =>
      _stateChannel.receiveBroadcastStream().map((e) => e as String);

  /// Returns true if call was initiated, false if it failed
  static Future<bool> makeCall(String number) async {
    try {
      await _callChannel.invokeMethod('makeCall', {'number': number});
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<void> endCall() async {
    try {
      await _callChannel.invokeMethod('endCall');
    } catch (_) {}
  }

  static Future<bool> requestPermissions() async {
    final status = await Permission.phone.request();
    return status.isGranted;
  }
}
