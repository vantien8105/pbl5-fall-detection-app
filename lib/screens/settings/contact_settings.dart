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
          _sectionTitle('Priority Call Numbers'),
          const SizedBox(height: 8),
          _hintCard(
            icon: Icons.info_outline,
            text:
                'System will prioritize calling numbers from top to bottom in this list.',
          ),
          const SizedBox(height: 10),
          _contactListCard(
            contacts: data.priorityCallContacts,
            emptyMessage: 'No priority call number yet.',
            onEdit: (index, contact) => _openEditor(
              context,
              initial: contact,
              onSubmit: (value) =>
                  provider.updatePriorityCallContact(index, value),
            ),
            onDelete: provider.removePriorityCallContact,
          ),
          const SizedBox(height: 10),
          _actionButton(
            label: 'Add Priority Call Number',
            icon: Icons.add_call,
            onTap: () =>
                _openEditor(context, onSubmit: provider.addPriorityCallContact),
          ),
          const SizedBox(height: 22),
          _sectionTitle('Broadcast SMS Numbers'),
          const SizedBox(height: 8),
          _hintCard(
            icon: Icons.sms,
            text:
                'Emergency help message will be sent to all numbers in this list at the same time.',
          ),
          const SizedBox(height: 10),
          _contactListCard(
            contacts: data.broadcastSmsContacts,
            emptyMessage: 'No broadcast SMS number yet.',
            onEdit: (index, contact) => _openEditor(
              context,
              initial: contact,
              onSubmit: (value) =>
                  provider.updateBroadcastSmsContact(index, value),
            ),
            onDelete: provider.removeBroadcastSmsContact,
          ),
          const SizedBox(height: 10),
          _actionButton(
            label: 'Add Broadcast SMS Number',
            icon: Icons.add_comment,
            onTap: () =>
                _openEditor(context, onSubmit: provider.addBroadcastSmsContact),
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
  }) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: contacts.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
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
                      leading: CircleAvatar(
                        backgroundColor: Colors.red.withValues(alpha: 0.14),
                        child: Text('${index + 1}'),
                      ),
                      title: Text(contact.name),
                      subtitle: Text(contact.phone),
                      trailing: Wrap(
                        spacing: 2,
                        children: [
                          IconButton(
                            tooltip: 'Edit',
                            onPressed: () => onEdit(index, contact),
                            icon: const Icon(Icons.edit_outlined, size: 20),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: () => onDelete(index),
                            icon: const Icon(Icons.delete_outline, size: 20),
                          ),
                        ],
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

  Future<void> _openEditor(
    BuildContext context, {
    ContactModel? initial,
    required void Function(ContactModel value) onSubmit,
  }) async {
    final nameController = TextEditingController(text: initial?.name ?? '');
    final phoneController = TextEditingController(text: initial?.phone ?? '');

    final result = await showDialog<ContactModel>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(initial == null ? 'Add Contact' : 'Edit Contact'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number'),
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
                final name = nameController.text.trim();
                final phone = phoneController.text.trim();
                if (name.isEmpty || phone.isEmpty) {
                  return;
                }
                Navigator.of(
                  context,
                ).pop(ContactModel(name: name, phone: phone));
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    phoneController.dispose();

    if (result != null) {
      onSubmit(result);
    }
  }
}
