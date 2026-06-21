import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../providers/project_provider.dart';
import '../../core/utils/location_service.dart';

class MappingScreen extends StatefulWidget {
  const MappingScreen({super.key});

  @override
  State<MappingScreen> createState() => _MappingScreenState();
}

class _MappingScreenState extends State<MappingScreen> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();
  bool _isTracking = false;
  LatLng? _liveLocation;
  LatLng _mapCenter = const LatLng(0, 0);

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    _setInitialLocation();
    _startLivePositionUpdates();
  }

  void _startLivePositionUpdates() {
    _locationService.startTracking((latLng, accuracy) {
      if (mounted) {
        setState(() {
          _liveLocation = latLng;
        });
        
        if (_isTracking) {
          final provider = context.read<ProjectProvider>();
          debugPrint("Tracking update: accuracy=$accuracy");
          // Only add point to the project if accuracy is decent (under 30m)
          if (accuracy <= 30.0) {
            provider.addTrackingPoint(latLng);
          }
          // Always follow the user while tracking
          _mapController.move(latLng, _mapController.camera.zoom);
        }
      }
    });
  }

  Future<void> _setInitialLocation() async {
    final pos = await _locationService.getCurrentLocation();
    if (pos != null && mounted) {
      final initialPoint = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _liveLocation = initialPoint;
        _mapCenter = initialPoint;
      });
      _mapController.move(initialPoint, 18);
    }
  }

  Future<void> _checkPermissions() async {
    bool hasPermission = await _locationService.handlePermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission denied or services disabled. Please enable them in settings.'),
            duration: Duration(seconds: 5),
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  void _toggleTracking() {
    if (!_isTracking) {
      setState(() => _isTracking = true);
      // Tracking logic is already handled in _startLivePositionUpdates via _isTracking flag
    } else {
      _stopTracking();
    }
  }

  void _stopTracking() {
    setState(() => _isTracking = false);
    // Don't stop the underlying service yet, just save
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
              final points = List<LatLng>.from(provider.currentTrackingPoints);

              return FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _mapCenter,
                  initialZoom: 18,
                  minZoom: 3,
                  maxZoom: 20,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.globe.app',
                  ),
                  if (points.length >= 2)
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
                    markers: [
                      if (_liveLocation != null)
                        Marker(
                          point: _liveLocation!,
                          width: 25,
                          height: 25,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.blue.withValues(alpha: 0.8),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 4,
                                  spreadRadius: 1,
                                )
                              ],
                            ),
                          ),
                        ),
                    ],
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
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10)],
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
