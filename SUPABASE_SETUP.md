# Supabase Setup Instructions

This document explains how to set up Supabase for the License Plate Checker app.

## 1. Create a Supabase Project

1. Go to [https://supabase.com/](https://supabase.com/)
2. Sign up or log in to your account
3. Click "New Project"
4. Choose your organization
5. Enter project details:
   - **Name**: `license-plate-checker` (or your preferred name)
   - **Database Password**: Choose a strong password
   - **Region**: Select the region closest to your users
6. Click "Create new project"

## 2. Get Your Project Credentials

1. In your Supabase dashboard, go to **Settings** > **API**
2. Copy the following values:
   - **Project URL** (e.g., `https://your-project.supabase.co`)
   - **anon public** key (starts with `eyJ...`)

## 3. Update App Configuration

1. Open `lib/supabase_options.dart`
2. Replace the placeholder values with your actual credentials:

```dart
class SupabaseOptions {
  static const String supabaseUrl = 'https://your-project.supabase.co';
  static const String supabaseAnonKey = 'eyJ...'; // Your actual anon key
}
```

## 4. Set Up the Database

1. In your Supabase dashboard, go to **SQL Editor**
2. Copy the contents of `supabase_setup.sql`
3. Paste it into the SQL Editor
4. Click "Run" to execute the script

This will create:
- The `license_plates` table
- Necessary indexes for performance
- Row Level Security policies
- Sample data

## 5. Test the Setup

1. Run your Flutter app: `flutter run`
2. The app should now connect to Supabase
3. You should see "Supabase initialized successfully" in the console
4. Try adding a license plate to test the connection

## 6. Optional: Authentication Setup

If you want to add user authentication later:

1. In Supabase dashboard, go to **Authentication** > **Settings**
2. Configure your preferred authentication providers
3. Update the app to use Supabase Auth

## Troubleshooting

### "Supabase Not Configured" Error
- Make sure you've updated `lib/supabase_options.dart` with your actual credentials
- Check that your Supabase project is active
- Verify the URL and anon key are correct

### Database Connection Issues
- Ensure the `license_plates` table was created successfully
- Check that the RLS policies are set up correctly
- Verify your project is not paused (free tier has usage limits)

### App Crashes on Startup
- Check the console logs for specific error messages
- Ensure you've run `flutter pub get` after updating dependencies
- Try running `flutter clean` and `flutter pub get`

## Security Notes

The current setup allows public read/write access to the license plates table. For production use, consider:

1. Implementing proper user authentication
2. Setting up more restrictive RLS policies
3. Adding data validation and sanitization
4. Implementing rate limiting

## Support

- [Supabase Documentation](https://supabase.com/docs)
- [Flutter Supabase Package](https://pub.dev/packages/supabase_flutter)
- [Supabase Community](https://github.com/supabase/supabase/discussions)

