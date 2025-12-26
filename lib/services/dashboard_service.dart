import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Service for fetching and aggregating dashboard data
class DashboardService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get current user ID
  String? get userId => _auth.currentUser?.uid;

  /// Get today's date range (start and end of today)
  Map<String, DateTime> _getTodayRange() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return {'start': startOfDay, 'end': endOfDay};
  }

  /// Get date range for last N days
  Map<String, DateTime> _getDateRange(int days) {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: days));
    final startOfDay = DateTime(start.year, start.month, start.day);
    final endOfDay = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));
    return {'start': startOfDay, 'end': endOfDay};
  }

  /// Get today's summary for all activity types
  Future<Map<String, dynamic>> getTodaySummary() async {
    print('[DashboardService] Getting today\'s summary');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final dateRange = _getTodayRange();

    // Get all activities and filter in memory to avoid index requirement
    final querySnapshot = await _firestore
        .collection('storage')
        .where('userId', isEqualTo: user.uid)
        .get();

    // Filter by date in memory
    final todayActivities = querySnapshot.docs.where((doc) {
      final data = doc.data();
      final timestamp = data['timestamp'] as Timestamp?;
      if (timestamp == null) return false;
      final date = timestamp.toDate();
      return date.isAfter(dateRange['start']!) &&
          date.isBefore(dateRange['end']!);
    }).toList();

    // Aggregate data by type
    double totalCalories = 0;
    double totalProtein = 0;
    double workoutDuration = 0;
    double workoutCaloriesBurned = 0;
    double studyHours = 0;
    int habitsCompleted = 0;
    int totalHabits = 0;
    int nutritionCount = 0;
    int workoutCount = 0;
    int studyCount = 0;
    int habitsCount = 0;

    for (final doc in todayActivities) {
      final data = doc.data();
      final type = (data['type'] as String? ?? '').toLowerCase();
      final activityData = data['data'] as Map<String, dynamic>? ?? {};

      switch (type) {
        case 'nutrition':
          nutritionCount++;
          totalCalories += (activityData['calories'] as num?)?.toDouble() ?? 0;
          totalProtein += (activityData['protein'] as num?)?.toDouble() ?? 0;
          break;
        case 'workout':
          workoutCount++;
          workoutDuration +=
              (activityData['duration'] as num?)?.toDouble() ?? 0;
          workoutCaloriesBurned +=
              (activityData['caloriesBurned'] as num?)?.toDouble() ?? 0;
          break;
        case 'study':
          studyCount++;
          studyHours += (activityData['duration'] as num?)?.toDouble() ?? 0;
          break;
        case 'habits':
          habitsCount++;
          totalHabits++;
          if (activityData['completed'] == true) {
            habitsCompleted++;
          }
          break;
      }
    }

    return {
      'nutrition': {
        'count': nutritionCount,
        'calories': totalCalories,
        'protein': totalProtein,
      },
      'workout': {
        'count': workoutCount,
        'duration': workoutDuration,
        'caloriesBurned': workoutCaloriesBurned,
      },
      'study': {'count': studyCount, 'hours': studyHours},
      'habits': {
        'count': habitsCount,
        'completed': habitsCompleted,
        'total': totalHabits,
        'completionRate': totalHabits > 0
            ? (habitsCompleted / totalHabits * 100)
            : 0.0,
      },
    };
  }

  /// Get weekly summary (last 7 days)
  Future<Map<String, dynamic>> getWeeklySummary() async {
    print('[DashboardService] Getting weekly summary');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final dateRange = _getDateRange(7);
    final startTimestamp = Timestamp.fromDate(dateRange['start']!);
    final endTimestamp = Timestamp.fromDate(dateRange['end']!);

    final querySnapshot = await _firestore
        .collection('storage')
        .where('userId', isEqualTo: user.uid)
        .where('timestamp', isGreaterThanOrEqualTo: startTimestamp)
        .where('timestamp', isLessThan: endTimestamp)
        .get();

    // Aggregate weekly data
    double totalCalories = 0;
    double totalProtein = 0;
    double workoutDuration = 0;
    double workoutCaloriesBurned = 0;
    double studyHours = 0;
    int habitsCompleted = 0;
    int totalHabits = 0;

    for (final doc in querySnapshot.docs) {
      final data = doc.data();
      final type = (data['type'] as String? ?? '').toLowerCase();
      final activityData = data['data'] as Map<String, dynamic>? ?? {};

      switch (type) {
        case 'nutrition':
          totalCalories += (activityData['calories'] as num?)?.toDouble() ?? 0;
          totalProtein += (activityData['protein'] as num?)?.toDouble() ?? 0;
          break;
        case 'workout':
          workoutDuration +=
              (activityData['duration'] as num?)?.toDouble() ?? 0;
          workoutCaloriesBurned +=
              (activityData['caloriesBurned'] as num?)?.toDouble() ?? 0;
          break;
        case 'study':
          studyHours += (activityData['duration'] as num?)?.toDouble() ?? 0;
          break;
        case 'habits':
          totalHabits++;
          if (activityData['completed'] == true) {
            habitsCompleted++;
          }
          break;
      }
    }

    return {
      'nutrition': {'calories': totalCalories, 'protein': totalProtein},
      'workout': {
        'duration': workoutDuration,
        'caloriesBurned': workoutCaloriesBurned,
      },
      'study': {'hours': studyHours},
      'habits': {
        'completed': habitsCompleted,
        'total': totalHabits,
        'completionRate': totalHabits > 0
            ? (habitsCompleted / totalHabits * 100)
            : 0.0,
      },
    };
  }

  /// Get recent activities (last 10)
  Future<List<Map<String, dynamic>>> getRecentActivities({
    int limit = 10,
  }) async {
    print('[DashboardService] Getting recent activities');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    // Get all activities and sort in memory
    final querySnapshot = await _firestore
        .collection('storage')
        .where('userId', isEqualTo: user.uid)
        .get();

    final activities = querySnapshot.docs.map((doc) {
      final data = doc.data();
      return {'id': doc.id, ...data};
    }).toList();

    // Sort by timestamp (newest first)
    activities.sort((a, b) {
      final aTime = a['timestamp'] as Timestamp?;
      final bTime = b['timestamp'] as Timestamp?;
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return bTime.compareTo(aTime);
    });

    return activities.take(limit).toList();
  }

  /// Get daily data for charts (last 7 days)
  Future<List<Map<String, dynamic>>> getDailyDataForChart(int days) async {
    print('[DashboardService] Getting daily data for chart (last $days days)');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final dateRange = _getDateRange(days);

    // Get all activities and filter in memory to avoid index requirement
    final querySnapshot = await _firestore
        .collection('storage')
        .where('userId', isEqualTo: user.uid)
        .get();

    // Filter by date in memory
    final chartActivities = querySnapshot.docs.where((doc) {
      final data = doc.data();
      final timestamp = data['timestamp'] as Timestamp?;
      if (timestamp == null) return false;
      final date = timestamp.toDate();
      return date.isAfter(dateRange['start']!) &&
          date.isBefore(dateRange['end']!);
    }).toList();

    // Group by date
    final Map<String, Map<String, double>> dailyData = {};

    for (final doc in chartActivities) {
      final data = doc.data();
      final timestamp = data['timestamp'] as Timestamp?;
      if (timestamp == null) continue;

      final date = timestamp.toDate();
      final dateKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

      if (!dailyData.containsKey(dateKey)) {
        dailyData[dateKey] = {
          'calories': 0,
          'workoutDuration': 0,
          'studyHours': 0,
          'habitsCompleted': 0,
        };
      }

      final type = (data['type'] as String? ?? '').toLowerCase();
      final activityData = data['data'] as Map<String, dynamic>? ?? {};

      switch (type) {
        case 'nutrition':
          dailyData[dateKey]!['calories'] =
              (dailyData[dateKey]!['calories'] ?? 0) +
              ((activityData['calories'] as num?)?.toDouble() ?? 0);
          break;
        case 'workout':
          dailyData[dateKey]!['workoutDuration'] =
              (dailyData[dateKey]!['workoutDuration'] ?? 0) +
              ((activityData['duration'] as num?)?.toDouble() ?? 0);
          break;
        case 'study':
          dailyData[dateKey]!['studyHours'] =
              (dailyData[dateKey]!['studyHours'] ?? 0) +
              ((activityData['duration'] as num?)?.toDouble() ?? 0);
          break;
        case 'habits':
          if (activityData['completed'] == true) {
            dailyData[dateKey]!['habitsCompleted'] =
                (dailyData[dateKey]!['habitsCompleted'] ?? 0) + 1;
          }
          break;
      }
    }

    // Convert to list and fill missing dates with zeros
    final now = DateTime.now();
    final List<Map<String, dynamic>> chartData = [];

    for (int i = days - 1; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

      chartData.add({
        'date': dateKey,
        'dateObj': date,
        'calories': dailyData[dateKey]?['calories'] ?? 0.0,
        'workoutDuration': dailyData[dateKey]?['workoutDuration'] ?? 0.0,
        'studyHours': dailyData[dateKey]?['studyHours'] ?? 0.0,
        'habitsCompleted': dailyData[dateKey]?['habitsCompleted'] ?? 0.0,
      });
    }

    return chartData;
  }

  /// Get upcoming reminders (next 5)
  Future<List<Map<String, dynamic>>> getUpcomingReminders({
    int limit = 5,
  }) async {
    print('[DashboardService] Getting upcoming reminders');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final now = Timestamp.now();

    // Get scheduled notifications and filter in memory to avoid index requirement
    final querySnapshot = await _firestore
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'scheduled')
        .get();

    // Filter by date in memory (only future reminders)
    final upcomingReminders = querySnapshot.docs.where((doc) {
      final data = doc.data();
      final scheduledDateTime = data['scheduledDateTime'] as Timestamp?;
      if (scheduledDateTime == null) return false;
      return scheduledDateTime.compareTo(now) > 0;
    }).toList();

    final reminders = upcomingReminders.map((doc) {
      final data = doc.data();
      return {'id': doc.id, ...data};
    }).toList();

    // Sort by scheduledDateTime
    reminders.sort((a, b) {
      final aTime = a['scheduledDateTime'] as Timestamp?;
      final bTime = b['scheduledDateTime'] as Timestamp?;
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return aTime.compareTo(bTime);
    });

    return reminders.take(limit).toList();
  }
}
