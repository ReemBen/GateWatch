import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:license_plate_checker/services/supabase_service.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'license_plates.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE license_plates(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plate_number TEXT UNIQUE NOT NULL,
        added_by_user INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        user_id TEXT
      )
    ''');

    // Add some sample data
    await db.insert('license_plates', {
      'plate_number': '1234',
      'added_by_user': 0,
      'created_at': DateTime.now().toIso8601String(),
      'user_id': null,
    });
    await db.insert('license_plates', {
      'plate_number': '5678',
      'added_by_user': 0,
      'created_at': DateTime.now().toIso8601String(),
      'user_id': null,
    });
    await db.insert('license_plates', {
      'plate_number': '9999',
      'added_by_user': 0,
      'created_at': DateTime.now().toIso8601String(),
      'user_id': null,
    });
  }

  Future<List<LicensePlate>> searchPlates(String query) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'license_plates',
      where: 'plate_number LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'plate_number ASC',
    );
    return List.generate(maps.length, (i) => _mapToLicensePlate(maps[i]));
  }

  Future<LicensePlate?> getPlateByNumber(String plateNumber) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'license_plates',
      where: 'plate_number = ?',
      whereArgs: [plateNumber],
    );
    if (maps.isNotEmpty) {
      return _mapToLicensePlate(maps.first);
    }
    return null;
  }

  Future<int> insertPlate(LicensePlate plate) async {
    final db = await database;
    final map = _licensePlateToMap(plate);
    try {
      return await db.insert('license_plates', map);
    } catch (e) {
      // If it's a unique constraint violation, throw a more specific error
      if (e.toString().contains('UNIQUE constraint failed')) {
        throw Exception('Plate ${plate.plateNumber} already exists');
      }
      rethrow;
    }
  }

  Future<int> deletePlate(int id) async {
    final db = await database;
    return await db.delete(
      'license_plates',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<LicensePlate>> getAllPlates() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'license_plates',
      orderBy: 'plate_number ASC',
    );
    
    // If no plates found, insert sample data
    if (maps.isEmpty) {
      await _insertSampleData(db);
      // Query again after inserting sample data
      final newMaps = await db.query(
        'license_plates',
        orderBy: 'plate_number ASC',
      );
      return List.generate(newMaps.length, (i) => _mapToLicensePlate(newMaps[i]));
    }
    
    return List.generate(maps.length, (i) => _mapToLicensePlate(maps[i]));
  }
  
  Future<void> _insertSampleData(Database db) async {
    try {
      await db.insert('license_plates', {
        'plate_number': '1234',
        'added_by_user': 0,
        'created_at': DateTime.now().toIso8601String(),
        'user_id': null,
      });
      
      await db.insert('license_plates', {
        'plate_number': '5678',
        'added_by_user': 0,
        'created_at': DateTime.now().toIso8601String(),
        'user_id': null,
      });
      
      await db.insert('license_plates', {
        'plate_number': '9999',
        'added_by_user': 0,
        'created_at': DateTime.now().toIso8601String(),
        'user_id': null,
      });
    } catch (e) {
      print('Error inserting sample data: $e');
    }
  }

  // Test method to verify database is working
  Future<void> testDatabase() async {
    try {
      print('Testing database...');
      final db = await database;
      print('Database connection successful');
      
      // Test query
      final result = await db.query('license_plates', limit: 1);
      print('Test query successful, found ${result.length} records');
      
      // Test insert
      final testPlate = LicensePlate(
        plateNumber: 'TEST123',
        addedByUser: true,
        createdAt: DateTime.now(),
      );
      final id = await insertPlate(testPlate);
      print('Test insert successful, ID: $id');
      
      // Test delete
      await deletePlate(id);
      print('Test delete successful');
      
      print('Database test completed successfully');
    } catch (e) {
      print('Database test failed: $e');
    }
  }

  // Helper methods to convert between database maps and LicensePlate objects
  Map<String, dynamic> _licensePlateToMap(LicensePlate plate) {
    final map = {
      'plate_number': plate.plateNumber,
      'added_by_user': plate.addedByUser ? 1 : 0,
      'created_at': plate.createdAt.toIso8601String(),
      'user_id': plate.userId,
    };
    // Only include id if it's not null (for updates)
    if (plate.id != null) {
      map['id'] = plate.id;
    }
    return map;
  }

  LicensePlate _mapToLicensePlate(Map<String, dynamic> map) {
    return LicensePlate(
      id: map['id']?.toString(),
      plateNumber: map['plate_number'] ?? '',
      addedByUser: map['added_by_user'] == 1,
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
      userId: map['user_id'],
    );
  }
}

