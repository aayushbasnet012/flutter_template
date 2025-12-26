import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/analytics_service.dart';

/// Provider for AnalyticsService
final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return AnalyticsService();
});

/// Provider for storage types list
final storageTypesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final service = ref.watch(analyticsServiceProvider);
      return await service.getStorageTypes();
    });

/// Notifier for selected storage type
class SelectedStorageTypeNotifier extends Notifier<String?> {
  @override
  String? build() {
    return null;
  }

  void setType(String? type) {
    state = type;
  }
}

/// Provider for selected storage type
final selectedStorageTypeProvider =
    NotifierProvider<SelectedStorageTypeNotifier, String?>(() {
      return SelectedStorageTypeNotifier();
    });

/// Notifier for selected timeframe
class SelectedTimeframeNotifier extends Notifier<TimeFrame> {
  @override
  TimeFrame build() {
    return TimeFrame.last30Days;
  }

  void setTimeframe(TimeFrame timeframe) {
    state = timeframe;
  }
}

/// Provider for selected timeframe
final selectedTimeframeProvider =
    NotifierProvider<SelectedTimeframeNotifier, TimeFrame>(() {
      return SelectedTimeframeNotifier();
    });

/// Provider for analytics data
final analyticsDataProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final service = ref.watch(analyticsServiceProvider);
  final storageType = ref.watch(selectedStorageTypeProvider);
  final timeframe = ref.watch(selectedTimeframeProvider);

  if (storageType == null) {
    // Return empty data if no storage type selected
    return {
      'totalCount': 0,
      'totals': <String, double>{},
      'averages': <String, double>{},
      'numericFields': <String>[],
      'dailyAggregates': <String, Map<String, double>>{},
      'sortedDates': <String>[],
      'allData': <Map<String, dynamic>>[],
    };
  }

  return await service.getAnalyticsData(
    storageType: storageType,
    timeframe: timeframe,
  );
});

/// Provider for comparison data
final comparisonDataProvider =
    FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
      final service = ref.watch(analyticsServiceProvider);
      final storageType = ref.watch(selectedStorageTypeProvider);
      final timeframe = ref.watch(selectedTimeframeProvider);

      if (storageType == null) return null;

      // Determine previous timeframe based on current
      TimeFrame previousTimeframe;
      switch (timeframe) {
        case TimeFrame.last7Days:
          previousTimeframe =
              TimeFrame.last7Days; // Compare with previous 7 days
          break;
        case TimeFrame.last30Days:
          previousTimeframe = TimeFrame.last30Days;
          break;
        case TimeFrame.last90Days:
          previousTimeframe = TimeFrame.last90Days;
          break;
        case TimeFrame.thisMonth:
          previousTimeframe = TimeFrame.lastMonth;
          break;
        case TimeFrame.lastMonth:
          previousTimeframe = TimeFrame.lastMonth;
          break;
        case TimeFrame.thisYear:
          previousTimeframe = TimeFrame.thisYear;
          break;
        default:
          return null;
      }

      return await service.getComparisonData(
        storageType: storageType,
        currentTimeframe: timeframe,
        previousTimeframe: previousTimeframe,
      );
    });
