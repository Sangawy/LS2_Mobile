import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../system/models/manifest.dart';
import '../../shared/widgets/common_app_bar.dart';

class ManifestTrackingView extends StatefulWidget {
  final Manifest manifest;

  const ManifestTrackingView({super.key, required this.manifest});

  @override
  State<ManifestTrackingView> createState() => _ManifestTrackingViewState();
}

class _ManifestTrackingViewState extends State<ManifestTrackingView> {
  // Warehouse Coordinates
  final Map<String, LatLng> _warehouseCoordinates = {
    'YIWU': const LatLng(29.3151, 120.0768),
    'GUANGZHOU': const LatLng(23.1291, 113.2644),
    'FOSHAN': const LatLng(23.0215, 113.1214),
    'SHENZHEN': const LatLng(22.5431, 114.0579),
    'SHANGHAI': const LatLng(31.2304, 121.4737),
  };

  // Hardcoded coordinates for common ports
  final Map<String, LatLng> _portCoordinates = {
    'SHANGHAI': const LatLng(31.2304, 121.4737),
    'GUANGZHOU': const LatLng(23.1291, 113.2644),
    'NINGBO': const LatLng(29.8683, 121.5440),
    'SHENZHEN': const LatLng(22.5431, 114.0579),
    'JEBEL ALI': const LatLng(24.9857, 55.0273),
    'DUBAI': const LatLng(25.2048, 55.2708),
    'MERSIN': const LatLng(36.8121, 34.6415),
    'ISKENDERUN': const LatLng(36.5872, 36.1735),
    'UMM QASR': const LatLng(30.0405, 47.9317),
    'BANDAR ABBAS': const LatLng(27.1832, 56.2666),
    'ISTANBUL': const LatLng(41.0082, 28.9784),
    'ERBIL': const LatLng(36.1901, 44.0091),
    'SULAYMANIYAH': const LatLng(35.5575, 45.4309),
    'BAGHDAD': const LatLng(33.3152, 44.3661),
    'BASRA': const LatLng(30.5081, 47.7835),
  };

