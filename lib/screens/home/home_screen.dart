import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/profile_provider.dart';
import '../../services/location_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const LatLng _hoaKhanh = LatLng(16.0765, 108.1484);

  final LocationService _locationService = LocationService();

  GoogleMapController? _mapController;
  LocationPermission? _permission;
  Position? _position;
  bool _loadingLocation = true;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _loadLocation(requestIfDenied: true);
  }

  Future<void> _loadLocation({bool requestIfDenied = false}) async {
    setState(() {
      _loadingLocation = true;
      _locationError = null;
    });

    final serviceEnabled = await _locationService.isServiceEnabled();
    var permission = await _locationService.checkPermission();

    if (permission == LocationPermission.denied && requestIfDenied) {
      permission = await _locationService.requestPermission();
    }

    if (!mounted) {
      return;
    }

    if (!serviceEnabled) {
      setState(() {
        _permission = permission;
        _loadingLocation = false;
        _locationError =
            'Location service is disabled. Please enable GPS and try again.';
      });
      return;
    }

    if (!_hasLocationPermission(permission)) {
      setState(() {
        _permission = permission;
        _loadingLocation = false;
        _locationError = permission == LocationPermission.deniedForever
            ? 'Permission denied forever. Open app settings to allow location.'
            : 'Location permission is required to show your live position.';
      });
      return;
    }

    try {
      final position = await _locationService.getCurrentPosition();
      if (!mounted) {
        return;
      }
      setState(() {
        _permission = permission;
        _position = position;
        _loadingLocation = false;
      });
      _animateToCurrentLocation();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _permission = permission;
        _loadingLocation = false;
        _locationError = 'Unable to fetch current location right now.';
      });
    }
  }

  bool _hasLocationPermission(LocationPermission permission) {
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  void _animateToCurrentLocation() {
    final position = _position;
    final mapController = _mapController;
    if (position == null || mapController == null) {
      return;
    }
    mapController.animateCamera(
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
    final appProvider = context.watch<AppProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final isOwner = appProvider.role == UserRole.owner;

    final title = isOwner ? 'Owner Dashboard' : 'Relative Dashboard';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Profile'),
          const SizedBox(height: 10),
          isOwner
              ? _ownerCard(profileProvider.owner)
              : _relativeCard(profileProvider.relative),
          const SizedBox(height: 20),
          _sectionTitle('Live Mock Data'),
          const SizedBox(height: 10),
          _heartRateMonitor(profileProvider.mockHeartRate),
          const SizedBox(height: 12),
          _locationMapCard(profileProvider.mockCurrentLocation),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  Widget _ownerCard(OwnerProfile owner) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _avatar(owner.avatarUrl, owner.name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    owner.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Age: ${owner.age}  |  Gender: ${_genderLabel(owner.gender)}',
                  ),
                  Text('Mobility: ${_mobilityLabel(owner.mobility)}'),
                  Text(
                    owner.address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _relativeCard(RelativeProfile relative) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _avatar(relative.avatarUrl, relative.name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    relative.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Age: ${relative.age}  |  Gender: ${_genderLabel(relative.gender)}',
                  ),
                  Text('Relationship: ${relative.relationship}'),
                  Text(
                    relative.address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heartRateMonitor(int bpm) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFFFFECEC), Color(0xFFFFF8F8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          const Text(
            'Heart Rate',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _HeartRateMonitorCard(bpm: bpm),
          const SizedBox(height: 12),
          Text(
            '$bpm bpm',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Color(0xFFD32F2F),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'beats per minute',
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _locationMapCard(String fallbackLocationText) {
    final hasPermission =
        _permission != null && _hasLocationPermission(_permission!);
    final currentLatLng = _position == null
        ? _hoaKhanh
        : LatLng(_position!.latitude, _position!.longitude);
    final locationText = _position == null
        ? fallbackLocationText
        : '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0xFFEFF6FF),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Current Location',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              TextButton.icon(
                onPressed: () => _loadLocation(requestIfDenied: false),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Refresh'),
              ),
            ],
          ),
          if (_locationError != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _locationError!,
                style: const TextStyle(color: Color(0xFFB42318)),
              ),
            ),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _loadLocation(requestIfDenied: true),
                icon: const Icon(Icons.my_location),
                label: const Text('Grant Permission'),
              ),
              OutlinedButton.icon(
                onPressed: _locationService.openLocationSettings,
                icon: const Icon(Icons.gps_fixed),
                label: const Text('Enable GPS'),
              ),
              OutlinedButton.icon(
                onPressed: _locationService.openAppSettings,
                icon: const Icon(Icons.settings),
                label: const Text('App Settings'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 220,
              child: _loadingLocation
                  ? const Center(child: CircularProgressIndicator())
                  : GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: currentLatLng,
                        zoom: _position == null ? 14.5 : 16,
                      ),
                      myLocationEnabled: hasPermission,
                      myLocationButtonEnabled: hasPermission,
                      zoomControlsEnabled: false,
                      onMapCreated: (controller) {
                        _mapController = controller;
                      },
                      markers: {
                        Marker(
                          markerId: const MarkerId('home_location_marker'),
                          position: currentLatLng,
                          infoWindow: InfoWindow(
                            title: _position == null
                                ? 'Hoa Khanh, Da Nang (fallback)'
                                : 'Current position',
                          ),
                        ),
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Text(locationText, style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _avatar(String avatarUrl, String name) {
    if (avatarUrl.isNotEmpty) {
      return CircleAvatar(radius: 28, backgroundImage: NetworkImage(avatarUrl));
    }
    return CircleAvatar(
      radius: 28,
      child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
    );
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

class _HeartRateMonitorCard extends StatefulWidget {
  const _HeartRateMonitorCard({required this.bpm});

  final int bpm;

  @override
  State<_HeartRateMonitorCard> createState() => _HeartRateMonitorCardState();
}

class _HeartRateMonitorCardState extends State<_HeartRateMonitorCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _heartScale;
  late final Animation<double> _ringScale;
  late final Animation<double> _ringOpacity;

  @override
  void initState() {
    super.initState();
    final msPerBeat = (60000 / widget.bpm).clamp(400, 1200).toInt();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: msPerBeat),
    )..repeat(reverse: true);

    _heartScale = Tween<double>(
      begin: 0.95,
      end: 1.12,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _ringScale = Tween<double>(
      begin: 0.75,
      end: 1.15,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _ringOpacity = Tween<double>(
      begin: 0.35,
      end: 0.08,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: _ringScale.value,
                child: Opacity(
                  opacity: _ringOpacity.value,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFE53935),
                        width: 7,
                      ),
                    ),
                  ),
                ),
              ),
              Transform.scale(
                scale: _heartScale.value,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0xFFFFCDD2), Color(0xFFE53935)],
                    ),
                  ),
                  child: const Icon(
                    Icons.favorite,
                    size: 60,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
