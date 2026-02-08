# License Plate Checker

A cross-platform mobile app for checking license plates against a local database with advanced features including OCR scanning and speech recognition.

## Features

- **License Plate Database**: Store and manage license plate numbers locally
- **OCR Scanning**: Use your camera to scan and recognize license plates
- **Speech Recognition**: Speak license plate numbers in multiple languages
- **Multi-language Support**: Supports 20+ languages including Hebrew, English, Arabic, and Russian
- **Search Functionality**: Quick search through your saved plates
- **Cross-platform**: Works on Android, iOS, and web

## Speech Recognition Feature

The app now includes advanced speech recognition capabilities that allow you to speak license plate numbers instead of typing them.

### Supported Languages

The speech recognition feature supports the following languages:

- 🇺🇸 English (en)
- 🇮🇱 Hebrew (he) - עברית
- 🇸🇦 Arabic (ar) - العربية
- 🇷🇺 Russian (ru) - Русский
- 🇫🇷 French (fr) - Français
- 🇩🇪 German (de) - Deutsch
- 🇪🇸 Spanish (es) - Español
- 🇮🇹 Italian (it) - Italiano
- 🇵🇹 Portuguese (pt) - Português
- 🇯🇵 Japanese (ja) - 日本語
- 🇰🇷 Korean (ko) - 한국어
- 🇨🇳 Chinese (zh) - 中文
- 🇮🇳 Hindi (hi) - हिन्दी
- 🇹🇷 Turkish (tr) - Türkçe
- 🇵🇱 Polish (pl) - Polski
- 🇳🇱 Dutch (nl) - Nederlands
- 🇸🇪 Swedish (sv) - Svenska
- 🇩🇰 Danish (da) - Dansk
- 🇳🇴 Norwegian (no) - Norsk
- 🇫🇮 Finnish (fi) - Suomi

### How to Use Speech Recognition

1. **Tap the microphone button** next to the search bar
2. **Speak the license plate number** clearly in your preferred language
3. **Tap the microphone again** to stop recording
4. **Confirm the recognized number** in the dialog that appears
5. **The number will be automatically entered** into the search field

### Language Selection

- **Quick change**: Long press the microphone button to open language selection
- **Visual indicator**: The current language is shown as a flag icon on the microphone button
- **Search languages**: Use the search bar in the language selection dialog to find your language quickly

### Tips for Better Recognition

- Speak clearly and at a normal pace
- Ensure you're in a quiet environment
- Say the numbers one by one if needed
- The app automatically extracts only the numbers from your speech

## Getting Started

### Prerequisites

- Flutter SDK (>=3.0.0)
- Android Studio / Xcode (for mobile development)
- A device with microphone access

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd license_plate_checker
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

### Permissions

The app requires the following permissions:
- **Camera**: For scanning license plates
- **Microphone**: For speech recognition
- **Storage**: For saving images and database

## Dependencies

- `speech_to_text`: For speech recognition functionality
- `flutter_tts`: For text-to-speech (future enhancements)
- `camera`: For capturing images
- `google_mlkit_text_recognition`: For OCR text recognition
- `sqflite`: For local database storage
- `permission_handler`: For managing app permissions

## Architecture

The app follows a clean architecture pattern with:
- **Services**: Speech recognition, OCR, and database services
- **Widgets**: Reusable UI components
- **Screens**: Main app screens and dialogs
- **Database**: Local SQLite database for storing license plates

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

If you encounter any issues or have questions about the speech recognition feature, please:
1. Check that your device supports speech recognition
2. Ensure microphone permissions are granted
3. Try speaking in a quieter environment
4. Verify your language is supported

## Future Enhancements

- Voice feedback for recognized numbers
- Offline speech recognition
- Custom language training
- Batch processing of multiple plates
- Cloud synchronization

