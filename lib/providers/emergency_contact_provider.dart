import 'package:flutter/foundation.dart';

import '../models/contact_model.dart';

class EmergencyContactProvider extends ChangeNotifier {
  EmergencyContactData _data = const EmergencyContactData(
    priorityCallContacts: [
      ContactModel(name: 'Anh Hai', phone: '+84 912 345 678'),
      ContactModel(name: 'Co Lan', phone: '+84 933 888 123'),
    ],
    broadcastSmsContacts: [
      ContactModel(name: 'Chi Mai', phone: '+84 901 222 999'),
      ContactModel(name: 'Chu Binh', phone: '+84 907 101 202'),
    ],
  );

  EmergencyContactData get data => _data;

  void addPriorityCallContact(ContactModel contact) {
    final updated = [..._data.priorityCallContacts, contact];
    _data = _data.copyWith(priorityCallContacts: updated);
    notifyListeners();
  }

  void updatePriorityCallContact(int index, ContactModel contact) {
    final updated = [..._data.priorityCallContacts];
    if (index < 0 || index >= updated.length) {
      return;
    }
    updated[index] = contact;
    _data = _data.copyWith(priorityCallContacts: updated);
    notifyListeners();
  }

  void removePriorityCallContact(int index) {
    final updated = [..._data.priorityCallContacts];
    if (index < 0 || index >= updated.length) {
      return;
    }
    updated.removeAt(index);
    _data = _data.copyWith(priorityCallContacts: updated);
    notifyListeners();
  }

  void addBroadcastSmsContact(ContactModel contact) {
    final updated = [..._data.broadcastSmsContacts, contact];
    _data = _data.copyWith(broadcastSmsContacts: updated);
    notifyListeners();
  }

  void updateBroadcastSmsContact(int index, ContactModel contact) {
    final updated = [..._data.broadcastSmsContacts];
    if (index < 0 || index >= updated.length) {
      return;
    }
    updated[index] = contact;
    _data = _data.copyWith(broadcastSmsContacts: updated);
    notifyListeners();
  }

  void removeBroadcastSmsContact(int index) {
    final updated = [..._data.broadcastSmsContacts];
    if (index < 0 || index >= updated.length) {
      return;
    }
    updated.removeAt(index);
    _data = _data.copyWith(broadcastSmsContacts: updated);
    notifyListeners();
  }
}
