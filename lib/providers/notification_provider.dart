import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/notification_service.dart';
import '../services/notification_storage_service.dart';

/// Provider for NotificationService instance
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// Provider for NotificationStorageService instance
final notificationStorageServiceProvider = Provider<NotificationStorageService>(
  (ref) {
    return NotificationStorageService();
  },
);

/// Provider for loading user notifications
/// Use this provider to get all notifications (no filter)
/// Changed from autoDispose to regular FutureProvider to reduce unnecessary recreations
final userNotificationsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final storageService = ref.read(notificationStorageServiceProvider);
  return await storageService.getUserNotifications();
});

/// Provider for notification count
/// Changed from autoDispose to regular FutureProvider to reduce unnecessary recreations
final notificationCountProvider = FutureProvider<int>((ref) async {
  final storageService = ref.read(notificationStorageServiceProvider);
  return await storageService.getNotificationCount(status: 'scheduled');
});

/// Provider for initializing notification service
final initializeNotificationServiceProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  final service = ref.read(notificationServiceProvider);
  return await service.initialize();
});
