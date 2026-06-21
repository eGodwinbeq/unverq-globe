import '../../domain/models/project.dart';
import '../sources/local_database.dart';

class ProjectRepository {
  final LocalDatabase _db = LocalDatabase.instance;

  Future<List<Project>> getProjects() => _db.getAllProjects();
  Future<void> saveProject(Project project) => _db.insertProject(project);
  Future<void> updateProject(Project project) => _db.updateProject(project);
  Future<void> deleteProject(String id) => _db.deleteProject(id);
}
