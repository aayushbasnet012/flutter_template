# Personal AI Tracker

A Flutter application template with Firebase Authentication, Riverpod state management, and modern UI components.

## Features

- 🔐 **Firebase Authentication** - Email/password login and registration
- 🎨 **Theme Support** - Light, Dark, and System theme modes
- 📱 **Modern UI** - Beautiful dialogs, sliding error messages, and Material Design 3
- 🔄 **State Management** - Riverpod for reactive state management
- 💾 **Local Storage** - SharedPreferences for settings persistence
- 🎯 **Bottom Navigation** - Multi-tab navigation with 5 main sections
- 📋 **Settings Page** - Comprehensive settings with permission toggles
- ❓ **Help & Support** - Contact information and support page

## Project Structure

```
lib/
├── firebase_options.dart      # Firebase configuration
├── main.dart                  # App entry point
├── providers/                 # Riverpod providers
│   ├── auth_provider.dart
│   └── theme_provider.dart
├── screens/                   # App screens
│   ├── auth/
│   │   ├── login_screen.dart
│   │   └── register_screen.dart
│   ├── home/
│   │   └── home_screen.dart
│   ├── settings/
│   │   └── settings_screen.dart
│   └── help/
│       └── help_support_screen.dart
├── services/                  # Business logic services
│   ├── auth_service.dart
│   ├── settings_service.dart
│   └── theme_service.dart
└── widgets/                   # Reusable widgets
    └── sliding_error_message.dart
```

## Getting Started

### Prerequisites

- Flutter SDK (latest stable version)
- Firebase project setup
- Android Studio / VS Code with Flutter extensions

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd personal_ai_tracker
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Firebase Setup**
   - Create a Firebase project at [Firebase Console](https://console.firebase.google.com/)
   - Add Android app with package name: `com.aayushbasnet.tracker`
   - Download `google-services.json` and place it in `android/app/`
   - Enable Email/Password authentication in Firebase Console
   - For web: Add web app in Firebase Console
   - **Configure Environment Variables:**
     - Copy `.env.example` to `.env`
     - Fill in your Firebase configuration values in `.env`
     - The `.env` file is gitignored and won't be committed
   - ⚠️ **Security**: Configure API key restrictions and Security Rules (see [SECURITY.md](SECURITY.md))

4. **Run the app**
   ```bash
   flutter run
   ```

## Configuration

### Firestore Security Rules

**Important**: You need to set up Firestore Security Rules to allow writes to the "test" collection.

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Go to **Firestore Database** → **Rules**
4. Copy the rules from `firestore.rules` file in this project
5. Publish the rules

The default rules allow authenticated users to write to the "test" collection. Adjust as needed for your use case.

### Firebase Configuration

The app uses environment variables for Firebase configuration:

1. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

2. Fill in your Firebase credentials in `.env`:
   - Get values from [Firebase Console](https://console.firebase.google.com/)
   - Add your API keys, App IDs, Project ID, etc.

3. The `.env` file is gitignored and won't be committed to version control

### Package Name

Update package name in:
- `android/app/build.gradle.kts` - `applicationId`
- `android/app/src/main/kotlin/.../MainActivity.kt` - package declaration
- `android/app/src/main/AndroidManifest.xml` - if needed

## Features Overview

### Authentication
- Email/password registration
- Email/password login
- Logout functionality
- Error handling with user-friendly messages

### Theme Management
- Light mode
- Dark mode
- System default (follows device setting)
- Persistent theme selection

### Settings
- Permission toggles (Notifications, Location, Camera, Storage, Microphone, Biometric)
- Theme selection
- App information
- Privacy policy and Terms of Service links

### Navigation
- Bottom navigation bar with 5 tabs
- Side drawer with user info
- Settings and Help & Support access

## Dependencies

### Core
- `firebase_core` - Firebase initialization
- `firebase_auth` - Authentication
- `cloud_firestore` - Database (ready for use)
- `firebase_storage` - File storage (ready for use)

### State Management
- `flutter_riverpod` - State management
- `riverpod_annotation` - Code generation annotations
- `riverpod_generator` - Code generation

### UI & Utilities
- `awesome_dialog` - Beautiful dialogs
- `shared_preferences` - Local storage
- `url_launcher` - Open URLs and email
- `intl` - Internationalization
- `uuid` - ID generation

## Development

### Code Generation

If using Riverpod code generation:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Building

**Android:**
```bash
flutter build apk
# or
flutter build appbundle
```

**Web:**
```bash
flutter build web
```

## Customization

### Changing App Name
- Update `android/app/src/main/AndroidManifest.xml` - `android:label`
- Update `ios/Runner/Info.plist` - `CFBundleName`
- Update `pubspec.yaml` - `name` and `description`

### Adding New Screens
1. Create screen in `lib/screens/`
2. Add route in navigation
3. Update bottom navigation if needed

### Adding New Services
1. Create service in `lib/services/`
2. Create provider in `lib/providers/`
3. Use in screens via Riverpod

## Firebase Storage CORS Configuration

If you're getting CORS errors when uploading files on web, you need to configure CORS in Firebase Storage:

1. Install Google Cloud SDK (if not already installed)
2. Run the following command to set CORS configuration:

```bash
gsutil cors set cors.json gs://YOUR_STORAGE_BUCKET
```

Create a `cors.json` file with the following content:

```json
[
  {
    "origin": ["*"],
    "method": ["GET", "POST", "PUT", "DELETE", "HEAD"],
    "maxAgeSeconds": 3600,
    "responseHeader": ["Content-Type", "Authorization"]
  }
]
```

Replace `YOUR_STORAGE_BUCKET` with your Firebase Storage bucket name (found in Firebase Console > Storage).

Alternatively, you can configure CORS via Firebase Console:
1. Go to Firebase Console > Storage
2. Click on the Settings/Configuration tab
3. Add CORS configuration in the settings

## Support

For issues and questions:
- Email: aayushbasnet012@gmail.com
- Website: [aayush-basnet.com.np](https://aayush-basnet.com.np)

## License

This project is a template and can be customized for your needs.
