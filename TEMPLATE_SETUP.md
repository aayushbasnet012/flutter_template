# Template Setup Guide

This document helps you customize this Flutter template for your own project.

## Quick Start Checklist

- [ ] Update app name in `pubspec.yaml`
- [ ] Update package name in Android/iOS configuration
- [ ] Replace Firebase configuration with your own
- [ ] Update support email and website in `lib/utils/constants.dart`
- [ ] Customize app colors and theme in `lib/main.dart`
- [ ] Update README.md with your project details
- [ ] Add your app icon using `flutter_launcher_icons`

## Step-by-Step Customization

### 1. App Identity

**Update `pubspec.yaml`:**
```yaml
name: your_app_name
description: "Your app description"
```

**Update app display name:**
- Android: `android/app/src/main/AndroidManifest.xml` - `android:label`
- iOS: `ios/Runner/Info.plist` - `CFBundleName`

### 2. Package Name

**Android:**
- `android/app/build.gradle.kts` - `applicationId`
- `android/app/src/main/kotlin/.../MainActivity.kt` - package declaration

**iOS:**
- `ios/Runner.xcodeproj/project.pbxproj` - Bundle Identifier

### 3. Firebase Setup

1. Create Firebase project
2. Add Android app with your package name
3. Download `google-services.json` → `android/app/`
4. Add iOS app (if needed) → Download `GoogleService-Info.plist` → `ios/Runner/`
5. Update `lib/firebase_options.dart` with your credentials
6. Enable Email/Password authentication in Firebase Console
7. **Security**: Configure API key restrictions and Security Rules (see [SECURITY.md](../SECURITY.md))

### 4. Constants & Configuration

**Update `lib/utils/constants.dart`:**
- `appName` - Your app name
- `supportEmail` - Your support email
- `supportWebsite` - Your website URL
- Adjust animation durations, padding, etc. as needed

### 5. Theme Customization

**In `lib/main.dart`:**
- Change `seedColor` to your brand color
- Customize `ThemeData` for light theme
- Customize `darkTheme` for dark theme

### 6. Navigation & Screens

**Customize bottom navigation:**
- Edit tabs in `lib/screens/home/home_screen.dart`
- Update page widgets as needed
- Add/remove tabs based on your app needs

### 7. Services & Features

**Add new features:**
1. Create service in `lib/services/`
2. Create provider in `lib/providers/`
3. Create screen in `lib/screens/`
4. Add navigation/routing

### 8. Assets

**Add images, fonts, etc.:**
- Place in `assets/` directory
- Update `pubspec.yaml` - `flutter: assets:`

### 9. App Icon

**Generate app icons:**
```bash
flutter pub run flutter_launcher_icons
```

Configure in `pubspec.yaml` under `flutter_launcher_icons`

### 10. Build Configuration

**Update version:**
- `pubspec.yaml` - `version: 1.0.0+1`
- Update build numbers for releases

## Project Structure Best Practices

```
lib/
├── main.dart              # App entry point
├── firebase_options.dart  # Firebase config
├── constants.dart         # App constants
├── providers/             # State management
├── screens/               # UI screens
│   ├── auth/             # Authentication screens
│   ├── home/             # Main app screens
│   └── ...
├── services/             # Business logic
├── widgets/             # Reusable widgets
└── utils/               # Utilities & helpers
    ├── constants.dart
    ├── validators.dart
    └── helpers.dart
```

## Common Customizations

### Adding a New Screen

1. Create file: `lib/screens/your_feature/your_screen.dart`
2. Add navigation in appropriate place
3. Update routes if using named routes

### Adding a New Service

1. Create: `lib/services/your_service.dart`
2. Create provider: `lib/providers/your_provider.dart`
3. Use in screens via `ref.watch(yourProvider)`

### Adding Environment Variables

Consider using `flutter_dotenv` package:
1. Add `.env` file (add to `.gitignore`)
2. Load in `main.dart`
3. Use via `dotenv.env['KEY']`

## Testing

Create tests in `test/` directory:
- Unit tests for services
- Widget tests for UI components
- Integration tests for flows

## Deployment

### Android
1. Generate keystore
2. Configure signing in `android/app/build.gradle.kts`
3. Build: `flutter build appbundle`

### iOS
1. Configure signing in Xcode
2. Build: `flutter build ios`

### Web
1. Build: `flutter build web`
2. Deploy to hosting (Firebase Hosting, Netlify, etc.)

## Support

For template questions:
- Email: aayushbasnet012@gmail.com
- Website: https://aayush-basnet.com.np

