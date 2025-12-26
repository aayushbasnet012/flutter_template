/// App-wide constants
class AppConstants {
  // App Information
  static const String appName = 'Personal AI Tracker';
  static const String appVersion = '1.0.0';

  // Support Information
  static const String supportEmail = 'aayushbasnet012@gmail.com';
  static const String supportWebsite = 'https://aayush-basnet.com.np';

  // Response Time
  static const String supportResponseTime = '24-48 hours';

  // Animation Durations
  static const Duration shortAnimationDuration = Duration(milliseconds: 200);
  static const Duration mediumAnimationDuration = Duration(milliseconds: 300);
  static const Duration longAnimationDuration = Duration(milliseconds: 500);

  // Snackbar Durations
  static const Duration shortSnackbarDuration = Duration(seconds: 2);
  static const Duration mediumSnackbarDuration = Duration(seconds: 4);
  static const Duration longSnackbarDuration = Duration(seconds: 6);

  // Error Message Display
  static const Duration errorMessageDuration = Duration(seconds: 4);
  static const Duration successMessageDuration = Duration(seconds: 3);

  // Validation
  static const int minPasswordLength = 6;

  // UI Constants
  static const double defaultPadding = 16.0;
  static const double defaultBorderRadius = 12.0;
  static const double cardElevation = 2.0;

  // Google AI
  static const String googleAiModel = 'gemini-2.5-flash';
  static const String firestoreTestCollection = 'test';
}

/// Route names for navigation
class AppRoutes {
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String settings = '/settings';
  static const String helpSupport = '/help-support';
}

/// Storage keys for SharedPreferences
class StorageKeys {
  // Theme
  static const String themeMode = 'theme_mode';

  // Settings
  static const String allowNotifications = 'allow_notifications';
  static const String allowLocation = 'allow_location';
  static const String allowCamera = 'allow_camera';
  static const String allowStorage = 'allow_storage';
  static const String allowMicrophone = 'allow_microphone';
  static const String allowBiometric = 'allow_biometric';
}
