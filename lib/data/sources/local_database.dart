import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../domain/models/project.dart';

class LocalDatabase {
  static final LocalDatabase instance = LocalDatabase._init();
  static Database? _database;

  LocalDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    if (kIsWeb) {
      // Return a dummy/mock database or handle web storage differently
      // For now, we allow the app to boot without crashing.
      throw UnsupportedError("SQLite is not supported on Web. Use a web-compatible storage.");
    }
    _database = await _initDB('globe.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE projects (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        clientName TEXT,
        description TEXT,
        createdAt TEXT NOT NULL,
        areaAcres REAL NOT NULL,
        perimeterMeters REAL NOT NULL,
        coordinates TEXT NOT NULL,
        isCompleted INTEGER NOT NULL
      )
    ''');
  }

  Future<void> insertProject(Project project) async {
    final db = await instance.database;
    await db.insert('projects', project.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Project>> getAllProjects() async {
    final db = await instance.database;
    final result = await db.query('projects', orderBy: 'createdAt DESC');
    return result.map((json) => Project.fromMap(json)).toList();
  }

  Future<void> deleteProject(String id) async {
    final db = await instance.database;
    await db.delete('projects', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateProject(Project project) async {
    final db = await instance.database;
    await db.update(
      'projects',
      project.toMap(),
      where: 'id = ?',
      whereArgs: [project.id],
    );
  }
}
