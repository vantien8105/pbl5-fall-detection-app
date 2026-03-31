import 'package:flutter/foundation.dart';

enum AlertStatus { normal, countdown, alerting, cancelled }

class AlertProvider extends ChangeNotifier {
  AlertStatus _status = AlertStatus.normal;

  AlertStatus get status => _status;

  void setStatus(AlertStatus status) {
    _status = status;
    notifyListeners();
  }

  void reset() => setStatus(AlertStatus.normal);
}
