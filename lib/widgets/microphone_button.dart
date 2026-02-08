import 'package:flutter/material.dart';
import 'package:license_plate_checker/services/speech_recognition_service.dart';
import 'package:license_plate_checker/widgets/language_selection_dialog.dart';

class MicrophoneButton extends StatefulWidget {
  final Function(String) onNumberRecognized;
  final String? currentLanguage;

  const MicrophoneButton({
    super.key,
    required this.onNumberRecognized,
    this.currentLanguage,
  });

  @override
  State<MicrophoneButton> createState() => _MicrophoneButtonState();
}

class _MicrophoneButtonState extends State<MicrophoneButton>
    with TickerProviderStateMixin {
  final SpeechRecognitionService _speechService = SpeechRecognitionService();
  
  late AnimationController _pulseController;
  late AnimationController _rippleController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rippleAnimation;
  
  bool _isListening = false;
  bool _isInitialized = false;
  String _currentLanguage = 'en';
  String _recognizedText = '';
  String _extractedNumbers = '';

  @override
  void initState() {
    super.initState();
    _currentLanguage = widget.currentLanguage ?? 'en';
    
    // Initialize animations
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    
    _rippleController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    
    _rippleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _rippleController,
      curve: Curves.easeOut,
    ));
    
    _initializeSpeechService();
  }

  Future<void> _initializeSpeechService() async {
    final initialized = await _speechService.initialize();
    if (mounted) {
      setState(() {
        _isInitialized = initialized;
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rippleController.dispose();
    _speechService.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (!_isInitialized) {
      _showInitializationError();
      return;
    }

    if (_isListening) {
      await _stopListening();
    } else {
      await _startListening();
    }
  }

  Future<void> _startListening() async {
    setState(() {
      _isListening = true;
      _recognizedText = '';
      _extractedNumbers = '';
    });

    _pulseController.repeat(reverse: true);
    _rippleController.repeat();

    final success = await _speechService.startListening(
      languageCode: _currentLanguage,
    );

    if (!success && mounted) {
      setState(() {
        _isListening = false;
      });
      _pulseController.stop();
      _rippleController.stop();
      _showError('Failed to start listening. Please try again.');
    }
  }

  Future<void> _stopListening() async {
    await _speechService.stopListening();
    
    setState(() {
      _isListening = false;
    });

    _pulseController.stop();
    _rippleController.stop();

    // Get the recognized text and extract numbers
    final recognizedText = _speechService.lastWords;
    final extractedNumbers = _speechService.extractNumbers(recognizedText);

    if (recognizedText.isNotEmpty) {
      setState(() {
        _recognizedText = recognizedText;
        _extractedNumbers = extractedNumbers;
      });

      if (extractedNumbers.isNotEmpty) {
        // Show confirmation dialog
        _showConfirmationDialog(recognizedText, extractedNumbers);
      } else {
        _showError('No numbers detected. Please try speaking the plate number clearly.');
      }
    } else {
      _showError('No speech detected. Please try again.');
    }
  }

  Future<void> _showConfirmationDialog(String recognizedText, String extractedNumbers) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.mic,
                color: Colors.blue.shade700,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Number Recognized',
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
              'Recognized speech:',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                recognizedText,
                style: const TextStyle(
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Extracted numbers:',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade300),
              ),
              child: Text(
                extractedNumbers,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Is this correct?',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No, try again'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, use this'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      widget.onNumberRecognized(extractedNumbers);
    }
  }

  Future<void> _showLanguageSelection() async {
    final selectedLanguage = await showDialog<String>(
      context: context,
      builder: (context) => LanguageSelectionDialog(
        currentLanguage: _currentLanguage,
        onLanguageSelected: (language) {
          setState(() {
            _currentLanguage = language;
          });
        },
      ),
    );

    if (selectedLanguage != null) {
      setState(() {
        _currentLanguage = selectedLanguage;
      });
    }
  }

  void _showInitializationError() {
    _showError('Speech recognition is not available on this device.');
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Blue circle background when activated
        if (_isListening)
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.blue.withOpacity(0.2),
              border: Border.all(
                color: Colors.blue.withOpacity(0.5),
                width: 2,
              ),
            ),
          ),

        // Ripple effect
        if (_isListening)
          AnimatedBuilder(
            animation: _rippleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (_rippleAnimation.value * 0.5),
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.blue.withOpacity(0.3 - (_rippleAnimation.value * 0.3)),
                  ),
                ),
              );
            },
          ),

        // Main microphone button
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _isListening ? _pulseAnimation.value : 1.0,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isListening ? Colors.blue : Colors.grey.shade600,
                  boxShadow: [
                    BoxShadow(
                      color: (_isListening ? Colors.blue : Colors.grey).withOpacity(0.3),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _toggleListening,
                    onLongPress: _showLanguageSelection,
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isListening ? Icons.stop : Icons.mic,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),

        // Language indicator
        Positioned(
          top: -5,
          right: -5,
          child: GestureDetector(
            onTap: _showLanguageSelection,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: Text(
                _getLanguageFlag(_currentLanguage),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _getLanguageFlag(String languageCode) {
    switch (languageCode) {
      case 'en':
        return '🇺🇸';
      case 'he':
        return '🇮🇱';
      case 'ar':
        return '🇸🇦';
      case 'ru':
        return '🇷🇺';
      case 'fr':
        return '🇫🇷';
      case 'de':
        return '🇩🇪';
      case 'es':
        return '🇪🇸';
      case 'it':
        return '🇮🇹';
      case 'pt':
        return '🇵🇹';
      case 'ja':
        return '🇯🇵';
      case 'ko':
        return '🇰🇷';
      case 'zh':
        return '🇨🇳';
      case 'hi':
        return '🇮🇳';
      case 'tr':
        return '🇹🇷';
      case 'pl':
        return '🇵🇱';
      case 'nl':
        return '🇳🇱';
      case 'sv':
        return '🇸🇪';
      case 'da':
        return '🇩🇰';
      case 'no':
        return '🇳🇴';
      case 'fi':
        return '🇫🇮';
      default:
        return '🌐';
    }
  }
}
