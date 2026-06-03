import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/contact_model.dart';
import '../../providers/emergency_contact_provider.dart';

class ContactSettingsScreen extends StatelessWidget {
  const ContactSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmergencyContactProvider>();
    final data = provider.data;

    return Scaffold(
      appBar: AppBar(title: const Text('Emergency Contacts')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Emergency Numbers'),
          const SizedBox(height: 8),
          _hintCard(
            icon: Icons.info_outline,
            text:
                'The same list is used for both calling and SMS. Top of the list has higher priority.',
          ),
          const SizedBox(height: 10),
          _contactListCard(
            contacts: data.emergencyContacts,
            emptyMessage: 'No emergency number yet.',
            onEdit: (index, contact) => _openEditor(
              context,
              initial: contact,
              onSubmit: (value) =>
                  provider.updateEmergencyContact(index, value),
            ),
            onDelete: provider.removeEmergencyContact,
            onIncreasePriority: provider.increasePriority,
            onDecreasePriority: provider.decreasePriority,
          ),
          const SizedBox(height: 10),
          _actionButton(
            label: 'Add Emergency Number',
            icon: Icons.add_ic_call,
            onTap: () => _openEditor(
              context,
              onSubmit: (value) {
                provider.addEmergencyContact(value);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    );
  }

  Widget _hintCard({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: const Color(0xFFF5F8FF),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.blue.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(color: Colors.black87)),
          ),
        ],
      ),
    );
  }

  Widget _contactListCard({
    required List<ContactModel> contacts,
    required String emptyMessage,
    required void Function(int index, ContactModel contact) onEdit,
    required void Function(int index) onDelete,
    required void Function(int index) onIncreasePriority,
    required void Function(int index) onDecreasePriority,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: contacts.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: Text(
                emptyMessage,
                style: const TextStyle(color: Colors.black54),
              ),
            )
          : Column(
              children: List.generate(contacts.length, (index) {
                final contact = contacts[index];
                return Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      minVerticalPadding: 0,
                      horizontalTitleGap: 10,
                      leading: CircleAvatar(
                        backgroundColor: Colors.red.withValues(alpha: 0.14),
                        child: Text('${index + 1}'),
                      ),
                      title: Text(contact.name),
                      subtitle: Text(contact.phone),
                      trailing: SizedBox(
                        width: 66,
                        height: 56,
                        child: GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 0,
                          crossAxisSpacing: 0,
                          children: [
                            _compactActionButton(
                              tooltip: 'Edit',
                              icon: Icons.edit_outlined,
                              onPressed: () => onEdit(index, contact),
                            ),
                            _compactActionButton(
                              tooltip: 'Increase priority',
                              icon: Icons.arrow_upward,
                              onPressed: index == 0
                                  ? null
                                  : () => onIncreasePriority(index),
                            ),
                            _compactActionButton(
                              tooltip: 'Delete',
                              icon: Icons.delete_outline,
                              onPressed: () => onDelete(index),
                            ),
                            _compactActionButton(
                              tooltip: 'Decrease priority',
                              icon: Icons.arrow_downward,
                              onPressed: index == contacts.length - 1
                                  ? null
                                  : () => onDecreasePriority(index),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (index != contacts.length - 1) const Divider(height: 1),
                  ],
                );
              }),
            ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
    );
  }

  Widget _compactActionButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 26,
      height: 26,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        iconSize: 16,
        icon: Icon(icon),
      ),
    );
  }

  Future<void> _openEditor(
    BuildContext context, {
    ContactModel? initial,
    required void Function(ContactModel value) onSubmit,
  }) async {
    final result = await showDialog<ContactModel>(
      context: context,
      builder: (context) => _ContactEditorDialog(initial: initial),
    );

    if (result != null) {
      onSubmit(result);
    }
  }
}

class _ContactEditorDialog extends StatefulWidget {
  const _ContactEditorDialog({this.initial});

  final ContactModel? initial;

  @override
  State<_ContactEditorDialog> createState() => _ContactEditorDialogState();
}

class _ContactEditorDialogState extends State<_ContactEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  String? _phoneError;

  static final RegExp _e164LikePhone = RegExp(r'^\+[1-9]\d{7,14}$');

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initial?.name ?? '');
    _phoneController = TextEditingController(text: widget.initial?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add Contact' : 'Edit Contact'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Phone Number',
              errorText: _phoneError,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameController.text.trim();
            final phone = _normalizePhone(_phoneController.text);
            if (name.isEmpty || phone.isEmpty) {
              return;
            }
            if (!_e164LikePhone.hasMatch(phone)) {
              setState(() {
                _phoneError = 'Use international format: +[country][number]';
              });
              return;
            }
            if (_phoneError != null) {
              setState(() {
                _phoneError = null;
              });
            }
            Navigator.of(context).pop(ContactModel(name: name, phone: phone));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  String _normalizePhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final compact = trimmed.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
    if (compact.startsWith('+')) {
      return compact;
    }

    var digitsOnly = compact.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return '';
    }

    if (digitsOnly.startsWith('0')) {
      digitsOnly = digitsOnly.substring(1);
    }

    if (digitsOnly.startsWith('84')) {
      return '+$digitsOnly';
    }

    return '+84$digitsOnly';
  }
}
