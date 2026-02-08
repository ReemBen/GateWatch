import 'package:flutter/material.dart';
import 'package:license_plate_checker/services/speech_recognition_service.dart';

class LanguageSelectionDialog extends StatefulWidget {
  final String? currentLanguage;
  final Function(String) onLanguageSelected;

  const LanguageSelectionDialog({
    super.key,
    this.currentLanguage,
    required this.onLanguageSelected,
  });

  @override
  State<LanguageSelectionDialog> createState() => _LanguageSelectionDialogState();
}

class _LanguageSelectionDialogState extends State<LanguageSelectionDialog> {
  String? _selectedLanguage;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedLanguage = widget.currentLanguage ?? 'en';
  }

  List<MapEntry<String, String>> get _filteredLanguages {
    final languages = SpeechRecognitionService.supportedLanguages.entries.toList();
    if (_searchQuery.isEmpty) {
      return languages;
    }
    return languages.where((entry) {
      final query = _searchQuery.toLowerCase();
      return entry.key.toLowerCase().contains(query) ||
             entry.value.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 400,
          maxHeight: 600,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.language,
                      color: Colors.blue.shade700,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Language',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Choose your preferred language for speech recognition',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search languages...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
            ),

            // Language list
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _filteredLanguages.length,
                itemBuilder: (context, index) {
                  final entry = _filteredLanguages[index];
                  final isSelected = _selectedLanguage == entry.key;
                  
                  return ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.blue.shade100 : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          _getLanguageFlag(entry.key),
                          style: TextStyle(
                            fontSize: 20,
                            color: isSelected ? Colors.blue.shade700 : Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      entry.value,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.blue.shade700 : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      entry.key.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected ? Colors.blue.shade600 : Colors.grey.shade600,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(
                            Icons.check_circle,
                            color: Colors.blue.shade600,
                          )
                        : null,
                    onTap: () {
                      setState(() {
                        _selectedLanguage = entry.key;
                      });
                    },
                    tileColor: isSelected ? Colors.blue.shade50 : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                },
              ),
            ),

            // Action buttons
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _selectedLanguage != null
                          ? () {
                              widget.onLanguageSelected(_selectedLanguage!);
                              Navigator.of(context).pop();
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Select',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getLanguageFlag(String languageCode) {
    // Return flag emojis for different languages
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
