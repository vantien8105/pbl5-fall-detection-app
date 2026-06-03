import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/contact_model.dart';
import '../services/emergency_contact_db.dart';

class EmergencyContactProvider extends ChangeNotifier {
  EmergencyContactProvider() {
    unawaited(_initialize());
  }

  EmergencyContactData _data = const EmergencyContactData(
    emergencyContacts: [],
  );
  bool _loading = false;

  EmergencyContactData get data => _data;
  bool get isLoading => _loading;

  Future<void> _initialize() async {
    _loading = true;
    notifyListeners();

    try {
      final loaded = await EmergencyContactDb.instance.getAllOrdered();

      _data = _data.copyWith(emergencyContacts: loaded);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> addEmergencyContact(ContactModel contact) async {
    final priority = _data.emergencyContacts.length + 1;
    await EmergencyContactDb.instance.insertContact(
      name: contact.name,
      phone: contact.phone,
      priority: priority,
    );
    final loaded = await EmergencyContactDb.instance.getAllOrdered();
    _data = _data.copyWith(emergencyContacts: loaded);
    notifyListeners();
  }

  Future<void> updateEmergencyContact(int index, ContactModel contact) async {
    final updated = [..._data.emergencyContacts];
    if (index < 0 || index >= updated.length) {
      return;
    }

    final current = updated[index];
    final next = contact.copyWith(id: current.id, priority: current.priority);
    await EmergencyContactDb.instance.updateContact(next);
    updated[index] = next;
    _data = _data.copyWith(emergencyContacts: updated);
    notifyListeners();
  }

  Future<void> removeEmergencyContact(int index) async {
    final updated = [..._data.emergencyContacts];
    if (index < 0 || index >= updated.length) {
      return;
    }

    final removed = updated[index];
    if (removed.id == null) {
      return;
    }

    await EmergencyContactDb.instance.deleteById(removed.id!);
    updated.removeAt(index);
    await EmergencyContactDb.instance.replacePriorities(updated);
    final loaded = await EmergencyContactDb.instance.getAllOrdered();
    _data = _data.copyWith(emergencyContacts: loaded);
    notifyListeners();
  }

  Future<void> increasePriority(int index) async {
    final updated = [..._data.emergencyContacts];
    if (index <= 0 || index >= updated.length) {
      return;
    }

    final current = updated[index];
    updated[index] = updated[index - 1];
    updated[index - 1] = current;

    await EmergencyContactDb.instance.replacePriorities(updated);
    final loaded = await EmergencyContactDb.instance.getAllOrdered();
    _data = _data.copyWith(emergencyContacts: loaded);
    notifyListeners();
  }

  Future<void> decreasePriority(int index) async {
    final updated = [..._data.emergencyContacts];
    if (index < 0 || index >= updated.length - 1) {
      return;
    }

    final current = updated[index];
    updated[index] = updated[index + 1];
    updated[index + 1] = current;

    await EmergencyContactDb.instance.replacePriorities(updated);
    final loaded = await EmergencyContactDb.instance.getAllOrdered();
    _data = _data.copyWith(emergencyContacts: loaded);
    notifyListeners();
  }
}
