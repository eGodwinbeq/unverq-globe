import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';
import '../../domain/models/project.dart';
import '../../data/repositories/project_repository_impl.dart';
import '../../core/utils/geo_engine.dart';

class ProjectProvider with ChangeNotifier {
  final ProjectRepository _repository = ProjectRepository();
  List<Project> _projects = [];
  Project? _activeProject;
  List<LatLng> _currentTrackingPoints = [];
  bool _isTracking = false;

  List<Project> get projects => _projects;
  Project? get activeProject => _activeProject;
  List<LatLng> get currentTrackingPoints => _currentTrackingPoints;
  bool get isTracking => _isTracking;

  Future<void> loadProjects() async {
    try {
      _projects = await _repository.getProjects();
    } catch (e) {
      debugPrint("Database not available on this platform: $e");
      _projects = []; // Provide empty list for Web/unsupported platforms
    }
    notifyListeners();
  }

  void startNewProject(String name, String? client, String? desc) {
    _activeProject = Project(
      id: const Uuid().v4(),
      name: name,
      clientName: client,
      description: desc,
      createdAt: DateTime.now(),
      coordinates: [],
    );
    _currentTrackingPoints = [];
    _isTracking = true;
    notifyListeners();
  }

  void addTrackingPoint(LatLng point) {
    if (_isTracking) {
      _currentTrackingPoints.add(point);
      notifyListeners();
    }
  }

  Future<void> stopAndSaveProject() async {
    if (_activeProject == null) return;

    _isTracking = false;
    
    // Auto-close logic and calculations
    List<LatLng> finalizedCoords = List.from(_currentTrackingPoints);
    if (finalizedCoords.isNotEmpty) {
      double area = GeoEngine.calculateAreaInAcres(finalizedCoords);
      double perimeter = GeoEngine.calculatePerimeterInMeters(finalizedCoords);

      final updatedProject = _activeProject!.copyWith(
        coordinates: finalizedCoords,
        areaAcres: area,
        perimeterMeters: perimeter,
        isCompleted: true,
      );

      try {
        await _repository.saveProject(updatedProject);
      } catch (e) {
        debugPrint("Save failed: Platform likely doesn't support SQLite (Web)");
        // On web, we just add it to the local session list so you can see it
        _projects.insert(0, updatedProject);
      }
      await loadProjects();
    }
    
    _activeProject = null;
    _currentTrackingPoints = [];
    notifyListeners();
  }

  Future<void> deleteProject(String id) async {
    await _repository.deleteProject(id);
    await loadProjects();
  }
}
