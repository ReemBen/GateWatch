# App Icon Setup

To set up your app icon:

1. **Save your logo as `app_icon.png`** in this directory
2. **Recommended specifications:**
   - Format: PNG with transparency
   - Size: 1024x1024 pixels (minimum)
   - Background: Transparent or solid color
   - File name: Must be exactly `app_icon.png`

3. **After placing your icon file, run:**
   ```bash
   flutter pub get
   flutter pub run flutter_launcher_icons:main
   ```

This will automatically generate all the required icon sizes for:
- Android (mipmap folders)
- iOS (AppIcon.appiconset)
- Web (favicon and PWA icons)
- Windows (executable icon)
- macOS (app bundle icon)

**Note:** The icon should be square and centered, as it will be automatically cropped to different sizes and shapes for each platform.
