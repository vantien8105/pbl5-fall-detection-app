import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserRole { owner, relative }

class AppProvider extends ChangeNotifier {
  AppProvider() {
    unawaited(initialize());
  }

  static const _roleKey = 'app_user_role_v1';

  UserRole _role = UserRole.owner;
  int _currentTab = 0;
  bool _initialized = false;

  UserRole get role => _role;
  int get currentTab => _currentTab;
  bool get initialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_roleKey)?.trim().toLowerCase();
    if (raw == UserRole.relative.name) {
      _role = UserRole.relative;
    } else {
      _role = UserRole.owner;
    }

    _initialized = true;
    notifyListeners();
  }

  static Future<String> loadSavedRoleName() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_roleKey)?.trim().toLowerCase();
    return raw == UserRole.relative.name
        ? UserRole.relative.name
        : UserRole.owner.name;
  }

  void setRole(UserRole role) {
    _role = role;
    unawaited(_persistRole());
    notifyListeners();
  }

  void setCurrentTab(int index) {
    _currentTab = index;
    notifyListeners();
  }

  Future<void> _persistRole() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_roleKey, _role.name);
  }
}
