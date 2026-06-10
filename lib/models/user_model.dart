enum Gender { male, female, other }

enum MobilityLevel { good, moderate, weak }

Gender _genderFromString(String? value) {
  return Gender.values.firstWhere(
    (g) => g.name == value,
    orElse: () => Gender.other,
  );
}

MobilityLevel _mobilityFromString(String? value) {
  return MobilityLevel.values.firstWhere(
    (m) => m.name == value,
    orElse: () => MobilityLevel.moderate,
  );
}

class OwnerProfile {
  const OwnerProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.mobility,
    required this.address,
    required this.avatarUrl,
  });

  final String name;
  final int age;
  final Gender gender;
  final MobilityLevel mobility;
  final String address;
  final String avatarUrl;

  OwnerProfile copyWith({
    String? name,
    int? age,
    Gender? gender,
    MobilityLevel? mobility,
    String? address,
    String? avatarUrl,
  }) {
    return OwnerProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      mobility: mobility ?? this.mobility,
      address: address ?? this.address,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'age': age,
      'gender': gender.name,
      'mobility': mobility.name,
      'address': address,
      'avatarUrl': avatarUrl,
    };
  }

  factory OwnerProfile.fromJson(Map<String, dynamic> json) {
    return OwnerProfile(
      name: (json['name'] ?? '').toString(),
      age: (json['age'] as num?)?.toInt() ?? 0,
      gender: _genderFromString(json['gender']?.toString()),
      mobility: _mobilityFromString(json['mobility']?.toString()),
      address: (json['address'] ?? '').toString(),
      avatarUrl: (json['avatarUrl'] ?? '').toString(),
    );
  }
}

class RelativeProfile {
  const RelativeProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.relationship,
    required this.address,
    required this.avatarUrl,
  });

  final String name;
  final int age;
  final Gender gender;
  final String relationship;
  final String address;
  final String avatarUrl;

  RelativeProfile copyWith({
    String? name,
    int? age,
    Gender? gender,
    String? relationship,
    String? address,
    String? avatarUrl,
  }) {
    return RelativeProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      relationship: relationship ?? this.relationship,
      address: address ?? this.address,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'age': age,
      'gender': gender.name,
      'relationship': relationship,
      'address': address,
      'avatarUrl': avatarUrl,
    };
  }

  factory RelativeProfile.fromJson(Map<String, dynamic> json) {
    return RelativeProfile(
      name: (json['name'] ?? '').toString(),
      age: (json['age'] as num?)?.toInt() ?? 0,
      gender: _genderFromString(json['gender']?.toString()),
      relationship: (json['relationship'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      avatarUrl: (json['avatarUrl'] ?? '').toString(),
    );
  }
}
