import 'package:flutter/material.dart';
import 'package:license_plate_checker/screens/home_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_options.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase first
  bool supabaseInitialized = false;
  try {
    await Supabase.initialize(
      url: SupabaseOptions.supabaseUrl,
      anonKey: SupabaseOptions.supabaseAnonKey,
    );
    print('Supabase initialized successfully');
    supabaseInitialized = true;
  } catch (e) {
    print('Error initializing Supabase: $e');
    print('This might be due to missing Supabase configuration');
    print('The app will run without Supabase functionality');
    print('');
    print('To set up Supabase:');
    print('1. Go to https://supabase.com/');
    print('2. Create a new project or select existing one');
    print('3. Get your project URL and anon key from Settings > API');
    print('4. Update lib/supabase_options.dart with your credentials');
    print('5. Create the license_plates table in your Supabase database');
    print('6. Restart the app');
    print('');
    // Continue without Supabase - the app will still work with local database
  }
  
  runApp(LicensePlateCheckerApp(supabaseInitialized: supabaseInitialized));

  // Initialize Google Mobile Ads SDK
  await MobileAds.instance.initialize();
  
  if (!supabaseInitialized) {
    print('');
    print('🚨 SUPABASE NOT CONFIGURED 🚨');
    print('The app is running in offline mode. To enable full functionality:');
    print('1. Set up a Supabase project at https://supabase.com/');
    print('2. Update lib/supabase_options.dart with your credentials');
    print('3. Create the license_plates table in your database');
    print('4. Restart the app');
    print('');
  }
}

class LicensePlateCheckerApp extends StatelessWidget {
  final bool supabaseInitialized;
  
  const LicensePlateCheckerApp({super.key, required this.supabaseInitialized});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'License Plate Checker',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.grey,
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          shadowColor: Colors.transparent,
        ),
        scaffoldBackgroundColor: Colors.grey.shade50,
      ),
      home: HomeScreen(supabaseInitialized: supabaseInitialized),
      debugShowCheckedModeBanner: false,
    );
  }
}

