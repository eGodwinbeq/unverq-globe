import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../domain/models/project.dart';
import 'package:share_plus/share_plus.dart';

class ResultsScreen extends StatelessWidget {
  final Project project;

  const ResultsScreen({super.key, required this.project});

  void _exportKML() {
    String kml = '''<?xml version="1.0" encoding="UTF-8"?>
<kml xmlns="http://www.opengis.net/kml/2.2">
  <Document>
    <name>${project.name}</name>
    <Style id="polyStyle">
      <LineStyle><color>ff0000ff</color><width>2</width></LineStyle>
      <PolyStyle><color>400000ff</color></PolyStyle>
    </Style>
    <Placemark>
      <name>${project.name}</name>
      <styleUrl>#polyStyle</styleUrl>
      <Polygon>
        <outerBoundaryIs>
          <LinearRing>
            <coordinates>
${project.coordinates.map((c) => '${c.longitude},${c.latitude},0').join('\n')}
            </coordinates>
          </LinearRing>
        </outerBoundaryIs>
      </Polygon>
    </Placemark>
  </Document>
</kml>''';
    
    Share.share(kml, subject: '${project.name}_export.kml');
  }

  @override
  Widget build(BuildContext context) {
    // Convert project coordinates to latlong2.LatLng
    final points = project.coordinates
        .map((e) => LatLng(e.latitude, e.longitude))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(project.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _exportKML,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: points.isNotEmpty ? points.first : const LatLng(0, 0),
                initialZoom: 16,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.globe.app',
                ),
                if (points.isNotEmpty)
                  PolygonLayer(
                    polygons: [
                      Polygon(
                        points: points,
                        color: Colors.green.withOpacity(0.3),
                        borderStrokeWidth: 2,
                        borderColor: Colors.green,
                        isFilled: true,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Survey Results',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _ResultTile(
                    label: 'Total Area',
                    value: '${project.areaAcres.toStringAsFixed(4)} Acres',
                    icon: Icons.square_foot,
                  ),
                  const Divider(),
                  _ResultTile(
                    label: 'Perimeter',
                    value: '${project.perimeterMeters.toStringAsFixed(2)} Meters',
                    icon: Icons.straighten,
                  ),
                  const Divider(),
                  _ResultTile(
                    label: 'Coordinates',
                    value: '${project.coordinates.length} Points',
                    icon: Icons.location_on,
                  ),
                  const Divider(),
                  if (project.clientName != null) ...[
                    _ResultTile(
                      label: 'Client',
                      value: project.clientName!,
                      icon: Icons.person,
                    ),
                    const Divider(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ResultTile({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
        ],
      ),
    );
  }
}
