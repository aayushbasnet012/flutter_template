import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/theme_service.dart';

// Theme service provider
final themeServiceProvider = Provider<ThemeService>((ref) {
  return ThemeService();
});

// Theme mode state - using a simple notifier pattern
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _loadThemeMode();
    return ThemeMode.system;
  }

  Future<void> _loadThemeMode() async {
    final service = ref.read(themeServiceProvider);
    final mode = await service.getThemeMode();

    ThemeMode themeMode = ThemeMode.system;
    switch (mode) {
      case 'light':
        themeMode = ThemeMode.light;
        break;
      case 'dark':
        themeMode = ThemeMode.dark;
        break;
      case 'system':
        themeMode = ThemeMode.system;
        break;
    }

    state = themeMode;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final service = ref.read(themeServiceProvider);

    String modeString;
    switch (mode) {
      case ThemeMode.light:
        modeString = 'light';
        break;
      case ThemeMode.dark:
        modeString = 'dark';
        break;
      case ThemeMode.system:
        modeString = 'system';
        break;
    }

    await service.setThemeMode(modeString);
  }
}

// Theme mode provider
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(() {
  return ThemeModeNotifier();
});
