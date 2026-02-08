import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'dart:async';
import 'package:license_plate_checker/services/supabase_service.dart';
import 'package:license_plate_checker/database/database_helper.dart';
import 'package:license_plate_checker/services/ocr_service.dart';
import 'package:license_plate_checker/widgets/add_plate_dialog.dart';
import 'package:license_plate_checker/widgets/plate_suggestion_item.dart';
import 'package:license_plate_checker/widgets/app_logo.dart';
import 'package:license_plate_checker/widgets/banner_ad_widget.dart';
import 'package:license_plate_checker/widgets/native_ad_list_tile.dart';
// import 'package:license_plate_checker/widgets/microphone_button.dart';
import 'package:license_plate_checker/feature_flags.dart';
import 'package:license_plate_checker/services/speech_recognition_service.dart';

class HomeScreen extends StatefulWidget {
  final bool supabaseInitialized;
  
  const HomeScreen({super.key, required this.supabaseInitialized});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final SupabaseService _supabaseService = SupabaseService();
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  final OCRService _ocrService = OCRService();
  final SpeechRecognitionService _speech = SpeechRecognitionService();
  
  List<LicensePlate> _suggestions = [];
  List<LicensePlate> _allPlates = [];
  bool _isExactMatch = false;
  bool _isLoading = false;
  StreamSubscription<List<LicensePlate>>? _platesSubscription;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadPlates();
    
