import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:turf/turf.dart' as turf;

class GeoEngine {
  static double calculateAreaInAcres(List<LatLng> points) {
    if (points.length < 3) return 0.0;

    // Close the polygon if not closed
    List<LatLng> closedPoints = List.from(points);
    if (closedPoints.first != closedPoints.last) {
      closedPoints.add(closedPoints.first);
    }

    final polygonCoords = closedPoints.map((p) => turf.Position(p.longitude, p.latitude)).toList();
    final polygon = turf.Polygon(coordinates: [polygonCoords]);

    // area returns square meters
    final areaSqMeters = turf.area(polygon);
    
    // 1 square meter = 0.000247105 acres
    return (areaSqMeters ?? 0.0) * 0.000247105;
  }

  static double calculatePerimeterInMeters(List<LatLng> points) {
    if (points.length < 2) return 0.0;

    double totalDistance = 0.0;
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = turf.Point(coordinates: turf.Position(points[i].longitude, points[i].latitude));
      final p2 = turf.Point(coordinates: turf.Position(points[i+1].longitude, points[i+1].latitude));
      totalDistance += turf.distance(p1, p2, turf.Unit.meters);
    }

    // Add distance back to start to close perimeter
    final last = turf.Point(coordinates: turf.Position(points.last.longitude, points.last.latitude));
    final first = turf.Point(coordinates: turf.Position(points.first.longitude, points.first.latitude));
    totalDistance += turf.distance(last, first, turf.Unit.meters);

    return totalDistance;
  }

  static List<LatLng> cleanCoordinates(List<Map<LatLng, double>> rawPoints) {
    // Filter points with accuracy worse than 10m
    return rawPoints
        .where((p) => p.values.first <= 10.0)
        .map((p) => p.keys.first)
        .toList();
  }
}
