import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lab_assignment_2/models/fair.dart';
import 'package:lab_assignment_2/service/location_service.dart';
import 'package:lab_assignment_2/service/checkin_service.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.title});
  final String title;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  double? _currentLat;
  double? _currentLng;
  String _addressText = 'Fetching location...';
  bool _isLoadingLocation = false;

  Fair? _nearestFair;
  double? _distanceToFair;
  bool _isAtFair = false;
  int _totalPoints = 0;

  static const double _allowedRadius = 100;

  final LocationService _locationService = LocationService();
  final MapController _mapController = MapController();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _getLocation();
    _refreshTotalPoints();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Fair _findNearestFair(double lat, double lng) {
    Fair nearest = availableFairs.first;
    double minDistance = double.infinity;
    for (final fair in availableFairs) {
      final double d =
          Geolocator.distanceBetween(lat, lng, fair.latitude, fair.longitude);
      if (d < minDistance) {
        minDistance = d;
        nearest = fair;
      }
    }
    _distanceToFair = minDistance;
    return nearest;
  }

  Future<void> _refreshTotalPoints() async {
    final points = await CheckInService.getTotalPoints();
    if (mounted) setState(() => _totalPoints = points);
  }

  Future<void> _getLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _addressText = 'Getting location...';
    });
    try {
      final position = await _locationService.getCurrentLocation();
      final address =
          await _locationService.getAddressFromCoordinates(position);
      final nearest = _findNearestFair(position.latitude, position.longitude);
      final atFair = (_distanceToFair ?? double.infinity) <= _allowedRadius;
      if (!mounted) return;
      setState(() {
        _currentLat = position.latitude;
        _currentLng = position.longitude;
        _addressText = address;
        _nearestFair = nearest;
        _isAtFair = atFair;
        _isLoadingLocation = false;
      });
      _mapController.move(LatLng(position.latitude, position.longitude), 15);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _addressText = 'Error getting location';
        _isLoadingLocation = false;
      });
    }
  }

  Future<void> _joinFair() async {
    if (_currentLat == null || _currentLng == null) {
      _showSnack('Please get your location first.', isError: true);
      return;
    }
    if (_nearestFair == null) {
      _showSnack('No fair data available.', isError: true);
      return;
    }
    if (!_isAtFair) {
      _showSnack(
        'You are ${_distanceToFair!.toStringAsFixed(0)} m away. Must be within ${_allowedRadius.toStringAsFixed(0)} m.',
        isError: true,
      );
      return;
    }
    await CheckInService.addParticipation(
      fairName: _nearestFair!.name,
      points: _nearestFair!.points,
    );
    await _refreshTotalPoints();
    if (!mounted) return;
    _showSnack('🎉 Joined "${_nearestFair!.name}"! +${_nearestFair!.points} pts');
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor:
            isError ? const Color(0xFFE53935) : const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final LatLng mapCenter = _currentLat != null
        ? LatLng(_currentLat!, _currentLng!)
        : _nearestFair != null
            ? LatLng(_nearestFair!.latitude, _nearestFair!.longitude)
            : const LatLng(1.5574, 103.6378);

    return Scaffold(
      body: Stack(
        children: [
          // ── MAP ──────────────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: mapCenter, initialZoom: 15),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.lab_assignment_2',
              ),
              if (_nearestFair != null)
                CircleLayer(circles: [
                  CircleMarker(
                    point: LatLng(
                        _nearestFair!.latitude, _nearestFair!.longitude),
                    radius: _allowedRadius,
                    useRadiusInMeter: true,
                    color: const Color(0x331E88E5),
                    borderColor: const Color(0xFF1E88E5),
                    borderStrokeWidth: 2,
                  ),
                ]),
              MarkerLayer(markers: [
                if (_currentLat != null)
                  Marker(
                    point: LatLng(_currentLat!, _currentLng!),
                    width: 44,
                    height: 44,
                    child: AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (_, child) =>
                          Transform.scale(scale: _pulseAnimation.value, child: child),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withValues(alpha: 0.35),
                              blurRadius: 10,
                              spreadRadius: 3,
                            )
                          ],
                        ),
                        child: const Icon(Icons.person_rounded,
                            color: Colors.red, size: 26),
                      ),
                    ),
                  ),
                if (_nearestFair != null)
                  Marker(
                    point: LatLng(
                        _nearestFair!.latitude, _nearestFair!.longitude),
                    width: 44,
                    height: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withValues(alpha: 0.35),
                            blurRadius: 10,
                            spreadRadius: 3,
                          )
                        ],
                      ),
                      child: const Icon(Icons.flag_rounded,
                          color: Color(0xFF1E88E5), size: 26),
                    ),
                  ),
              ]),
            ],
          ),

          // ── TOP HEADER ────────────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.location_city_rounded,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Fair Attendance',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.stars_rounded,
                                color: Color(0xFFFFD54F), size: 15),
                            const SizedBox(width: 5),
                            Text(
                              '$_totalPoints pts',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── BOTTOM PANEL ──────────────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // ── Address ────────────────────────────────────────
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.location_on_rounded,
                            color: Colors.red.shade400, size: 14),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _addressText,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // ── Fair Info Card ──────────────────────────────────
                  if (_nearestFair != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F7FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFBBDEFB)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E88E5),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: const Icon(Icons.event_rounded,
                                    color: Colors.white, size: 13),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _nearestFair!.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: Color(0xFF0D47A1),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _MiniStat(
                                icon: Icons.star_rounded,
                                iconColor: const Color(0xFFFFB300),
                                label: 'Points',
                                value: '${_nearestFair!.points} pts',
                              ),
                              const SizedBox(width: 8),
                              _MiniStat(
                                icon: Icons.near_me_rounded,
                                iconColor: const Color(0xFF1E88E5),
                                label: 'Distance',
                                value: _distanceToFair != null
                                    ? '${_distanceToFair!.toStringAsFixed(0)} m'
                                    : '—',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 8),

                  // ── Status + Total Points ───────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: _isAtFair
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _isAtFair
                                  ? const Color(0xFF66BB6A)
                                  : const Color(0xFFFFA726),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _isAtFair
                                    ? Icons.check_circle_rounded
                                    : Icons.cancel_rounded,
                                color: _isAtFair
                                    ? const Color(0xFF2E7D32)
                                    : const Color(0xFFE65100),
                                size: 15,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _isAtFair ? 'At Fair' : 'Not At Fair',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: _isAtFair
                                      ? const Color(0xFF2E7D32)
                                      : const Color(0xFFE65100),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFDE7),
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: const Color(0xFFFFD54F)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.emoji_events_rounded,
                                  color: Color(0xFFFFB300), size: 15),
                              const SizedBox(width: 5),
                              Text(
                                'Total: $_totalPoints pts',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: Color(0xFF795548),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // ── Buttons ─────────────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: _OutlineBtn(
                          label: 'Refresh',
                          icon: Icons.my_location_rounded,
                          onPressed:
                              _isLoadingLocation ? null : _getLocation,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: _PrimaryBtn(
                          label: 'Join Fair',
                          icon: Icons.how_to_reg_rounded,
                          onPressed:
                              _isLoadingLocation ? null : _joinFair,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const HistoryScreen()),
                        );
                        _refreshTotalPoints();
                      },
                      icon: const Icon(Icons.history_rounded, size: 18),
                      label: const Text('View History',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1565C0),
                        side: const BorderSide(color: Color(0xFF1565C0)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 13),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 10, color: Colors.grey.shade500)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryBtn extends StatelessWidget {
  const _PrimaryBtn(
      {required this.label, required this.icon, required this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(label,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1565C0),
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade200,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

class _OutlineBtn extends StatelessWidget {
  const _OutlineBtn(
      {required this.label, required this.icon, required this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(label,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF1565C0),
          side: const BorderSide(color: Color(0xFF1565C0)),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}