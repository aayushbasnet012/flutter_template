import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import '../../services/settings_service.dart';
import '../../providers/theme_provider.dart';
import '../../providers/notification_provider.dart';
import '../../utils/constants.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final SettingsService _settingsService = SettingsService();

  bool _notifications = false;
  bool _location = false;
  bool _camera = false;
  bool _storage = false;
  bool _microphone = false;
  bool _biometric = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
    });

    final notifications = await _settingsService.getAllowNotifications();
    final location = await _settingsService.getAllowLocation();
    final camera = await _settingsService.getAllowCamera();
    final storage = await _settingsService.getAllowStorage();
    final microphone = await _settingsService.getAllowMicrophone();
    final biometric = await _settingsService.getAllowBiometric();

    setState(() {
      _notifications = notifications;
      _location = location;
      _camera = camera;
      _storage = storage;
      _microphone = microphone;
      _biometric = biometric;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Permissions Section
          _buildSectionHeader(context, 'Permissions'),
          const SizedBox(height: 8),

          // Notifications
          _buildPermissionTile(
            context,
            icon: Icons.notifications,
            title: 'Allow Notifications',
            subtitle: 'Receive push notifications and alerts',
            value: _notifications,
            onChanged: (value) async {
              if (value) {
                // Request actual notification permissions
                final notificationService = ref.read(
                  notificationServiceProvider,
                );
                final granted = await notificationService.requestPermissions();

                if (granted) {
                  setState(() => _notifications = true);
                  await _settingsService.setAllowNotifications(true);

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Notifications enabled'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } else {
                  // Permission denied
                  setState(() => _notifications = false);
                  await _settingsService.setAllowNotifications(false);

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Notification permission denied. Please enable in device settings.',
                        ),
                        backgroundColor: Colors.orange,
                        duration: Duration(seconds: 4),
                      ),
                    );
                  }
                }
              } else {
                setState(() => _notifications = false);
                await _settingsService.setAllowNotifications(false);
              }
            },
          ),

          // Location
          _buildPermissionTile(
            context,
            icon: Icons.location_on,
            title: 'Allow Location Tracking',
            subtitle: 'Track your location for better services',
            value: _location,
            onChanged: (value) async {
              setState(() => _location = value);
              await _settingsService.setAllowLocation(value);
            },
          ),

          // Camera
          _buildPermissionTile(
            context,
            icon: Icons.camera_alt,
            title: 'Allow Camera Access',
            subtitle: 'Take photos and scan documents',
            value: _camera,
            onChanged: (value) async {
              setState(() => _camera = value);
              await _settingsService.setAllowCamera(value);
            },
          ),

          // Storage
          _buildPermissionTile(
            context,
            icon: Icons.storage,
            title: 'Allow Storage Access',
            subtitle: 'Save and access files on your device',
            value: _storage,
            onChanged: (value) async {
              setState(() => _storage = value);
              await _settingsService.setAllowStorage(value);
            },
          ),

          // Microphone
          _buildPermissionTile(
            context,
            icon: Icons.mic,
            title: 'Allow Microphone Access',
            subtitle: 'Record audio and voice notes',
            value: _microphone,
            onChanged: (value) async {
              setState(() => _microphone = value);
              await _settingsService.setAllowMicrophone(value);
            },
          ),

          // Biometric
          _buildPermissionTile(
            context,
            icon: Icons.fingerprint,
            title: 'Allow Biometric Authentication',
            subtitle: 'Use fingerprint or face recognition to login',
            value: _biometric,
            onChanged: (value) async {
              setState(() => _biometric = value);
              await _settingsService.setAllowBiometric(value);
            },
          ),

          const SizedBox(height: 32),

          // App Settings Section
          _buildSectionHeader(context, 'App Settings'),
          const SizedBox(height: 8),

          // Theme selector
          _buildThemeSelector(context),

          // Language (placeholder)
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Language'),
            subtitle: const Text('English'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Language settings coming soon')),
              );
            },
          ),

          const SizedBox(height: 32),

          // About Section
          _buildSectionHeader(context, 'About'),
          const SizedBox(height: 8),

          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('App Version'),
            subtitle: Text(AppConstants.appVersion),
          ),

          ListTile(
            leading: const Icon(Icons.privacy_tip),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Privacy policy coming soon')),
              );
            },
          ),

          ListTile(
            leading: const Icon(Icons.description),
            title: const Text('Terms of Service'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Terms of service coming soon')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildPermissionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8.0),
      child: SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildThemeSelector(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    String themeText;
    IconData themeIcon;

    switch (themeMode) {
      case ThemeMode.light:
        themeText = 'Light mode';
        themeIcon = Icons.light_mode;
        break;
      case ThemeMode.dark:
        themeText = 'Dark mode';
        themeIcon = Icons.dark_mode;
        break;
      case ThemeMode.system:
        themeText = 'System default';
        themeIcon = Icons.brightness_auto;
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8.0),
      child: ListTile(
        leading: Icon(themeIcon),
        title: const Text('Theme'),
        subtitle: Text(themeText),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          _showThemeDialog(context);
        },
      ),
    );
  }

  void _showThemeDialog(BuildContext context) {
    final currentTheme = ref.read(themeModeProvider);

    AwesomeDialog(
      context: context,
      dialogType: DialogType.noHeader,
      animType: AnimType.scale,
      width: MediaQuery.of(context).size.width * 0.9,
      body: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Custom header with half circle design
              Stack(
                children: [
                  // Half circle background
                  Container(
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: ClipPath(
                      clipper: HalfCircleClipper(),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(
                                context,
                              ).colorScheme.primary.withOpacity(0.3),
                              Theme.of(context).colorScheme.primary,
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Content overlay
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 16,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.palette,
                                size: 36,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Flexible(
                            child: const Text(
                              'Customize Your Experience',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                shadows: [
                                  Shadow(color: Colors.black26, blurRadius: 4),
                                ],
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Flexible(
                            child: Text(
                              'Switch between themes',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 10,
                                shadows: [
                                  Shadow(color: Colors.black26, blurRadius: 4),
                                ],
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // Dialog content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Select Theme',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose your preferred theme mode',
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 16),
                    _buildThemeOption(
                      context,
                      icon: Icons.light_mode,
                      title: 'Light',
                      subtitle: 'Always use light theme',
                      value: ThemeMode.light,
                      currentValue: currentTheme,
                      onTap: () {
                        ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(ThemeMode.light);
                        Navigator.pop(context);
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildThemeOption(
                      context,
                      icon: Icons.dark_mode,
                      title: 'Dark',
                      subtitle: 'Always use dark theme',
                      value: ThemeMode.dark,
                      currentValue: currentTheme,
                      onTap: () {
                        ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(ThemeMode.dark);
                        Navigator.pop(context);
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildThemeOption(
                      context,
                      icon: Icons.brightness_auto,
                      title: 'System',
                      subtitle: 'Follow system theme',
                      value: ThemeMode.system,
                      currentValue: currentTheme,
                      onTap: () {
                        ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(ThemeMode.system);
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      btnCancelText: 'Cancel',
      btnCancelOnPress: () {},
      buttonsTextStyle: const TextStyle(fontSize: 16),
      buttonsBorderRadius: BorderRadius.circular(12),
    ).show();
  }

  Widget _buildThemeOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required ThemeMode value,
    required ThemeMode currentValue,
    required VoidCallback onTap,
  }) {
    final isSelected = value == currentValue;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
              : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : Colors.grey[700],
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
              ),
          ],
        ),
      ),
    );
  }
}

// Custom clipper for half circle effect
class HalfCircleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, size.height * 0.5);
    path.quadraticBezierTo(
      size.width / 2,
      size.height * 0.5 - 30,
      size.width,
      size.height * 0.5,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