  late LatLng _startPoint;
  late LatLng _endPoint;
  late LatLng _currentPosition;
  List<LatLng> _routePoints = [];
  double _progress = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Simulate loading for better UX and ensure context is ready
    Future.delayed(Duration.zero, () {
      _calculateRoute();
    });
  }

  void _calculateRoute() {
    // 1. Determine Start Point (Warehouse)
    String startName =
        widget.manifest.departureWarehouse?.toUpperCase() ?? 'YIWU';

    // Fallback to Port of Loading if warehouse not found/common
    if (!_warehouseCoordinates.containsKey(startName)) {
      startName = widget.manifest.portOfLoading?.toUpperCase() ?? 'YIWU';
    }

    LatLng findStartCoord(String name) {
      // Check warehouses first
      for (var entry in _warehouseCoordinates.entries) {
        if (name.contains(entry.key)) return entry.value;
      }
      // Check ports fallback
      for (var entry in _portCoordinates.entries) {
        if (name.contains(entry.key)) return entry.value;
      }
      return const LatLng(29.3151, 120.0768); // Fallback Yiwu
    }

    _startPoint = findStartCoord(startName);

    // 2. Determine End Point (Port)
    // Prioritize UMM QASR or BANDAR ABBAS based on manifest data
    String endName = widget.manifest.portOfDischarge?.toUpperCase() ?? '';

    if (endName.isEmpty) {
      // Try to guess from notes or status if port is missing, otherwise default
      endName = 'UMM QASR';
    }

    LatLng findEndCoord(String name) {
      if (name.contains('BANDAR')) return _portCoordinates['BANDAR ABBAS']!;
      if (name.contains('QASR') || name.contains('UMM')) {
        return _portCoordinates['UMM QASR']!;
      }

      for (var entry in _portCoordinates.entries) {
        if (name.contains(entry.key)) return entry.value;
      }
      return _portCoordinates['UMM QASR']!; // Default to Umm Qasr
    }

    _endPoint = findEndCoord(endName);

    // 3. Generate Route (Sea Path)
    _routePoints = _getSeaRoute(_startPoint, _endPoint);

    // 4. Calculate Progress & Current Position
    DateTime? start = DateTime.tryParse(widget.manifest.createdAt ?? '');
    if (start == null && widget.manifest.departureDate != null) {
      start = DateTime.tryParse(widget.manifest.departureDate!);
    }

    DateTime? end = DateTime.tryParse(widget.manifest.arrivalDate ?? '');

    if (start != null && end != null) {
      final totalDuration = end.difference(start).inSeconds;
      final elapsed = DateTime.now().difference(start).inSeconds;

      if (totalDuration > 0) {
        _progress = (elapsed / totalDuration).clamp(0.0, 1.0);
      } else {
        _progress = 1.0;
      }
    } else {
      _progress = 0.3; // Default visual progress
    }

    // Interpolate Position along the polyline
    _currentPosition = _interpolatePosition(_routePoints, _progress);

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<LatLng> _getSeaRoute(LatLng start, LatLng end) {
    // Simple logic: If moving from East (China) to West (Middle East), add sea waypoints
    // Added more intermediate points to create a smoother "flexible" curve effect
    if (start.longitude > 100 && end.longitude < 60) {
      return [
        start,
        const LatLng(25.0, 118.0), // Taiwan Strait
        const LatLng(20.0, 115.0), // South China Sea
        const LatLng(15.0, 112.0), // Off Vietnam
        const LatLng(8.0, 108.0), // South Vietnam
        const LatLng(3.0, 105.0), // Near Singapore
        const LatLng(2.0, 102.0), // Malacca Strait Entry
        const LatLng(4.0, 99.0), // Malacca Strait Mid
        const LatLng(6.0, 95.0), // Malacca Outlet
        const LatLng(5.8, 88.0), // Bay of Bengal South
        const LatLng(5.5, 80.5), // South of Sri Lanka
        const LatLng(8.0, 75.0), // Laccadive Sea
        const LatLng(12.0, 68.0), // Arabian Sea South
        const LatLng(17.0, 63.0), // Arabian Sea Mid
        const LatLng(22.0, 60.0), // Near Oman
        const LatLng(25.0, 58.0), // Gulf of Oman
        const LatLng(26.5, 56.5), // Strait of Hormuz
        end
      ];
    }
    // Straight line fallback for other routes (e.g. Turkey -> Iraq)
    return [start, end];
  }

  LatLng _interpolatePosition(List<LatLng> points, double progress) {
    if (points.isEmpty) return const LatLng(0, 0);
    if (points.length == 1) return points.first;

    // Calculate total length
    double totalLength = 0;
    for (int i = 0; i < points.length - 1; i++) {
      totalLength +=
          const Distance().as(LengthUnit.Meter, points[i], points[i + 1]);
    }

    double targetDistance = totalLength * progress;
    double currentDistance = 0;

    for (int i = 0; i < points.length - 1; i++) {
      double segmentLength =
          const Distance().as(LengthUnit.Meter, points[i], points[i + 1]);
      if (currentDistance + segmentLength >= targetDistance) {
        // Target is in this segment
        double segmentProgress =
            (targetDistance - currentDistance) / segmentLength;
        double lat = points[i].latitude +
            (points[i + 1].latitude - points[i].latitude) * segmentProgress;
        double lng = points[i].longitude +
            (points[i + 1].longitude - points[i].longitude) * segmentProgress;
        return LatLng(lat, lng);
      }
      currentDistance += segmentLength;
    }

    return points.last;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        appBar: CommonAppBar(title: 'Live Tracking'),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: const CommonAppBar(title: 'Live Tracking'),
      body: Column(
        children: [
          // Map Area
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _currentPosition,
                initialZoom: 4.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.ls2.mobile',
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: colorScheme.primary.withValues(alpha: 0.7),
                      strokeWidth: 4,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    // Start Marker
                    Marker(
                      point: _startPoint,
                      width: 80,
                      height: 80,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_on,
                              color: Colors.green, size: 30),
                        ],
                      ),
                    ),
                    // End Marker
                    Marker(
                      point: _endPoint,
                      width: 80,
                      height: 80,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.flag, color: Colors.red, size: 30),
                        ],
                      ),
                    ),
                    // Current Position Marker
                    Marker(
                      point: _currentPosition,
                      width: 40,
                      height: 40,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8),
                          ],
                        ),
                        child: Transform.flip(
                          flipX: true, // Face West (Left) but keep upright
                          child: Icon(Icons.directions_boat,
                              color: colorScheme.primary, size: 24),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Info Panel
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(30)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                )
              ],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(Icons.route, color: colorScheme.primary),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Shipment Progress',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              widget.manifest.manifestNumber,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${(_progress * 100).toInt()}%',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Progress Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: _progress,
                      minHeight: 8,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(colorScheme.primary),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Ports
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: _buildPortInfo(
                          context,
                          widget.manifest.portOfLoading ?? 'Origin',
                          widget.manifest.departureDate?.split(' ')[0] ?? 'N/A',
                          true,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Icon(Icons.arrow_forward, color: Colors.grey),
                      ),
                      Expanded(
                        child: _buildPortInfo(
                          context,
                          widget.manifest.portOfDischarge ?? 'Destination',
                          widget.manifest.arrivalDate?.split(' ')[0] ?? 'N/A',
                          false,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortInfo(
      BuildContext context, String port, String date, bool isStart) {
    return Column(
      crossAxisAlignment:
          isStart ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Text(
          isStart ? 'Departure' : 'Arrival',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          port,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        Text(
          date,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
