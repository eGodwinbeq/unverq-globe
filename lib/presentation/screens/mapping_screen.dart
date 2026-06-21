import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../providers/project_provider.dart';
import '../../core/utils/location_service.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;

class MappingScreen extends StatefulWidget {
  const MappingScreen({super.key});

  @override
  State<MappingScreen> createState() => _MappingScreenState();
}

class _MappingScreenState extends State<MappingScreen> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();
  bool _isTracking = false;
  LatLng _currentCenter = const LatLng(0, 0);

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    _setInitialLocation();
  }

  Future<void> _setInitialLocation() async {
    final pos = await _locationService.getCurrentLocation();
    if (pos != null && mounted) {
      setState(() {
        _currentCenter = LatLng(pos.latitude, pos.longitude);
      });
      _mapController.move(_currentCenter, 18);
    }
  }

  Future<void> _checkPermissions() async {
    bool hasPermission = await _locationService.handlePermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied.')),
        );
        Navigator.pop(context);
      }
    }
  }

  void _toggleTracking() {
    final provider = context.read<ProjectProvider>();
    if (!_isTracking) {
      setState(() => _isTracking = true);
      _locationService.startTracking((latLng, accuracy) {
        // Convert from gmaps.LatLng (used in ProjectProvider) to latlong2.LatLng
        final point = LatLng(latLng.latitude, latLng.longitude);
        
        if (accuracy <= 15.0) {
          provider.addTrackingPoint(latLng);
          _mapController.move(point, _mapController.camera.zoom);
        }
      });
    } else {
      _stopTracking();
    }
  }

  void _stopTracking() {
    _locationService.stopTracking();
    setState(() => _isTracking = false);
    context.read<ProjectProvider>().stopAndSaveProject().then((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  void dispose() {
    _locationService.stopTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Mapping'),
        automaticallyImplyLeading: !_isTracking,
      ),
      body: Stack(
        children: [
          Consumer<ProjectProvider>(
            builder: (context, provider, child) {
              // Convert gmaps coordinates to latlong2 for rendering
              final points = provider.currentTrackingPoints
                  .map((e) => LatLng(e.latitude, e.longitude))
                  .toList();

              return FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _currentCenter,
                  initialZoom: 18,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.globe.app',
                  ),
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: points,
                        color: Colors.red,
                        strokeWidth: 4,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: points.isNotEmpty
                        ? [
                            Marker(
                              point: points.last,
                              width: 20,
                              height: 20,
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                  border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 2)),
                                ),
                              ),
                            ),
                          ]
                        : [],
                  ),
                ],
              );
            },
          ),
          Positioned(
            bottom: 32,
            left: 24,
            right: 24,
            child: Column(
              children: [
                Consumer<ProjectProvider>(
                  builder: (context, provider, child) {
                    if (provider.currentTrackingPoints.isEmpty) return const SizedBox.shrink();
                    return Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
                      ),
                      child: Text(
                        'Points Captured: ${provider.currentTrackingPoints.length}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                ),
                ElevatedButton(
                  onPressed: _toggleTracking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isTracking ? Colors.red : Theme.of(context).colorScheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(_isTracking ? Icons.stop : Icons.play_arrow),
                      const SizedBox(width: 8),
                      Text(_isTracking ? 'STOP & SAVE' : 'START TRACKING'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
