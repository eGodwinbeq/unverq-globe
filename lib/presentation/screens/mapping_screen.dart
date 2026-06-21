import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/project_provider.dart';
import '../../core/utils/location_service.dart';

class MappingScreen extends StatefulWidget {
  const MappingScreen({super.key});

  @override
  State<MappingScreen> createState() => _MappingScreenState();
}

class _MappingScreenState extends State<MappingScreen> {
  GoogleMapController? _mapController;
  final LocationService _locationService = LocationService();
  bool _isTracking = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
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
        if (accuracy <= 15.0) { // Slightly lenient during live view
          provider.addTrackingPoint(latLng);
          _mapController?.animateCamera(CameraUpdate.newLatLng(latLng));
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
              return GoogleMap(
                initialCameraPosition: const CameraPosition(
                  target: LatLng(0, 0),
                  zoom: 2,
                ),
                mapType: MapType.satellite,
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                polylines: {
                  Polyline(
                    polylineId: const PolylineId('trail'),
                    points: provider.currentTrackingPoints,
                    color: Colors.red,
                    width: 4,
                  ),
                },
                onMapCreated: (controller) => _mapController = controller,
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
                      margin: const EdgeInsets.bottom(16),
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
