// Temporarily disabled due to package compatibility issues
// This file will be re-enabled when speech recognition packages are compatible

/*
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

class SpeechRecognitionService {
  static final SpeechRecognitionService _instance = SpeechRecognitionService._internal();
  factory SpeechRecognitionService() => _instance;
  SpeechRecognitionService._internal();

  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  
  bool _isInitialized = false;
  bool _isListening = false;
  String _lastWords = '';
  
  // Supported languages for speech recognition
  static const Map<String, String> supportedLanguages = {
    'en': 'English',
    'he': 'עברית', // Hebrew
    'ar': 'العربية', // Arabic
    'ru': 'Русский', // Russian
    'fr': 'Français', // French
    'de': 'Deutsch', // German
    'es': 'Español', // Spanish
    'it': 'Italiano', // Italian
    'pt': 'Português', // Portuguese
    'ja': '日本語', // Japanese
    'ko': '한국어', // Korean
    'zh': '中文', // Chinese
    'hi': 'हिन्दी', // Hindi
    'tr': 'Türkçe', // Turkish
    'pl': 'Polski', // Polish
    'nl': 'Nederlands', // Dutch
    'sv': 'Svenska', // Swedish
    'da': 'Dansk', // Danish
    'no': 'Norsk', // Norwegian
    'fi': 'Suomi', // Finnish
  };

  // Getter for current listening state
  bool get isListening => _isListening;
  
  // Getter for last recognized words
  String get lastWords => _lastWords;

  /// Initialize speech recognition service
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    try {
      _isInitialized = await _speechToText.initialize(
        onError: (error) => debugPrint('Speech recognition error: $error'),
        onStatus: (status) => debugPrint('Speech recognition status: $status'),
      );
      
      // Initialize TTS
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      
      return _isInitialized;
    } catch (e) {
      debugPrint('Failed to initialize speech recognition: $e');
      return false;
    }
  }

  /// Start listening for speech in the specified language
  Future<bool> startListening({required String languageCode}) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return false;
    }

    if (_isListening) return false;

    try {
      _lastWords = '';
      _isListening = true;
      
      await _speechToText.listen(
        onResult: (result) {
          _lastWords = result.recognizedWords;
          debugPrint('Recognized: $_lastWords');
        },
        localeId: languageCode,
        listenMode: ListenMode.confirmation,
        partialResults: false,
        onSoundLevelChange: (level) {
          // Handle sound level changes if needed
        },
      );
      
      return true;
    } catch (e) {
      debugPrint('Failed to start listening: $e');
      _isListening = false;
      return false;
    }
  }

  /// Stop listening for speech
  Future<void> stopListening() async {
    if (!_isListening) return;
    
    try {
      await _speechToText.stop();
      _isListening = false;
    } catch (e) {
      debugPrint('Failed to stop listening: $e');
      _isListening = false;
    }
  }

  /// Check if speech recognition is available
  bool get isAvailable => _speechToText.isAvailable;

  /// Get available locales
  Future<List<LocaleName>> getAvailableLocales() async {
    return await _speechToText.locales();
  }

  /// Extract numbers from recognized speech
  String extractNumbers(String speech) {
    // Remove all non-digit characters and return only numbers
    return speech.replaceAll(RegExp(r'[^0-9]'), '');
  }

  /// Speak text in the specified language
  Future<void> speak(String text, {String? languageCode}) async {
    try {
      if (languageCode != null) {
        await _flutterTts.setLanguage(languageCode);
      }
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('Failed to speak text: $e');
    }
  }

  /// Stop speaking
  Future<void> stopSpeaking() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      debugPrint('Failed to stop speaking: $e');
    }
  }

  /// Dispose resources
  void dispose() {
    _speechToText.cancel();
    _flutterTts.stop();
  }
}
*/

import 'dart:async';
import 'package:flutter/foundation.dart';

class LocaleName {
  final String localeId;
  final String name;
  const LocaleName(this.localeId, this.name);
}

class SpeechRecognitionService {
  static final SpeechRecognitionService _instance = SpeechRecognitionService._internal();
  factory SpeechRecognitionService() => _instance;
  SpeechRecognitionService._internal();

  // Stubbed implementation – no plugin dependency

  bool _isInitialized = false;
  bool _isListening = false;
  String _lastWords = '';

  static const Map<String, String> supportedLanguages = {
    'en': 'English',
    'he': 'עברית',
    'ar': 'العربية',
    'ru': 'Русский',
    'am': 'አማርኛ',
  };

