import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/realtime_provider.dart';
import '../../services/location_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const LatLng _hoaKhanh = LatLng(16.0765, 108.1484);

  final LocationService _locationService = LocationService();
  Position? _position;
  bool _loadingLocation = true;
  bool _ownerLocationLoadStarted = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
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
        _loadingLocation = false;
        _locationError =
            'Location service is disabled. Please enable GPS and try again.';
      });
      return;
    }

    if (!_hasLocationPermission(permission)) {
      setState(() {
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
        _position = position;
        _loadingLocation = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingLocation = false;
        _locationError = 'Unable to fetch current location right now.';
      });
    }
  }

  bool _hasLocationPermission(LocationPermission permission) {
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final realtimeProvider = context.watch<RealtimeProvider>();
    final isOwner = appProvider.role == UserRole.owner;
    final liveBpm = realtimeProvider.latestBpm ?? profileProvider.mockHeartRate;
    final hasLiveBpm = realtimeProvider.latestBpm != null;

    if (isOwner && !_ownerLocationLoadStarted) {
      _ownerLocationLoadStarted = true;
      Future.microtask(() => _loadLocation(requestIfDenied: true));
    }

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
          _sectionTitle('Live Data'),
          const SizedBox(height: 10),
          _connectionCard(realtimeProvider),
          const SizedBox(height: 12),
          _heartRateMonitor(
            liveBpm,
            isRealtime: hasLiveBpm,
            updatedAt: realtimeProvider.latestBpmAt,
          ),
          const SizedBox(height: 12),
          _locationMapCard(
            fallbackLocationText: profileProvider.mockCurrentLocation,
            isOwner: isOwner,
            wearerLocation: realtimeProvider.wearerLocation,
            wearerUpdatedAt: realtimeProvider.wearerLocationAt,
          ),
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

  Widget _heartRateMonitor(
    int bpm, {
    required bool isRealtime,
    DateTime? updatedAt,
  }) {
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
          const SizedBox(height: 4),
          Text(
            isRealtime
                ? 'IoT realtime${updatedAt == null ? '' : ' • ${_formatTime(updatedAt)}'}'
                : 'Mock fallback',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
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

  Widget _connectionCard(RealtimeProvider realtimeProvider) {
    final connected = realtimeProvider.isConnected;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: connected ? const Color(0xFFE8FFF3) : const Color(0xFFFFF1F0),
      ),
      child: Row(
        children: [
          Icon(
            connected ? Icons.wifi : Icons.wifi_off,
            color: connected
                ? const Color(0xFF0A7A4B)
                : const Color(0xFFB42318),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              connected
                  ? 'Realtime connection: Online'
                  : 'Realtime connection: Offline (auto reconnecting)',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: connected
                    ? const Color(0xFF0A7A4B)
                    : const Color(0xFFB42318),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationMapCard({
    required String fallbackLocationText,
    required bool isOwner,
    required Map<String, dynamic>? wearerLocation,
    required DateTime? wearerUpdatedAt,
  }) {
    final wearerLat = _toDouble(wearerLocation?['lat']);
    final wearerLng = _toDouble(wearerLocation?['lng']);
    final ownerLatLng = _position == null
        ? null
        : LatLng(_position!.latitude, _position!.longitude);
    final wearerLatLng = wearerLat != null && wearerLng != null
        ? LatLng(wearerLat, wearerLng)
        : null;
    final hasWearerLocation = wearerLatLng != null;
    final currentLatLng = isOwner
        ? (ownerLatLng ?? _hoaKhanh)
        : (wearerLatLng ?? _hoaKhanh);
    final locationText = isOwner
        ? (_position == null
              ? fallbackLocationText
              : '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}')
        : (wearerLatLng != null
              ? '${wearerLatLng.latitude.toStringAsFixed(6)}, ${wearerLatLng.longitude.toStringAsFixed(6)}'
              : 'Wearer GPS unavailable');
    final locationError = isOwner
        ? _locationError
        : (hasWearerLocation
              ? null
              : 'Waiting for wearer phone GPS from server.');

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
              Text(
                isOwner ? 'Current Location' : 'Wearer Location',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (!isOwner)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Text(
                'Wearer phone GPS${wearerUpdatedAt == null ? '' : ' • ${_formatTime(wearerUpdatedAt)}'}',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          if (locationError != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                locationError,
                style: const TextStyle(color: Color(0xFFB42318)),
              ),
            ),
          ],
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 220,
              child: isOwner && _loadingLocation
                  ? const Center(child: CircularProgressIndicator())
                  : FlutterMap(
                      options: MapOptions(
                        initialCenter: currentLatLng,
                        initialZoom: _position == null ? 14.5 : 16,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.fall_detection',
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: currentLatLng,
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.location_on,
                                size: 34,
                                color: Color(0xFFD32F2F),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Text(locationText, style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }

  double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value');
  }

  String _formatTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    final second = local.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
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
