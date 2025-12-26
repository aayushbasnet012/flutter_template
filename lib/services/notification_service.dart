import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;

/// Service for managing local notifications
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  /// Initialize the notification service
  Future<bool> initialize() async {
    if (_isInitialized) {
      print('[NotificationService] Already initialized');
      return true;
    }

    print('[NotificationService] Initializing...');

    // Initialize timezone
    tz.initializeTimeZones();

    // Android initialization settings
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // iOS initialization settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // Initialization settings
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // Initialize plugin
    final initialized = await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    if (initialized ?? false) {
      _isInitialized = true;
      print('[NotificationService] Initialized successfully');
    } else {
      print('[NotificationService] Failed to initialize');
    }

    return initialized ?? false;
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    print('[NotificationService] Notification tapped: ${response.id}');
    // TODO: Navigate to relevant screen based on notification payload
    // This can be handled via a stream or callback
  }

  /// Request notification permissions
  Future<bool> requestPermissions() async {
    print('[NotificationService] Requesting permissions...');

    if (!_isInitialized) {
      await initialize();
    }

    // Android 13+ requires runtime permission
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      print('[NotificationService] Android permission granted: $granted');
      return granted ?? false;
    }

    // iOS permissions are requested during initialization
    // Check if permissions are granted
    final iosPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();

    if (iosPlugin != null) {
      final settings = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      print(
        '[NotificationService] iOS permission granted: ${settings ?? false}',
      );
      return settings ?? false;
    }

    return true; // Default to true for other platforms
  }

  /// Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    if (!_isInitialized) {
      await initialize();
    }

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin != null) {
      return await androidPlugin.areNotificationsEnabled() ?? false;
    }

    // For iOS, assume enabled if initialized
    return _isInitialized;
  }

  /// Schedule a notification
  /// Returns the notification ID
  Future<int> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDateTime,
    Map<String, dynamic>? payload,
  }) async {
    print(
      '[NotificationService] Scheduling notification: $title at $scheduledDateTime',
    );

    if (!_isInitialized) {
      await initialize();
    }

    // Validate date is in the future
    if (scheduledDateTime.isBefore(DateTime.now())) {
      throw Exception('Cannot schedule notification in the past');
    }

    // Convert to timezone-aware datetime
    final scheduledDate = tz.TZDateTime.from(scheduledDateTime, tz.local);

    // Android notification details
    const androidDetails = AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Notifications for reminders and alerts',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    // iOS notification details
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    // Notification details
    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Schedule notification
    await _notifications.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload != null ? payload.toString() : null,
    );

    print('[NotificationService] Notification scheduled with ID: $id');
    return id;
  }

  /// Cancel a scheduled notification
  Future<void> cancelNotification(int id) async {
    print('[NotificationService] Cancelling notification: $id');
    await _notifications.cancel(id);
    print('[NotificationService] Notification cancelled');
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    print('[NotificationService] Cancelling all notifications');
    await _notifications.cancelAll();
    print('[NotificationService] All notifications cancelled');
  }

  /// Get pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    if (!_isInitialized) {
      await initialize();
    }
    return await _notifications.pendingNotificationRequests();
  }

  /// Generate a unique notification ID
  int generateNotificationId() {
    return DateTime.now().millisecondsSinceEpoch % 2147483647;
  }
}