  bool get isListening => _isListening;
  String get lastWords => _lastWords;
  bool get isAvailable => true;

  Future<bool> initialize() async {
    if (_isInitialized) return true;
    try {
      _isInitialized = true;
      return true;
    } catch (e) {
      debugPrint('Speech init failed: $e');
      return false;
    }
  }

  Future<bool> startListening({required String localeId}) async {
    if (!_isInitialized) {
      final ok = await initialize();
      if (!ok) return false;
    }
    if (_isListening) return false;
    try {
      _lastWords = '';
      _isListening = true;
      // No-op in stub
      return true;
    } catch (e) {
      debugPrint('Start listen failed: $e');
      _isListening = false;
      return false;
    }
  }

  Future<void> stopListening() async {
    try {} catch (_) {}
    _isListening = false;
  }

  Future<List<LocaleName>> getAvailableLocales() async {
    return const [
      LocaleName('en-US', 'English (US)'),
      LocaleName('he-IL', 'Hebrew (Israel)'),
      LocaleName('ar-IL', 'Arabic (Israel)'),
      LocaleName('am-ET', 'Amharic (Ethiopia)'),
      LocaleName('ru-RU', 'Russian (Russia)'),
    ];
  }

  Future<String?> listenOnce({required String localeId, Duration timeout = const Duration(seconds: 6)}) async {
    final initialized = await initialize();
    if (!initialized) return null;

    final completer = Completer<String?>();
    String interim = '';
    Timer? timer;
    try {
      // Stub: No actual listening; return null after timeout
      _isListening = true;

      timer = Timer(timeout, () async {
        if (!completer.isCompleted) completer.complete(null);
        await stopListening();
      });

      final text = await completer.future;
      await stopListening();
      timer.cancel();
      return text;
    } catch (e) {
      debugPrint('listenOnce failed: $e');
      await stopListening();
      timer?.cancel();
      return null;
    }
  }

  String extractNumbers(String input) {
    if (input.isEmpty) return '';
    var text = input.toLowerCase();

    final Map<String, String> wordToDigit = {
      'zero': '0', 'oh': '0', 'o': '0', 'one': '1', 'two': '2', 'three': '3', 'four': '4', 'for': '4', 'five': '5', 'six': '6', 'seven': '7', 'eight': '8', 'nine': '9',
      'אפס': '0', 'אפסים': '0', 'אחד': '1', 'שתים': '2', 'שניים': '2', 'שתיים': '2', 'שלוש': '3', 'ארבע': '4', 'חמש': '5', 'שש': '6', 'שבע': '7', 'שמונה': '8', 'תשע': '9',
      'صفر': '0', 'واحد': '1', 'اثنان': '2', 'اتنين': '2', 'إثنان': '2', 'اثنين': '2', 'ثلاثة': '3', 'اربعة': '4', 'أربعة': '4', 'خمسة': '5', 'ستة': '6', 'سبعة': '7', 'ثمانية': '8', 'تسعة': '9',
      'ноль': '0', 'один': '1', 'два': '2', 'три': '3', 'четыре': '4', 'пять': '5', 'шесть': '6', 'семь': '7', 'восемь': '8', 'девять': '9',
      'ዜሮ': '0', 'አንድ': '1', 'ሁለት': '2', 'ሶስት': '3', 'አራት': '4', 'አምስት': '5', 'ስድስት': '6', 'ሰባት': '7', 'ስምንት': '8', 'ዘጠኝ': '9',
    };

    for (final entry in wordToDigit.entries) {
      final pattern = RegExp('(?<![\\u0590-\\u05FF\\u0600-\\u06FF\\u1200-\\u137F\\u0400-\\u04FFA-Za-z0-9])${RegExp.escape(entry.key)}(?![\\u0590-\\u05FF\\u0600-\\u06FF\\u1200-\\u137F\\u0400-\\u04FFA-Za-z0-9])');
      text = text.replaceAll(pattern, entry.value);
    }

    text = text
        .replaceAllMapped(RegExp('[\\u0660-\\u0669]'), (match) {
          final code = match.group(0)!.codeUnitAt(0) - 0x0660;
          return code.toString();
        })
        .replaceAllMapped(RegExp('[\\u06F0-\\u06F9]'), (match) {
          final code = match.group(0)!.codeUnitAt(0) - 0x06F0;
          return code.toString();
        });

    return text.replaceAll(RegExp(r'[^0-9]'), '');
  }

  void dispose() {
    // No resources in stub
  }
}
