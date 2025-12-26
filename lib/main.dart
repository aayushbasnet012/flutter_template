import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'services/notification_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  // On web, the .env file needs to be accessible as an asset
  try {
    if (kIsWeb) {
      // On web, try loading from assets (the file should be in assets folder)
      // If not found, we'll continue and let Firebase/Google AI handle missing values
      try {
        await dotenv.load(fileName: 'assets/.env');
        print('[Main] Environment variables loaded from assets/.env');
      } catch (e) {
        // Try alternative path
        try {
          await dotenv.load(fileName: '.env');
          print('[Main] Environment variables loaded from .env');
        } catch (e2) {
          print('[Main] Warning: Could not load .env file on web: $e');
          print('[Main] For web, you may need to:');
          print('[Main] 1. Copy .env to web/.env, or');
          print('[Main] 2. Set environment variables in web/index.html, or');
          print('[Main] 3. Hardcode values in firebase_options.dart for web');
          // Continue - Firebase options will use empty strings if env vars are missing
        }
      }
    } else {
      // On mobile/desktop, load from root
      await dotenv.load(fileName: '.env');
      print('[Main] Environment variables loaded from .env');
    }
  } catch (e) {
    print('[Main] Warning: Could not load .env file: $e');
    print(
      '[Main] The app will continue, but some features may not work without proper configuration',
    );
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize notification service
  final notificationService = NotificationService();
  await notificationService.initialize();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Personal AI Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: themeMode,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends ConsumerWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user != null) {
          return const HomeScreen();
        } else {
          return const LoginScreen();
        }
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stack) => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Error: $error',
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
