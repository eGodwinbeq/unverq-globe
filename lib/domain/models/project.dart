import 'dart:convert';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class Project {
  final String id;
  final String name;
  final String? clientName;
  final String? description;
  final DateTime createdAt;
  final double areaAcres;
  final double perimeterMeters;
  final List<LatLng> coordinates;
  final bool isCompleted;

  Project({
    required this.id,
    required this.name,
    this.clientName,
    this.description,
    required this.createdAt,
    this.areaAcres = 0.0,
    this.perimeterMeters = 0.0,
    required this.coordinates,
    this.isCompleted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'clientName': clientName,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'areaAcres': areaAcres,
      'perimeterMeters': perimeterMeters,
      'coordinates': jsonEncode(coordinates.map((e) => {'lat': e.latitude, 'lng': e.longitude}).toList()),
      'isCompleted': isCompleted ? 1 : 0,
    };
  }

  factory Project.fromMap(Map<String, dynamic> map) {
    var coordsList = jsonDecode(map['coordinates'] as String) as List;
    List<LatLng> coords = coordsList.map((e) => LatLng(e['lat'], e['lng'])).toList();

    return Project(
      id: map['id'],
      name: map['name'],
      clientName: map['clientName'],
      description: map['description'],
      createdAt: DateTime.parse(map['createdAt']),
      areaAcres: map['areaAcres'],
      perimeterMeters: map['perimeterMeters'],
      coordinates: coords,
      isCompleted: map['isCompleted'] == 1,
    );
  }

  Project copyWith({
    String? name,
    String? clientName,
    String? description,
    double? areaAcres,
    double? perimeterMeters,
    List<LatLng>? coordinates,
    bool? isCompleted,
  }) {
    return Project(
      id: id,
      name: name ?? this.name,
      clientName: clientName ?? this.clientName,
      description: description ?? this.description,
      createdAt: createdAt,
      areaAcres: areaAcres ?? this.areaAcres,
      perimeterMeters: perimeterMeters ?? this.perimeterMeters,
      coordinates: coordinates ?? this.coordinates,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}
