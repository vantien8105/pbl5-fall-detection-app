class ContactModel {
  const ContactModel({required this.name, required this.phone});

  final String name;
  final String phone;

  ContactModel copyWith({String? name, String? phone}) {
    return ContactModel(name: name ?? this.name, phone: phone ?? this.phone);
  }
}

class EmergencyContactData {
  const EmergencyContactData({
    required this.priorityCallContacts,
    required this.broadcastSmsContacts,
  });

  final List<ContactModel> priorityCallContacts;
  final List<ContactModel> broadcastSmsContacts;

  EmergencyContactData copyWith({
    List<ContactModel>? priorityCallContacts,
    List<ContactModel>? broadcastSmsContacts,
  }) {
    return EmergencyContactData(
      priorityCallContacts: priorityCallContacts ?? this.priorityCallContacts,
      broadcastSmsContacts: broadcastSmsContacts ?? this.broadcastSmsContacts,
    );
  }
}
