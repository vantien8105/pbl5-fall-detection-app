import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';

class ProfileProvider extends ChangeNotifier {
  ProfileProvider() {
    unawaited(initialize());
  }

  static const _ownerProfileKey = 'owner_profile_v1';
  static const _relativeProfileKey = 'relative_profile_v1';

  OwnerProfile _owner = const OwnerProfile(
    name: 'Nguyen Van Tien',
    age: 72,
    gender: Gender.male,
    mobility: MobilityLevel.moderate,
    address: 'Hoa Khanh, TP. Da Nang',
    avatarUrl: '',
  );

  RelativeProfile _relative = const RelativeProfile(
    name: 'Nguyen Manh Kien',
    age: 38,
    gender: Gender.female,
    relationship: 'Con gai',
    address: 'Son Tra, TP. Da Nang',
    avatarUrl: '',
  );

  int _mockHeartRate = 78;
  String _mockCurrentLocation = '10.7769, 106.7009';
  bool _initialized = false;

  OwnerProfile get owner => _owner;
  RelativeProfile get relative => _relative;
  int get mockHeartRate => _mockHeartRate;
  String get mockCurrentLocation => _mockCurrentLocation;
  bool get initialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    final ownerRaw = prefs.getString(_ownerProfileKey);
    if (ownerRaw != null && ownerRaw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(ownerRaw);
        if (decoded is Map) {
          _owner = OwnerProfile.fromJson(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }

    final relativeRaw = prefs.getString(_relativeProfileKey);
    if (relativeRaw != null && relativeRaw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(relativeRaw);
        if (decoded is Map) {
          _relative = RelativeProfile.fromJson(
            Map<String, dynamic>.from(decoded),
          );
        }
      } catch (_) {}
    }

    _initialized = true;
    notifyListeners();
  }

  void updateOwner(OwnerProfile profile) {
    _owner = profile;
    unawaited(_persistOwner());
    notifyListeners();
  }

  void updateRelative(RelativeProfile profile) {
    _relative = profile;
    unawaited(_persistRelative());
    notifyListeners();
  }

  void updateMockVitals({int? heartRate, String? location}) {
    _mockHeartRate = heartRate ?? _mockHeartRate;
    _mockCurrentLocation = location ?? _mockCurrentLocation;
    notifyListeners();
  }

  Future<void> _persistOwner() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ownerProfileKey, jsonEncode(_owner.toJson()));
  }

  Future<void> _persistRelative() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_relativeProfileKey, jsonEncode(_relative.toJson()));
  }
}
