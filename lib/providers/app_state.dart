import 'package:flutter/material.dart';

enum UserRole { owner, relative }

enum AlertStatus { normal, countdown, alerting, cancelled }

class AppProvider extends ChangeNotifier {
  UserRole _role = UserRole.owner; // Mặc định là chủ thiết bị
  AlertStatus _status = AlertStatus.normal;

  UserRole get role => _role;
  AlertStatus get status => _status;

  void setRole(UserRole newRole) {
    _role = newRole;
    notifyListeners();
  }

  void setStatus(AlertStatus newStatus) {
    _status = newStatus;
    notifyListeners();
  }
}