    // Periodically attempt to subscribe when Supabase becomes ready (silent background)
    Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_supabaseService.isSupabaseReady && _platesSubscription == null && !_isLoading) {
        _subscribeToAllPlates();
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _platesSubscription?.cancel();
    _ocrService.dispose();
    super.dispose();
  }

  Future<void> _loadPlates() async {
    print('Loading plates from local database first...');
    
    // Always use local database first for immediate display
    await _loadPlatesFromLocalDatabase();
    
    // Then optionally sync with Supabase in the background
    if (widget.supabaseInitialized && _supabaseService.isSupabaseReady) {
      print('Syncing with Supabase in background...');
      _syncWithSupabaseInBackground();
    }
  }

  // Background sync with Supabase (non-blocking)
  Future<void> _syncWithSupabaseInBackground() async {
    try {
      print('Starting background sync with Supabase...');
      
      // Get all local plates
      final localPlates = await _databaseHelper.getAllPlates();
      print('Found ${localPlates.length} local plates to sync');
      
      // Upload each plate to Supabase
      for (final plate in localPlates) {
        try {
          await _supabaseService.insertPlate(plate);
          print('Synced plate ${plate.plateNumber} to Supabase');
        } catch (e) {
          print('Failed to sync plate ${plate.plateNumber}: $e');
          // Continue with other plates even if one fails
        }
      }
      
      print('Background sync completed');
    } catch (e) {
      print('Background sync failed: $e');
      // Don't show error to user, this is background operation
    }
  }

  // Sync individual plate to Supabase in background
  Future<void> _syncPlateToSupabaseInBackground(LicensePlate plate) async {
    try {
      print('Syncing plate ${plate.plateNumber} to Supabase in background...');
      await _supabaseService.insertPlate(plate);
      print('Successfully synced plate ${plate.plateNumber} to Supabase');
    } catch (e) {
      print('Failed to sync plate ${plate.plateNumber} to Supabase: $e');
      // Don't show error to user, this is background operation
    }
  }

  // Delete plate from Supabase in background
  Future<void> _deletePlateFromSupabaseInBackground(LicensePlate plate) async {
    try {
      print('Deleting plate ${plate.plateNumber} from Supabase in background...');
      if (plate.id != null) {
        await _supabaseService.deletePlate(plate.id!);
        print('Successfully deleted plate ${plate.plateNumber} from Supabase');
      }
    } catch (e) {
      print('Failed to delete plate ${plate.plateNumber} from Supabase: $e');
      // Don't show error to user, this is background operation
    }
  }

  Future<void> _loadPlatesFromLocalDatabase() async {
    setState(() {
      _isLoading = true;
    });

    try {
      print('Loading plates from local database...');
      final plates = await _databaseHelper.getAllPlates();
      print('Loaded ${plates.length} plates from local database: ${plates.map((p) => p.plateNumber).toList()}');
      
      setState(() {
        _allPlates = plates;
        _isLoading = false;
      });
      _onSearchChanged();
    } catch (e) {
      print('Error loading plates from local database: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _retrySupabaseConnection() async {}

  void _subscribeToAllPlates() {
    if (!widget.supabaseInitialized || !_supabaseService.isSupabaseReady) {
      return;
    }
    
    try {
      _platesSubscription?.cancel();
      _platesSubscription = _supabaseService.getAllPlatesStream().listen(
        (plates) {
          if (mounted) {
            setState(() {
              _allPlates = plates;
            });
            _onSearchChanged();
          }
        },
        onError: (error) {
          print('Error in plates subscription: $error');
        },
      );
    } catch (e) {
      print('Error subscribing to plates: $e');
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    
    if (query.isEmpty) {
      setState(() {
        _suggestions = List<LicensePlate>.from(_allPlates);
        _isExactMatch = false;
      });
      return;
    }
    
    // Always use local search for instant results
    _searchPlatesLocally(query);
  }

  void _searchPlatesLocally(String query) {
    // Local filtering for instant results (ignore hyphens when matching)
    String _normalizePlate(String value) => value.replaceAll('-', '');
    final normalizedQuery = _normalizePlate(query);
    final filtered = _allPlates
        .where((p) => _normalizePlate(p.plateNumber).startsWith(normalizedQuery))
        .toList()
      ..sort((a, b) => a.plateNumber.compareTo(b.plateNumber));

    final exact = _allPlates.any((p) => _normalizePlate(p.plateNumber) == normalizedQuery);

    setState(() {
      _suggestions = filtered;
      _isExactMatch = exact;
    });
  }

  Future<void> _searchPlatesFromDatabase(String query) async {
    if (query.isEmpty) {
      // Load all plates and update suggestions
      try {
        final plates = await _databaseHelper.getAllPlates();
        setState(() {
          _allPlates = plates;
          _suggestions = List<LicensePlate>.from(plates);
          _isExactMatch = false;
        });
      } catch (e) {
        print('Error loading plates from database: $e');
      }
      return;
    }

    try {
      final plates = await _databaseHelper.searchPlates(query);
      setState(() {
        _allPlates = plates;
        _suggestions = plates;
        _isExactMatch = plates.any((p) => p.plateNumber == query);
      });
    } catch (e) {
      print('Error searching plates from database: $e');
    }
  }

  Future<void> _addPlate() async {
    final result = await showDialog<dynamic>(
      context: context,
      builder: (context) => const AddPlateDialog(),
    );

    if (result == null) return;

    // If user entered manually, result is String
    if (result is String) {
      final plateNumber = result.trim();
      if (plateNumber.isEmpty) return;
      try {
        final newPlate = LicensePlate(
          plateNumber: plateNumber,
          addedByUser: true,
          createdAt: DateTime.now(),
        );
        
        // Always add to local database first for immediate display
        await _databaseHelper.insertPlate(newPlate);
        
        if (mounted) {
          // Update UI immediately with local data
          await _loadPlatesFromLocalDatabase();
          _onSearchChanged();
          _showSnackBar('Plate $plateNumber added successfully!', Colors.green);
          
          // Then sync to Supabase in background
          if (widget.supabaseInitialized && _supabaseService.isSupabaseReady) {
            _syncPlateToSupabaseInBackground(newPlate);
          }
        }
      } catch (e) {
        if (mounted) {
          final errorMessage = e.toString().contains('already exists') 
              ? 'Plate $plateNumber already exists'
              : 'Failed to add $plateNumber';
          _showSnackBar(errorMessage, Colors.red);
        }
      }
      return;
    }

    // If camera multi-select, result is List<String>
    if (result is List<String>) {
      int success = 0;
      int failed = 0;
      for (final plate in result) {
        try {
          final newPlate = LicensePlate(
            plateNumber: plate,
            addedByUser: true,
            createdAt: DateTime.now(),
          );
          
          // Always add to local database first
          await _databaseHelper.insertPlate(newPlate);
          success++;
        } catch (e) {
          print('Failed to add plate $plate: $e');
          failed++;
        }
      }
      if (mounted) {
        // Update UI immediately with local data
        await _loadPlatesFromLocalDatabase();
        _onSearchChanged();
        final msg = failed == 0
            ? 'Added $success plate(s) successfully.'
            : 'Added $success, failed $failed.';
        _showSnackBar(msg, failed == 0 ? Colors.green : Colors.orange);
        
        // Then sync to Supabase in background
        if (widget.supabaseInitialized && _supabaseService.isSupabaseReady) {
          _syncWithSupabaseInBackground();
        }
      }
    }
  }

  void _onNumberRecognized(String number) {
    _searchController.text = number;
    _onSearchChanged();
    _showSnackBar('Number $number recognized from speech!', Colors.blue);
  }

  Future<void> _removePlate(LicensePlate plate) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        clipBehavior: Clip.antiAlias,
        scrollable: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.warning_amber_rounded,
                color: Colors.red.shade700,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Remove License Plate',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
        content: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Are you sure you want to remove this license plate?',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: plate.addedByUser ? Color(0xFFE3F2FD) : Colors.blue.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.directions_car,
                          color: plate.addedByUser ? Color(0xFF1976D2) : Colors.blue.shade700,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plate.plateNumber,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (FeatureFlags.enableTags && plate.addedByUser)
                              Text(
                                'Added by user',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF1976D2),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'This action cannot be undone.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.red.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey.shade600,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Remove Plate',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );

    if (confirmed == true) {
      try {
        if (plate.id != null) {
          // Always delete from local database first
          final localPlates = await _databaseHelper.getAllPlates();
          final localPlate = localPlates.firstWhere(
            (p) => p.plateNumber == plate.plateNumber,
            orElse: () => throw Exception('Plate not found'),
          );
          if (localPlate.id != null) {
            await _databaseHelper.deletePlate(int.parse(localPlate.id!));
          }
          
          if (mounted) {
            // Update UI immediately with local data
            await _loadPlatesFromLocalDatabase();
            _onSearchChanged();
            _showSnackBar('Plate ${plate.plateNumber} removed successfully!', Colors.green);
            
            // Then sync to Supabase in background
            if (widget.supabaseInitialized && _supabaseService.isSupabaseReady) {
              _deletePlateFromSupabaseInBackground(plate);
            }
          }
        }
      } catch (e) {
        if (mounted) {
          _showSnackBar('Failed to remove plate.', Colors.red);
        }
      }
    }
  }

  Future<void> _useCamera() async {
    try {
      final recognizedPlates = await _ocrService.recognizeLicensePlates();
      
      if (recognizedPlates != null && recognizedPlates.isNotEmpty) {
        if (!mounted) return;
        
        // Show dialog with multiple plate options
        final selectedPlate = await showDialog<String>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.camera_alt,
                    color: Colors.blue.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'License Plates Detected',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Found ${recognizedPlates.length} potential license plate(s):',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: recognizedPlates.length,
                    itemBuilder: (context, index) {
                      final plateDetection = recognizedPlates[index];
                      final plate = plateDetection.plateNumber;
                      final confidence = plateDetection.confidence;
                      final format = plateDetection.format;
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _getConfidenceColor(confidence).shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                color: _getConfidenceColor(confidence).shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  plate,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _getConfidenceColor(confidence).shade100,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _getConfidenceColor(confidence).shade300),
                                ),
                                child: Text(
                                  '${(confidence * 100).toInt()}%',
                                  style: TextStyle(
                                    color: _getConfidenceColor(confidence).shade700,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Length: ${plate.length} characters',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                'Format: $format',
                                style: TextStyle(
                                  color: _getFormatColor(format),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Confidence: ${(confidence * 100).toInt()}%',
                                style: TextStyle(
                                  color: _getConfidenceColor(confidence).shade600,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          onTap: () => _showPlateDetails(plateDetection, dialogContext),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Tap on a plate number to select it, or cancel to skip.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
                actions: [
                  TextButton(
                    onPressed: () => _useCamera(), // Retake photo
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.blue.shade600,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: const Text(
                      'Retake Photo',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(null),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );

        if (selectedPlate != null) {
          // Show confirmation dialog for the selected plate
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (BuildContext dialogContext) => AlertDialog(
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.check_circle,
                      color: Colors.green.shade700,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Confirm Selection',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Selected plate number:'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Text(
                      selectedPlate,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Would you like to add this to your list?'),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey.shade600,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Add to List',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            ),
          );

          if (confirmed == true) {
            try {
              final newPlate = LicensePlate(
                plateNumber: selectedPlate,
                addedByUser: true,
                createdAt: DateTime.now(),
              );
              
              // Always add to local database first
              await _databaseHelper.insertPlate(newPlate);
              
              if (mounted) {
                // Update UI immediately with local data
                await _loadPlatesFromLocalDatabase();
                _onSearchChanged();
                _showSnackBar('Plate $selectedPlate added successfully!', Colors.green);
                
                // Then sync to Supabase in background
                if (widget.supabaseInitialized && _supabaseService.isSupabaseReady) {
                  _syncPlateToSupabaseInBackground(newPlate);
                }
              }
            } catch (e) {
              if (mounted) {
                final errorMessage = e.toString().contains('already exists') 
                    ? 'Plate $selectedPlate already exists'
                    : 'Failed to add plate. It may already exist.';
                _showSnackBar(errorMessage, Colors.red);
              }
            }
          }
        }
      } else {
        if (mounted) {
          // Show dialog with option to manually enter plate or retry
          final action = await showDialog<String>(
            context: context,
            builder: (BuildContext dialogContext) => AlertDialog(
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.orange.shade700,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'No Plates Detected',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'No license plates were detected in the image.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'This could be due to:\n• Poor image quality\n• No license plates in view\n• Unusual plate format',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop('retry'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.blue.shade600,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: const Text(
                    'Try Again',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop('manual'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey.shade600,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: const Text(
                    'Enter Manually',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop('cancel'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey.shade600,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ],
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            ),
          );

          if (action == 'retry') {
            // Recursively call the camera function
            _useCamera();
          } else if (action == 'manual') {
            // Open the add plate dialog
            _addPlate();
          }
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Camera error. Please try again.', Colors.red);
      }
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  MaterialColor _getConfidenceColor(double confidence) {
    if (confidence >= 0.8) return Colors.green;
    if (confidence >= 0.6) return Colors.orange;
    if (confidence >= 0.4) return Colors.yellow;
    return Colors.red;
  }

  Color _getFormatColor(String format) {
    switch (format) {
      case 'Structured':
        return Colors.green.shade600;
      case 'Alphanumeric':
        return Colors.blue.shade600;
      case 'Numeric':
        return Colors.orange.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  Future<void> _showPlateDetails(PlateDetection plateDetection, BuildContext dialogContext) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext detailsContext) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _getConfidenceColor(plateDetection.confidence).shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.info_outline,
                color: _getConfidenceColor(plateDetection.confidence).shade700,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Plate Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _getConfidenceColor(plateDetection.confidence).shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _getConfidenceColor(plateDetection.confidence).shade200),
              ),
              child: Column(
                children: [
                  Text(
                    plateDetection.plateNumber,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: _getConfidenceColor(plateDetection.confidence).shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getConfidenceColor(plateDetection.confidence).shade100,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _getConfidenceColor(plateDetection.confidence).shade300),
                    ),
                    child: Text(
                      '${(plateDetection.confidence * 100).toInt()}% Confidence',
                      style: TextStyle(
                        color: _getConfidenceColor(plateDetection.confidence).shade700,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (plateDetection.imagePath != null) ...[
              const SizedBox(height: 16),
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(plateDetection.imagePath!),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey.shade200,
                        child: Icon(
                          Icons.image_not_supported,
                          color: Colors.grey.shade400,
                          size: 48,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            _buildDetailRow('Format', plateDetection.format, _getFormatColor(plateDetection.format)),
            _buildDetailRow('Length', '${plateDetection.plateNumber.length} characters', Colors.grey.shade600),
            _buildDetailRow('Pattern', _getPatternDescription(plateDetection.plateNumber), Colors.grey.shade600),
            const SizedBox(height: 16),
            Text(
              'Would you like to add this plate to your list?',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(detailsContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey.shade600,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 16),
            ),
          ),
          TextButton(
            onPressed: () => _editPlateNumber(plateDetection, detailsContext),
            style: TextButton.styleFrom(
              foregroundColor: Colors.blue.shade600,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Edit',
              style: TextStyle(fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(detailsContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _getConfidenceColor(plateDetection.confidence),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Add to List',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );

    if (confirmed == true) {
      try {
        final newPlate = LicensePlate(
          plateNumber: plateDetection.plateNumber,
          addedByUser: true,
          createdAt: DateTime.now(),
        );
        
        // Always add to local database first
        await _databaseHelper.insertPlate(newPlate);
        
        if (mounted) {
          // Update UI immediately with local data
          await _loadPlatesFromLocalDatabase();
          _onSearchChanged();
          _showSnackBar('Plate ${plateDetection.plateNumber} added successfully!', Colors.green);
          
          // Then sync to Supabase in background
          if (widget.supabaseInitialized && _supabaseService.isSupabaseReady) {
            _syncPlateToSupabaseInBackground(newPlate);
          }
        }
      } catch (e) {
        if (mounted) {
          final errorMessage = e.toString().contains('already exists') 
              ? 'Plate ${plateDetection.plateNumber} already exists'
              : 'Failed to add plate. It may already exist.';
          _showSnackBar(errorMessage, Colors.red);
        }
      }
      Navigator.of(dialogContext).pop(plateDetection.plateNumber);
    }
  }

  Widget _buildDetailRow(String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$label:',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: valueColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _getPatternDescription(String plate) {
    if (plate.contains(RegExp(r'[- ]'))) {
      return 'Structured with separators';
    } else if (plate.contains(RegExp(r'[A-Za-z]'))) {
      return 'Alphanumeric mix';
    } else if (plate.length >= 6) {
      return 'Long numeric sequence';
    } else {
      return 'Short numeric';
    }
  }

  Future<void> _editPlateNumber(PlateDetection plateDetection, BuildContext detailsContext) async {
    final TextEditingController editController = TextEditingController(text: plateDetection.plateNumber);
    
    final editedPlate = await showDialog<String>(
      context: context,
      builder: (BuildContext editContext) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.edit,
                color: Colors.blue.shade700,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Edit Plate Number',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Original: ${plateDetection.plateNumber}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: editController,
              keyboardType: TextInputType.text,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9- ]'))],
              decoration: InputDecoration(
                labelText: 'Corrected Plate Number',
                hintText: 'Enter the correct plate number',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.blue.shade400, width: 2),
                ),
              ),

              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(editContext).pop(null),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey.shade600,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final edited = editController.text.trim();
              if (edited.isNotEmpty) {
                Navigator.of(editContext).pop(edited);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Save',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );

    if (editedPlate != null) {
      try {
        final newPlate = LicensePlate(
          plateNumber: editedPlate,
          addedByUser: true,
          createdAt: DateTime.now(),
        );
        
        // Always add to local database first
        await _databaseHelper.insertPlate(newPlate);
        
        if (mounted) {
          // Update UI immediately with local data
          await _loadPlatesFromLocalDatabase();
          _onSearchChanged();
          _showSnackBar('Plate $editedPlate added successfully!', Colors.green);
          
          // Then sync to Supabase in background
          if (widget.supabaseInitialized && _supabaseService.isSupabaseReady) {
            _syncPlateToSupabaseInBackground(newPlate);
          }
        }
      } catch (e) {
        if (mounted) {
          final errorMessage = e.toString().contains('already exists') 
              ? 'Plate $editedPlate already exists'
              : 'Failed to add plate. It may already exist.';
          _showSnackBar(errorMessage, Colors.red);
        }
      }
      // Close the details dialog and return the edited plate
      Navigator.of(detailsContext).pop(true);
      Navigator.of(context).pop(editedPlate);
    }
  }

  void _onPlateTapped(LicensePlate plate) {
    _searchController.text = plate.plateNumber;
    _onSearchChanged();
  }

  Future<void> _showEnterPlateDialog() async {
    final TextEditingController inputController = TextEditingController(text: _searchController.text);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter plate number'),
        content: TextField(
          controller: inputController,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9-]'))],
          decoration: InputDecoration(
            hintText: 'Enter plate number',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(inputController.text.trim()),
            child: const Text('OK'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      _searchController.text = result;
      _onSearchChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppLogo(supabaseInitialized: widget.supabaseInitialized),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        actions: const [],
      ),
      body: Column(
        children: [
          // Supabase Status Banner
          if (!widget.supabaseInitialized)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                border: Border(
                  bottom: BorderSide(color: Colors.red.shade200),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Supabase Not Configured',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.red.shade700,
                          ),
                        ),
                        Text(
                          'Some features are disabled. Set up Supabase to unlock full functionality.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
                    // Search Section (single-row custom bar)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              height: 56,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  InkWell(
                    onTap: () {
                      _startSpeechRecognition();
                    },
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black,
                      ),
                      child: const Icon(
                        Icons.mic,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      keyboardType: const TextInputType.numberWithOptions(signed: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9-]'))],
                      enabled: widget.supabaseInitialized,
                      decoration: InputDecoration(
                        hintText: 'Enter plate number',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 16,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        isDense: true,
                      ),
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontSize: 16,
                      ),
                      onChanged: (value) {
                        _onSearchChanged();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Add Plate Button
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _addPlate,
                icon: Icon(
                  Icons.add_circle_outline,
                  size: 20,
                  color: Colors.white,
                ),
                label: Text(
                  'Add New License Plate',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  shadowColor: Colors.blue.shade200,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Suggestions List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _suggestions.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.directions_car_outlined,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No plates found',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add your first license plate using the button above.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade500,
                              ),
                              textAlign: TextAlign.center,
                            ),

                            // Show Supabase status only if not initialized
                            if (!widget.supabaseInitialized) ...[
                              const SizedBox(height: 24),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.orange.shade200),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'Running in Offline Mode',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Plates are stored locally. For cloud sync, configure Supabase.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.orange.shade600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                                         : ListView.builder(
                         padding: const EdgeInsets.symmetric(horizontal: 16),
                         itemCount: _suggestions.length + (_suggestions.length ~/ 6),
                         itemBuilder: (context, index) {
                           // Insert native ad after every 6 plates (at positions 6, 13, 20, etc.)
                           if (index > 0 && (index + 1) % 7 == 0) {
                             return const NativeAdListTile();
                           }
                           
                           // Calculate the actual plate index, accounting for ads
                           final int adsBefore = (index + 1) ~/ 7;
                           final int plateIndex = index - adsBefore;
                           
                           // Make sure we don't go out of bounds
                           if (plateIndex >= _suggestions.length) {
                             return const SizedBox.shrink();
                           }
                           
                           return PlateSuggestionItem(
                             plate: _suggestions[plateIndex],
                             onRemove: () => _removePlate(_suggestions[plateIndex]),
                             onTap: () => _onPlateTapped(_suggestions[plateIndex]),
                           );
                         },
                       ),
          ),

          // Banner ad under all plates
          const BannerAdWidget(),
        ],
      ),
      // FloatingActionButton removed per request
      floatingActionButton: null,
    );
  }

  Future<void> _startSpeechRecognition() async {
    try {
      final ok = await _speech.initialize();
      if (!ok) {
        _showSnackBar('Speech not available on this device', Colors.red);
        return;
      }

      // Default locales per app language request
      // he, en, ar, am, ru
      final locales = await _speech.getAvailableLocales();
      String locale = 'en-US';
      // Prefer Hebrew/Arabic/Amharic/Russian if present
      final preferred = <String>['he-IL', 'ar-IL', 'am-ET', 'ru-RU', 'en-US'];
      for (final p in preferred) {
        if (locales.any((l) => l.localeId == p)) { locale = p; break; }
      }

      final text = await _speech.listenOnce(localeId: locale);
      if (text == null || text.isEmpty) {
        _showSnackBar('Didn\'t catch that. Try again.', Colors.orange);
        return;
      }
      final numbers = _speech.extractNumbers(text);
      if (numbers.isEmpty) {
        _showSnackBar('No numbers detected. Please speak the digits.', Colors.orange);
        return;
      }
      _searchController.text = numbers;
      _onSearchChanged();
      _showSnackBar('Recognized: $numbers', Colors.green);
    } catch (e) {
      _showSnackBar('Speech recognition error: $e', Colors.red);
    }
  }

  // Placeholder method - can be expanded when speech recognition is enabled
  void _onSpeechRecognized(String text) {
    // Extract numbers from speech text
    final numbers = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (numbers.isNotEmpty) {
      _searchController.text = numbers;
      _onSearchChanged();
      _showSnackBar('Recognized: $numbers', Colors.green);
    } else {
      _showSnackBar('No numbers detected in speech', Colors.orange);
    }
  }
}

