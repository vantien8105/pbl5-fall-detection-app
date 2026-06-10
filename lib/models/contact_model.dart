class ContactModel {
  const ContactModel({
    this.id,
    required this.name,
    required this.phone,
    this.priority,
  });

  final int? id;
  final String name;
  final String phone;
  final int? priority;

  ContactModel copyWith({int? id, String? name, String? phone, int? priority}) {
    return ContactModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      priority: priority ?? this.priority,
    );
  }

  factory ContactModel.fromDb(Map<String, Object?> row) {
    return ContactModel(
      id: row['id'] as int?,
      name: (row['name'] ?? '').toString(),
      phone: (row['phone'] ?? '').toString(),
      priority: row['priority'] as int?,
    );
  }

  Map<String, String> toJson() {
    return {'name': name, 'phone': phone};
  }
}

class EmergencyContactData {
  const EmergencyContactData({required this.emergencyContacts});

  final List<ContactModel> emergencyContacts;

  EmergencyContactData copyWith({List<ContactModel>? emergencyContacts}) {
    return EmergencyContactData(
      emergencyContacts: emergencyContacts ?? this.emergencyContacts,
    );
  }

  List<Map<String, String>> priorityCallContactsJson() {
    return emergencyContacts.map((contact) => contact.toJson()).toList();
  }

  List<Map<String, String>> broadcastSmsContactsJson() {
    return emergencyContacts.map((contact) => contact.toJson()).toList();
  }
}
