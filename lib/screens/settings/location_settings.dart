import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../services/location_service.dart';

class LocationSettingsScreen extends StatefulWidget {
  const LocationSettingsScreen({super.key});

  @override
  State<LocationSettingsScreen> createState() => _LocationSettingsScreenState();
}

class _LocationSettingsScreenState extends State<LocationSettingsScreen> {
  final LocationService _locationService = LocationService();

  GoogleMapController? _mapController;
  LocationPermission? _permission;
  bool _serviceEnabled = false;
  bool _isLoading = true;
  String? _error;
  Position? _position;

  @override
  void initState() {
    super.initState();
    _loadLocation();
  }

  Future<void> _loadLocation() async {
    setState(() {
      _isLoading = true;
      _error = null;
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
        _error = 'Location service is disabled. Please enable GPS on device.';
      });
      return;
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      setState(() {
        _isLoading = false;
        _error = 'Location permission is not granted.';
      });
      return;
    }

    try {
      final position = await _locationService.getCurrentPosition();
      if (!mounted) {
        return;
      }

      setState(() {
        _position = position;
        _isLoading = false;
      });
      _animateToCurrentLocation();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _error = 'Unable to fetch current location.';
      });
    }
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
      setState(() {
        _error =
            'Permission denied forever. Please allow location in app settings.';
      });
      return;
    }

    await _loadLocation();
  }

  void _animateToCurrentLocation() {
    final position = _position;
    final controller = _mapController;
    if (position == null || controller == null) {
      return;
    }
    controller.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(position.latitude, position.longitude),
        16,
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final position = _position;
    final canShowMap =
        position != null &&
        _permission != LocationPermission.denied &&
        _permission != LocationPermission.deniedForever &&
        _serviceEnabled;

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
                    label: const Text('Grant Location Permission'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loadLocation,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh Location'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : canShowMap
                    ? GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: LatLng(position.latitude, position.longitude),
                          zoom: 16,
                        ),
                        myLocationEnabled: true,
                        myLocationButtonEnabled: true,
                        zoomControlsEnabled: false,
                        onMapCreated: (controller) {
                          _mapController = controller;
                        },
                        markers: {
                          Marker(
                            markerId: const MarkerId('current_position'),
                            position: LatLng(
                              position.latitude,
                              position.longitude,
                            ),
                            infoWindow: const InfoWindow(
                              title: 'Current Position',
                            ),
                          ),
                        },
                      )
                    : Container(
                        color: const Color(0xFFF3F4F6),
                        child: Center(
                          child: Text(
                            _error ?? 'Location is not available yet.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
              ),
            ),
            if (position != null) ...[
              const SizedBox(height: 12),
              Text(
                'Lat: ${position.latitude.toStringAsFixed(6)} | Lng: ${position.longitude.toStringAsFixed(6)}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],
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
    return 'Location access is ready. You can see current position on the map.';
  }
}
