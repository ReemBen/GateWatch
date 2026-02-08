import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class PlateDetection {
  final String plateNumber;
  final double confidence;
  final String format;
  final String? imagePath;

  PlateDetection({
    required this.plateNumber,
    required this.confidence,
    required this.format,
    this.imagePath,
  });
}

class OCRService {
  final TextRecognizer _textRecognizer = TextRecognizer();
  final ImagePicker _imagePicker = ImagePicker();

  Future<List<PlateDetection>> recognizeLicensePlates() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 80,
      );

      if (image == null) return [];

      final File imageFile = File(image.path);
      final InputImage inputImage = InputImage.fromFile(imageFile);
      
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      
      // Extract potential license plate numbers from recognized text
      Set<String> potentialPlates = {};
      
      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) {
          String lineText = line.text.trim();
          
          // Extract potential plate numbers from each line
          List<String> platesInLine = _extractPotentialPlates(lineText);
          potentialPlates.addAll(platesInLine);
          
          // Also check individual elements for numbers
          for (TextElement element in line.elements) {
            String elementText = element.text.trim();
            List<String> platesInElement = _extractPotentialPlates(elementText);
            potentialPlates.addAll(platesInElement);
          }
        }
      }

      // Clean up
      _textRecognizer.close();
      
      // Filter out empty strings and apply additional filtering
      List<String> filteredPlates = potentialPlates
          .where((plate) => 
              plate.isNotEmpty && 
              plate.length >= 3 && // Minimum 3 characters
              !_isLikelyNoise(plate)) // Filter out likely noise
          .toList();
      
      // Keep only Israeli-format plate candidates
      filteredPlates = filteredPlates
          .where((plate) => _isIsraeliPlate(plate))
          .map((plate) => _formatIsraeliPlate(plate) ?? plate)
          .toSet()
          .toList();

      // If we have plates, create PlateDetection objects and sort them by relevance
      if (filteredPlates.isNotEmpty) {
        filteredPlates.sort((a, b) => _comparePlateRelevance(a, b));
        
        List<PlateDetection> plateDetections = [];
        for (String plate in filteredPlates) {
          double confidence = _calculateConfidence(plate) + (_isIsraeliPlate(plate) ? 0.2 : 0.0);
          confidence = confidence.clamp(0.0, 1.0);
          String format = 'Israel';
          
          plateDetections.add(PlateDetection(
            plateNumber: plate,
            confidence: confidence,
            format: format,
            imagePath: image.path,
          ));
        }
        
        return plateDetections;
      }
      
      return [];
    } catch (e) {
      _textRecognizer.close();
      return [];
    }
  }

  List<String> _extractPotentialPlates(String text) {
    List<String> plates = [];
    
    // Remove common non-plate characters but keep hyphens, spaces, and letters
    String cleanedText = text.replaceAll(RegExp(r'[^\w\s\-]'), '');
    
    // Split by spaces and hyphens to get potential plate segments
    List<String> segments = cleanedText.split(RegExp(r'[\s\-]+'));
    
    for (String segment in segments) {
      // Extract only numbers from each segment
      String numbers = segment.replaceAll(RegExp(r'[^0-9]'), '');
      
      if (numbers.isNotEmpty) {
        // Add the original segment if it contains numbers
        if (segment.contains(RegExp(r'[0-9]'))) {
          plates.add(segment);
        }
        // Also add just the numbers
        if (numbers.length >= 3) { // Minimum 3 digits
          plates.add(numbers);
        }
      }
    }
    
    // Look for various license plate patterns
    
    // Pattern 1: XXX-XXX-XX (like 123-456-78)
    RegExp platePattern1 = RegExp(r'\b\d{1,4}[- ]?\d{1,4}[- ]?\d{1,4}\b');
    Iterable<RegExpMatch> matches1 = platePattern1.allMatches(cleanedText);
    
    for (RegExpMatch match in matches1) {
      String matchText = match.group(0)!;
      if (matchText.length >= 5) { // Minimum 5 characters for a plate pattern
        plates.add(matchText);
      }
    }
    
    // Pattern 2: XXXX-XXXX (like 1234-5678)
    RegExp platePattern2 = RegExp(r'\b\d{3,5}[- ]?\d{3,5}\b');
    Iterable<RegExpMatch> matches2 = platePattern2.allMatches(cleanedText);
    
    for (RegExpMatch match in matches2) {
      String matchText = match.group(0)!;
      if (matchText.length >= 6) { // Minimum 6 characters for this pattern
        plates.add(matchText);
      }
    }
    
    // Pattern 3: XXXXXXXX (like 12345678 - continuous numbers)
    RegExp platePattern3 = RegExp(r'\b\d{6,10}\b');
    Iterable<RegExpMatch> matches3 = platePattern3.allMatches(cleanedText);
    
    for (RegExpMatch match in matches3) {
      String matchText = match.group(0)!;
      plates.add(matchText);
    }
    
    // Pattern 4: Mixed alphanumeric (like ABC123 or 123ABC)
    RegExp platePattern4 = RegExp(r'\b[A-Za-z]{1,3}\d{1,4}\b|\b\d{1,4}[A-Za-z]{1,3}\b');
    Iterable<RegExpMatch> matches4 = platePattern4.allMatches(cleanedText);
    
    for (RegExpMatch match in matches4) {
      String matchText = match.group(0)!;
      if (matchText.length >= 4) { // Minimum 4 characters for mixed pattern
        plates.add(matchText);
      }
    }
    
    // Remove duplicates and sort by relevance
    Set<String> uniquePlates = plates.toSet();
    List<String> sortedPlates = uniquePlates.toList();
    
    // Sort by priority: longer plates first, then by pattern complexity
    sortedPlates.sort((a, b) {
      // First priority: length (longer is better)
      int lengthComparison = b.length.compareTo(a.length);
      if (lengthComparison != 0) return lengthComparison;
      
      // Second priority: contains hyphens/spaces (more structured)
      bool aHasSeparators = a.contains(RegExp(r'[- ]'));
      bool bHasSeparators = b.contains(RegExp(r'[- ]'));
      if (aHasSeparators != bHasSeparators) {
        return aHasSeparators ? -1 : 1;
      }
      
      // Third priority: contains letters (more likely to be a real plate)
      bool aHasLetters = a.contains(RegExp(r'[A-Za-z]'));
      bool bHasLetters = b.contains(RegExp(r'[A-Za-z]'));
      if (aHasLetters != bHasLetters) {
        return aHasLetters ? -1 : 1;
      }
      
      return 0;
    });
    
    return sortedPlates;
  }

  bool _isLikelyNoise(String plate) {
    // Filter out very short numbers that are likely noise
    if (plate.length < 3) return true;
    
    // Filter out numbers that are all the same digit (like 111, 2222)
    if (plate.replaceAll(RegExp(r'[^0-9]'), '').length > 0) {
      String numbers = plate.replaceAll(RegExp(r'[^0-9]'), '');
      if (numbers.length >= 3 && numbers.split('').every((char) => char == numbers[0])) {
        return true;
      }
    }
    
    // Filter out very long continuous numbers (likely not a plate)
    if (plate.length > 12) return true;
    
    return false;
  }

  int _comparePlateRelevance(String a, String b) {
    // First priority: length (longer is better, but not too long)
    int aLength = a.length;
    int bLength = b.length;
    
    // Prefer plates between 5-10 characters
    int aScore = _getLengthScore(aLength);
    int bScore = _getLengthScore(bLength);
    
    if (aScore != bScore) return bScore.compareTo(aScore);
    
    // Second priority: contains hyphens/spaces (more structured)
    bool aHasSeparators = a.contains(RegExp(r'[- ]'));
    bool bHasSeparators = b.contains(RegExp(r'[- ]'));
    if (aHasSeparators != bHasSeparators) {
      return aHasSeparators ? -1 : 1;
    }
    
    // Third priority: contains letters (more likely to be a real plate)
    bool aHasLetters = a.contains(RegExp(r'[A-Za-z]'));
    bool bHasLetters = b.contains(RegExp(r'[A-Za-z]'));
    if (aHasLetters != bHasLetters) {
      return aHasLetters ? -1 : 1;
    }
    
    // Fourth priority: original length (shorter is better if all else is equal)
    return aLength.compareTo(bLength);
  }

  int _getLengthScore(int length) {
    if (length >= 5 && length <= 10) return 10; // Ideal length
    if (length >= 3 && length <= 12) return 5;  // Acceptable length
    if (length < 3) return 0;                   // Too short
    return 1;                                   // Too long
  }

  double _calculateConfidence(String plate) {
    double confidence = 0.0;
    
    // Length confidence (0-40 points)
    int length = plate.length;
    if (length >= 5 && length <= 10) {
      confidence += 40.0; // Ideal length
    } else if (length >= 3 && length <= 12) {
      confidence += 25.0; // Acceptable length
    } else if (length < 3) {
      confidence += 5.0;  // Too short
    } else {
      confidence += 10.0; // Too long
    }
    
    // Format confidence (0-30 points)
    if (plate.contains(RegExp(r'[- ]'))) {
      confidence += 30.0; // Structured format
    } else if (plate.contains(RegExp(r'[A-Za-z]'))) {
      confidence += 25.0; // Alphanumeric
    } else {
      confidence += 20.0; // Numeric only
    }
    
    // Pattern confidence (0-30 points)
    if (_matchesCommonPlatePattern(plate)) {
      confidence += 30.0;
    } else if (plate.length >= 6) {
      confidence += 20.0;
    } else {
      confidence += 10.0;
    }
    
    return (confidence / 100.0).clamp(0.0, 1.0);
  }

  String _getPlateFormat(String plate) {
    if (plate.contains(RegExp(r'[- ]'))) {
      return 'Structured';
    } else if (plate.contains(RegExp(r'[A-Za-z]'))) {
      return 'Alphanumeric';
    } else {
      return 'Numeric';
    }
  }

  bool _matchesCommonPlatePattern(String plate) {
    // Focus on Israeli plate patterns (7 or 8 digits, optional separators)
    return _isIsraeliPlate(plate);
  }

  void dispose() {
    _textRecognizer.close();
  }

  // Israeli plate validation and formatting
  bool _isIsraeliPlate(String input) {
    final String digitsOnly = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return false;

    // Israel current formats: 7 or 8 digits, commonly written as
    // 7-digit: 12-345-67 or 123-4567 (legacy)
    // 8-digit: 123-45-678 or 1234-5678 (current)
    if (!(digitsOnly.length == 7 || digitsOnly.length == 8)) return false;

    // If separators exist, validate their positions
    final String normalized = input.trim();
    if (normalized.contains(RegExp(r'[- ]'))) {
      final RegExp sevenSep = RegExp(r'^\d{2}[- ]\d{3}[- ]\d{2}$');
      final RegExp eightSep = RegExp(r'^\d{3}[- ]\d{2}[- ]\d{3}$');
      final RegExp fourFour = RegExp(r'^\d{4}[- ]\d{4}$');
      final RegExp threeFour = RegExp(r'^\d{3}[- ]\d{4}$');
      // Accept common ways plates are printed
      if (sevenSep.hasMatch(normalized)) return true;
      if (eightSep.hasMatch(normalized)) return true;
      if (fourFour.hasMatch(normalized) && digitsOnly.length == 8) return true;
      if (threeFour.hasMatch(normalized) && (digitsOnly.length == 7 || digitsOnly.length == 8)) return true;
      return false;
    }

    // No separators: only 7 or 8 digits allowed
    return RegExp(r'^\d{7,8}$').hasMatch(digitsOnly);
  }

  String? _formatIsraeliPlate(String input) {
    final String digitsOnly = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length == 7) {
      // 12-345-67
      return '${digitsOnly.substring(0, 2)}-${digitsOnly.substring(2, 5)}-${digitsOnly.substring(5, 7)}';
    } else if (digitsOnly.length == 8) {
      // 123-45-678
      return '${digitsOnly.substring(0, 3)}-${digitsOnly.substring(3, 5)}-${digitsOnly.substring(5, 8)}';
    }
    return null;
  }
}

