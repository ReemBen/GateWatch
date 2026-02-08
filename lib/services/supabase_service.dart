import 'package:supabase_flutter/supabase_flutter.dart';

class LicensePlate {
  final String? id;
  final String plateNumber;
  final bool addedByUser;
  final DateTime createdAt;
  final String? userId;

  LicensePlate({
    this.id,
    required this.plateNumber,
    required this.addedByUser,
    required this.createdAt,
    this.userId,
  });

  Map<String, dynamic> toMap() {
    return {
      'plateNumber': plateNumber,
      'addedByUser': addedByUser,
      'createdAt': createdAt.toIso8601String(),
      'userId': userId,
    };
  }

  factory LicensePlate.fromMap(Map<String, dynamic> map, String documentId) {
    return LicensePlate(
      id: documentId,
      plateNumber: map['plateNumber'] ?? '',
      addedByUser: map['addedByUser'] ?? false,
      createdAt: DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
      userId: map['userId'],
    );
  }

  LicensePlate copyWith({
    String? id,
    String? plateNumber,
    bool? addedByUser,
    DateTime? createdAt,
    String? userId,
  }) {
    return LicensePlate(
      id: id ?? this.id,
      plateNumber: plateNumber ?? this.plateNumber,
      addedByUser: addedByUser ?? this.addedByUser,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
    );
  }
}

class SupabaseService {
  static SupabaseService? _instance;
  
  factory SupabaseService() {
    _instance ??= SupabaseService._internal();
    return _instance!;
  }
  
  SupabaseService._internal();

  // Get Supabase client
  SupabaseClient get _supabase => Supabase.instance.client;

  // Get current user ID
  String? get currentUserId => _supabase.auth.currentUser?.id;

  // Check if Supabase is ready
  bool get isSupabaseReady {
    try {
      // Test if we can access the Supabase client
      _supabase.auth.currentUser; // This will throw if Supabase is not properly initialized
      return true;
    } catch (e) {
      print('Error checking Supabase readiness: $e');
      return false;
    }
  }

  // Search plates with real-time updates
  Stream<List<LicensePlate>> searchPlatesStream(String query) {
    if (!isSupabaseReady) {
      return Stream.value([]);
    }
    
    if (query.isEmpty) {
      return getAllPlatesStream();
    }
    
    return _supabase
        .from('license_plates')
        .stream(primaryKey: ['id'])
        .map((data) => data
            .where((row) => (row['plateNumber'] as String).toLowerCase().startsWith(query.toLowerCase()))
            .map((row) => LicensePlate.fromMap(row, row['id'].toString()))
            .toList());
  }

  // Get all plates with real-time updates
  Stream<List<LicensePlate>> getAllPlatesStream() {
    if (!isSupabaseReady) {
      return Stream.value([]);
    }
    
    return _supabase
        .from('license_plates')
        .stream(primaryKey: ['id'])
        .order('createdAt', ascending: false)
        .map((data) => data
            .map((row) => LicensePlate.fromMap(row, row['id'].toString()))
            .toList());
  }

  // Search plates (one-time query)
  Future<List<LicensePlate>> searchPlates(String query) async {
    if (!isSupabaseReady) {
      return [];
    }
    
    if (query.isEmpty) {
      return getAllPlates();
    }
    
    try {
      final response = await _supabase
          .from('license_plates')
          .select()
          .ilike('plateNumber', '$query%')
          .order('plateNumber');
      
      return response
          .map((row) => LicensePlate.fromMap(row, row['id'].toString()))
          .toList();
    } catch (e) {
      print('Error searching plates: $e');
      return [];
    }
  }

  // Get all plates (one-time query)
  Future<List<LicensePlate>> getAllPlates() async {
    if (!isSupabaseReady) {
      return [];
    }
    
    try {
      final response = await _supabase
          .from('license_plates')
          .select()
          .order('createdAt', ascending: false);
      
      return response
          .map((row) => LicensePlate.fromMap(row, row['id'].toString()))
          .toList();
    } catch (e) {
      print('Error getting all plates: $e');
      return [];
    }
  }

  // Get plate by number
  Future<LicensePlate?> getPlateByNumber(String plateNumber) async {
    if (!isSupabaseReady) {
      return null;
    }
    
    try {
      final response = await _supabase
          .from('license_plates')
          .select()
          .eq('plateNumber', plateNumber)
          .limit(1);
      
      if (response.isNotEmpty) {
        return LicensePlate.fromMap(response.first, response.first['id'].toString());
      }
      return null;
    } catch (e) {
      print('Error getting plate by number: $e');
      return null;
    }
  }

