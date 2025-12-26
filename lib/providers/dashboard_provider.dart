import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/dashboard_service.dart';

/// Provider for DashboardService instance
final dashboardServiceProvider = Provider<DashboardService>((ref) {
  return DashboardService();
});

/// Provider for today's summary
final todaySummaryProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final service = ref.read(dashboardServiceProvider);
  return await service.getTodaySummary();
});

/// Provider for weekly summary
final weeklySummaryProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final service = ref.read(dashboardServiceProvider);
  return await service.getWeeklySummary();
});

/// Provider for recent activities
final recentActivitiesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final service = ref.read(dashboardServiceProvider);
      return await service.getRecentActivities(limit: 10);
    });

/// Provider for daily chart data (last 7 days)
final dailyChartDataProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final service = ref.read(dashboardServiceProvider);
      return await service.getDailyDataForChart(7);
    });

/// Provider for upcoming reminders
final upcomingRemindersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final service = ref.read(dashboardServiceProvider);
      return await service.getUpcomingReminders(limit: 5);
    });
