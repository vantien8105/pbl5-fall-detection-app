import 'package:flutter/foundation.dart';

import '../models/user_model.dart';

class ProfileProvider extends ChangeNotifier {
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

  OwnerProfile get owner => _owner;
  RelativeProfile get relative => _relative;
  int get mockHeartRate => _mockHeartRate;
  String get mockCurrentLocation => _mockCurrentLocation;

  void updateOwner(OwnerProfile profile) {
    _owner = profile;
    notifyListeners();
  }

  void updateRelative(RelativeProfile profile) {
    _relative = profile;
    notifyListeners();
  }

  void updateMockVitals({int? heartRate, String? location}) {
    _mockHeartRate = heartRate ?? _mockHeartRate;
    _mockCurrentLocation = location ?? _mockCurrentLocation;
    notifyListeners();
  }
}