  // Insert new plate
  Future<String?> insertPlate(LicensePlate plate) async {
    if (!isSupabaseReady) {
      return null;
    }
    
    try {
      final response = await _supabase
          .from('license_plates')
          .insert({
            ...plate.toMap(),
            'createdAt': DateTime.now().toIso8601String(),
            'userId': currentUserId,
          })
          .select()
          .single();
      
      print('Plate added successfully with ID: ${response['id']}');
      return response['id'].toString();
    } catch (e) {
      print('Error inserting plate: $e');
      return null;
    }
  }

  // Update plate
  Future<bool> updatePlate(LicensePlate plate) async {
    if (!isSupabaseReady) {
      return false;
    }
    if (plate.id == null) return false;
    
    try {
      await _supabase
          .from('license_plates')
          .update(plate.toMap())
          .eq('id', plate.id!);
      
      print('Plate updated successfully');
      return true;
    } catch (e) {
      print('Error updating plate: $e');
      return false;
    }
  }

  // Delete plate
  Future<bool> deletePlate(String id) async {
    if (!isSupabaseReady) {
      return false;
    }
    
    try {
      await _supabase
          .from('license_plates')
          .delete()
          .eq('id', id);
      
      print('Plate deleted successfully');
      return true;
    } catch (e) {
      print('Error deleting plate: $e');
      return false;
    }
  }

  // Delete plate by number
  Future<bool> deletePlateByNumber(String plateNumber) async {
    if (!isSupabaseReady) {
      return false;
    }
    
    try {
      final plate = await getPlateByNumber(plateNumber);
      if (plate?.id != null) {
        return await deletePlate(plate!.id!);
      }
      return false;
    } catch (e) {
      print('Error deleting plate by number: $e');
      return false;
    }
  }

  // Check if plate exists
  Future<bool> plateExists(String plateNumber) async {
    if (!isSupabaseReady) return false;
    
    final plate = await getPlateByNumber(plateNumber);
    return plate != null;
  }

  // Get plates by user
  Future<List<LicensePlate>> getPlatesByUser(String userId) async {
    if (!isSupabaseReady) return [];
    
    try {
      final response = await _supabase
          .from('license_plates')
          .select()
          .eq('userId', userId)
          .order('createdAt', ascending: false);
      
      return response
          .map((row) => LicensePlate.fromMap(row, row['id'].toString()))
          .toList();
    } catch (e) {
      print('Error getting plates by user: $e');
      return [];
    }
  }

  // Get user's plates with real-time updates
  Stream<List<LicensePlate>> getUserPlatesStream(String userId) {
    if (!isSupabaseReady) {
      return Stream.value([]);
    }
    
    return _supabase
        .from('license_plates')
        .stream(primaryKey: ['id'])
        .eq('userId', userId)
        .order('createdAt', ascending: false)
        .map((data) => data
            .map((row) => LicensePlate.fromMap(row, row['id'].toString()))
            .toList());
  }

  // Get statistics
  Future<Map<String, dynamic>> getStatistics() async {
    if (!isSupabaseReady) {
      return {
        'totalPlates': 0,
        'userAddedPlates': 0,
        'systemPlates': 0,
      };
    }
    
    try {
      final totalResponse = await _supabase
          .from('license_plates')
          .select('id');
      
      final userResponse = await _supabase
          .from('license_plates')
          .select('id')
          .eq('addedByUser', true);
      
      final totalCount = totalResponse.length;
      final userCount = userResponse.length;
      
      return {
        'totalPlates': totalCount,
        'userAddedPlates': userCount,
        'systemPlates': totalCount - userCount,
      };
    } catch (e) {
      print('Error getting statistics: $e');
      return {
        'totalPlates': 0,
        'userAddedPlates': 0,
        'systemPlates': 0,
      };
    }
  }

  // Clear all data (for testing/reset purposes)
  Future<bool> clearAllData() async {
    if (!isSupabaseReady) return false;
    
    try {
      await _supabase
          .from('license_plates')
          .delete()
          .neq('id', 0); // Delete all records
      
      print('All data cleared successfully');
      return true;
    } catch (e) {
      print('Error clearing data: $e');
      return false;
    }
  }

  // Add sample data (for initialization)
  Future<void> addSampleData() async {
    if (!isSupabaseReady) return;
    
    try {
      final samplePlates = [
        {'plateNumber': '1234', 'addedByUser': false},
        {'plateNumber': '5678', 'addedByUser': false},
        {'plateNumber': '9999', 'addedByUser': false},
      ];

      for (var plateData in samplePlates) {
        await _supabase
            .from('license_plates')
            .insert({
              ...plateData,
              'createdAt': DateTime.now().toIso8601String(),
              'userId': null, // System plates
            });
      }
      
      print('Sample data added successfully');
    } catch (e) {
      print('Error adding sample data: $e');
    }
  }
}

