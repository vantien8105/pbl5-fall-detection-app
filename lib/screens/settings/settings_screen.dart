import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_provider.dart';
import '../../providers/network_config_provider.dart';
import '../../providers/realtime_provider.dart';
import 'contact_settings.dart';
import 'location_settings.dart';
import 'profile_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final networkProvider = context.watch<NetworkConfigProvider>();
    final realtimeProvider = context.watch<RealtimeProvider>();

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
              if (appProvider.role == UserRole.owner)
                _settingTile(
                  icon: Icons.person,
                  title: 'Edit Owner Profile',
                  subtitle: 'Name, age, gender, mobility, address, avatar',
                  onTap: () => _openProfileEditor(context, true),
                )
              else
                _settingTile(
                  icon: Icons.family_restroom,
                  title: 'Edit Relative Profile',
                  subtitle: 'Name, age, relationship, address, avatar',
                  onTap: () => _openProfileEditor(context, false),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _sectionTitle('Network'),
          const SizedBox(height: 10),
          _settingsCard(
            children: [
              _settingTile(
                icon: Icons.router,
                title: 'Laptop LAN Server URL',
                subtitle: networkProvider.serverUrl,
                onTap: () => _openLanIpDialog(context, networkProvider),
              ),
              const Divider(height: 1),
              _settingTile(
                icon: Icons.network_check,
                title: 'Test Realtime Connection',
                subtitle: realtimeProvider.isConnected
                    ? 'Connected'
                    : 'Disconnected',
                onTap: () async {
                  final result = await realtimeProvider.testServerConnection();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(result)));
                },
              ),
              const Divider(height: 1),
              _settingTile(
                icon: Icons.restore,
                title: 'Reset to Default URL',
                subtitle: 'Use .env value again',
                onTap: () async {
                  await networkProvider.resetToDefault();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Server URL reset to default'),
                    ),
                  );
                },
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

  Future<void> _openLanIpDialog(
    BuildContext context,
    NetworkConfigProvider networkProvider,
  ) async {
    final controller = TextEditingController();
    final current = networkProvider.serverUrl;
    final match = RegExp(r'^https?://([^:/]+)').firstMatch(current);
    if (match != null) {
      controller.text = match.group(1) ?? '';
    }

    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Set Laptop LAN IP'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: 'Example: 10.195.218.150',
                labelText: 'Laptop IPv4',
              ),
              validator: (value) {
                final ip = (value ?? '').trim();
                final ipv4 = RegExp(
                  r'^(25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])\.(25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])\.(25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])\.(25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])$',
                );
                if (!ipv4.hasMatch(ip)) {
                  return 'Enter a valid IPv4 address';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) {
                  return;
                }

                await networkProvider.setLaptopLanIp(controller.text.trim());
                if (!dialogContext.mounted) {
                  return;
                }
                Navigator.of(dialogContext).pop();
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Saved server URL: ${networkProvider.serverUrl}',
                    ),
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}
