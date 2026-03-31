import 'package:flutter/foundation.dart';

enum UserRole { owner, relative }

class AppProvider extends ChangeNotifier {
  UserRole _role = UserRole.owner;
  int _currentTab = 0;

  UserRole get role => _role;
  int get currentTab => _currentTab;

  void setRole(UserRole role) {
    _role = role;
    notifyListeners();
  }

  void setCurrentTab(int index) {
    _currentTab = index;
    notifyListeners();
  }
}
