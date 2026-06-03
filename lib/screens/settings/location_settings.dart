import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../services/location_service.dart';

class LocationSettingsScreen extends StatefulWidget {
  const LocationSettingsScreen({super.key});

  @override
  State<LocationSettingsScreen> createState() => _LocationSettingsScreenState();
}

class _LocationSettingsScreenState extends State<LocationSettingsScreen> {
  final LocationService _locationService = LocationService();

  LocationPermission? _permission;
  bool _serviceEnabled = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLocation();
  }

  Future<void> _loadLocation() async {
    setState(() {
      _isLoading = true;
    });

    final serviceEnabled = await _locationService.isServiceEnabled();
    final permission = await _locationService.checkPermission();

    if (!mounted) {
      return;
    }

    setState(() {
      _serviceEnabled = serviceEnabled;
      _permission = permission;
    });

    if (!serviceEnabled) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _requestPermission() async {
    final permission = await _locationService.requestPermission();
    if (!mounted) {
      return;
    }

    setState(() {
      _permission = permission;
    });

    if (permission == LocationPermission.deniedForever) {
      return;
    }

    await _loadLocation();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Location Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7FA),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(_statusText(), style: const TextStyle(fontSize: 14)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _requestPermission,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Grant Permission'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _locationService.openLocationSettings,
                    icon: const Icon(Icons.gps_fixed),
                    label: const Text('Enable GPS'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _locationService.openAppSettings,
                    icon: const Icon(Icons.settings),
                    label: const Text('App Settings'),
                  ),
                ),
              ],
            ),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  String _statusText() {
    if (_serviceEnabled == false) {
      return 'GPS is currently disabled on device.';
    }
    if (_permission == LocationPermission.denied) {
      return 'Location permission denied. Tap button to request permission.';
    }
    if (_permission == LocationPermission.deniedForever) {
      return 'Permission denied forever. Open app settings to allow location.';
    }
    return 'Location access is ready.';
  }
}
