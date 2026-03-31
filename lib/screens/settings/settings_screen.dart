import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_provider.dart';
import 'contact_settings.dart';
import 'location_settings.dart';
import 'profile_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('General'),
          const SizedBox(height: 10),
          _settingsCard(
            children: [
              _settingTile(
                icon: Icons.swap_horiz,
                title: 'Current Role',
                subtitle: appProvider.role == UserRole.owner
                    ? 'Owner mode'
                    : 'Relative mode',
                trailing: SegmentedButton<UserRole>(
                  segments: const [
                    ButtonSegment<UserRole>(
                      value: UserRole.owner,
                      label: Text('Owner'),
                    ),
                    ButtonSegment<UserRole>(
                      value: UserRole.relative,
                      label: Text('Relative'),
                    ),
                  ],
                  selected: {appProvider.role},
                  onSelectionChanged: (selection) {
                    appProvider.setRole(selection.first);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _sectionTitle('Profile'),
          const SizedBox(height: 10),
          _settingsCard(
            children: [
              _settingTile(
                icon: Icons.person,
                title: 'Edit Owner Profile',
                subtitle: 'Name, age, gender, mobility, address, avatar',
                onTap: () => _openProfileEditor(context, true),
              ),
              const Divider(height: 1),
              _settingTile(
                icon: Icons.family_restroom,
                title: 'Edit Relative Profile',
                subtitle: 'Name, age, relationship, address, avatar',
                onTap: () => _openProfileEditor(context, false),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _sectionTitle('Safety'),
          const SizedBox(height: 10),
          _settingsCard(
            children: [
              _settingTile(
                icon: Icons.contact_phone,
                title: 'Emergency Contacts',
                subtitle: 'Manage emergency phone numbers',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ContactSettingsScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              _settingTile(
                icon: Icons.location_on,
                title: 'Location Settings',
                subtitle: 'Permission and location sharing',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LocationSettingsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
  }

  Widget _settingsCard({required List<Widget> children}) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(children: children),
    );
  }

  Widget _settingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: Colors.blue.withValues(alpha: 0.12),
        child: Icon(icon, color: Colors.blue.shade700),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: trailing ?? const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void _openProfileEditor(BuildContext context, bool isOwner) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileSettingsScreen(isOwner: isOwner),
      ),
    );
  }
}
