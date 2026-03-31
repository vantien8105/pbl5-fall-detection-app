import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../providers/profile_provider.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key, required this.isOwner});

  final bool isOwner;

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _addressController;
  late final TextEditingController _avatarController;
  late final TextEditingController _relationshipController;

  Gender _gender = Gender.other;
  MobilityLevel _mobility = MobilityLevel.moderate;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProfileProvider>();

    if (widget.isOwner) {
      final owner = provider.owner;
      _nameController = TextEditingController(text: owner.name);
      _ageController = TextEditingController(text: owner.age.toString());
      _addressController = TextEditingController(text: owner.address);
      _avatarController = TextEditingController(text: owner.avatarUrl);
      _relationshipController = TextEditingController();
      _gender = owner.gender;
      _mobility = owner.mobility;
    } else {
      final relative = provider.relative;
      _nameController = TextEditingController(text: relative.name);
      _ageController = TextEditingController(text: relative.age.toString());
      _addressController = TextEditingController(text: relative.address);
      _avatarController = TextEditingController(text: relative.avatarUrl);
      _relationshipController = TextEditingController(
        text: relative.relationship,
      );
      _gender = relative.gender;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _addressController.dispose();
    _avatarController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isOwner
        ? 'Edit Owner Profile'
        : 'Edit Relative Profile';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _field(
                controller: _nameController,
                label: 'Name',
                icon: Icons.person,
              ),
              const SizedBox(height: 12),
              _field(
                controller: _ageController,
                label: 'Age',
                icon: Icons.cake,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Gender>(
                value: _gender,
                decoration: const InputDecoration(
                  labelText: 'Gender',
                  prefixIcon: Icon(Icons.wc),
                  border: OutlineInputBorder(),
                ),
                items: Gender.values
                    .map(
                      (g) => DropdownMenuItem<Gender>(
                        value: g,
                        child: Text(_genderLabel(g)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _gender = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              if (widget.isOwner)
                DropdownButtonFormField<MobilityLevel>(
                  value: _mobility,
                  decoration: const InputDecoration(
                    labelText: 'Mobility',
                    prefixIcon: Icon(Icons.directions_walk),
                    border: OutlineInputBorder(),
                  ),
                  items: MobilityLevel.values
                      .map(
                        (m) => DropdownMenuItem<MobilityLevel>(
                          value: m,
                          child: Text(_mobilityLabel(m)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _mobility = value);
                    }
                  },
                ),
              if (!widget.isOwner)
                _field(
                  controller: _relationshipController,
                  label: 'Relationship',
                  icon: Icons.family_restroom,
                ),
              const SizedBox(height: 12),
              _field(
                controller: _addressController,
                label: 'Address',
                icon: Icons.location_on,
              ),
              const SizedBox(height: 12),
              _field(
                controller: _avatarController,
                label: 'Avatar URL',
                icon: Icons.image,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter $label';
        }
        return null;
      },
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final profileProvider = context.read<ProfileProvider>();
    final parsedAge = int.tryParse(_ageController.text.trim()) ?? 0;

    if (widget.isOwner) {
      profileProvider.updateOwner(
        profileProvider.owner.copyWith(
          name: _nameController.text.trim(),
          age: parsedAge,
          gender: _gender,
          mobility: _mobility,
          address: _addressController.text.trim(),
          avatarUrl: _avatarController.text.trim(),
        ),
      );
    } else {
      profileProvider.updateRelative(
        profileProvider.relative.copyWith(
          name: _nameController.text.trim(),
          age: parsedAge,
          gender: _gender,
          relationship: _relationshipController.text.trim(),
          address: _addressController.text.trim(),
          avatarUrl: _avatarController.text.trim(),
        ),
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully')),
    );
    Navigator.of(context).pop();
  }

  String _genderLabel(Gender gender) {
    switch (gender) {
      case Gender.male:
        return 'Male';
      case Gender.female:
        return 'Female';
      case Gender.other:
        return 'Other';
    }
  }

  String _mobilityLabel(MobilityLevel mobility) {
    switch (mobility) {
      case MobilityLevel.good:
        return 'Good';
      case MobilityLevel.moderate:
        return 'Moderate';
      case MobilityLevel.weak:
        return 'Weak';
    }
  }
}
