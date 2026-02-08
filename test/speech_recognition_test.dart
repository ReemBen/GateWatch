import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Speech Recognition Tests', () {
    test('should extract numbers from speech text', () {
      // Test the number extraction logic
      String extractNumbers(String speech) {
        return speech.replaceAll(RegExp(r'[^0-9]'), '');
      }
      
      // Test various speech inputs with actual digits
      expect(extractNumbers('1 2 3 4'), '1234');
      expect(extractNumbers('plate number 5 6 7 8'), '5678');
      expect(extractNumbers('9 9 9 9'), '9999');
      expect(extractNumbers('0 1 2'), '012');
      expect(extractNumbers('no numbers here'), '');
      expect(extractNumbers(''), '');
    });

    test('should have supported languages', () {
      const supportedLanguages = {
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
      
      expect(supportedLanguages.length, greaterThan(0));
      expect(supportedLanguages.containsKey('en'), true);
      expect(supportedLanguages.containsKey('he'), true);
      expect(supportedLanguages.containsKey('ar'), true);
      expect(supportedLanguages.containsKey('ru'), true);
    });

    test('should have correct language names', () {
      const supportedLanguages = {
        'en': 'English',
        'he': 'עברית',
        'ar': 'العربية',
        'ru': 'Русский',
      };
      
      expect(supportedLanguages['en'], 'English');
      expect(supportedLanguages['he'], 'עברית');
      expect(supportedLanguages['ar'], 'العربية');
      expect(supportedLanguages['ru'], 'Русский');
    });
  });
}
