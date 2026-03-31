enum Gender { male, female, other }

enum MobilityLevel { good, moderate, weak }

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
}
