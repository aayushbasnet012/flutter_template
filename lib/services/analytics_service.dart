import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Timeframe options for analytics
enum TimeFrame {
  last7Days,
  last30Days,
  last90Days,
  thisMonth,
  lastMonth,
  thisYear,
  custom,
}

/// Service for fetching analytics data dynamically for any storage type
class AnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get userId => _auth.currentUser?.uid;

  /// Get all available storage types for the user
  Future<List<Map<String, dynamic>>> getStorageTypes() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Get all storage types that have been used by this user
    final storageSnapshot = await _firestore
        .collection('storage')
        .where('userId', isEqualTo: user.uid)
        .get();

    if (storageSnapshot.docs.isEmpty) return [];

    // Get unique storage type IDs and names
    final typeMap = <String, Map<String, dynamic>>{};

    for (final doc in storageSnapshot.docs) {
      final data = doc.data();
      final typeId = data['storageTypeId'] as String?;
      final typeName = (data['type'] as String? ?? '').toLowerCase();

      if (typeName.isNotEmpty) {
        if (!typeMap.containsKey(typeName)) {
          typeMap[typeName] = {
            'id': typeId ?? typeName,
            'name': typeName,
            'description': _getTypeDescription(typeName),
          };
        }
      }
    }

    // Fetch storage type details from storage_type collection
    final typeIds = typeMap.values
        .map((t) => t['id'] as String?)
        .where((id) => id != null)
        .toSet()
        .toList();

    for (final typeId in typeIds) {
      try {
        final typeDoc = await _firestore
            .collection('storage_type')
            .doc(typeId)
            .get();
        if (typeDoc.exists) {
          final data = typeDoc.data()!;
          final name = (data['name'] as String? ?? '').toLowerCase();
          if (typeMap.containsKey(name)) {
            typeMap[name] = {
              'id': typeDoc.id,
              'name': name,
              'description': data['description'] as String? ?? 
                  _getTypeDescription(name),
            };
          }
        }
      } catch (e) {
        print('[AnalyticsService] Error fetching storage type $typeId: $e');
      }
    }

    // Convert to list and sort by name
    final types = typeMap.values.toList();
    types.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

    return types;
  }

  /// Get description for storage type
  String _getTypeDescription(String typeName) {
    switch (typeName.toLowerCase()) {
      case 'nutrition':
        return 'Food and nutrition tracking';
      case 'workout':
        return 'Exercise and fitness tracking';
      case 'study':
        return 'Study and learning tracking';
      case 'habits':
        return 'Habit tracking';
      default:
        return 'User-defined storage type';
    }
  }

  /// Get date range for timeframe
  Map<String, DateTime> _getDateRange(TimeFrame timeframe) {
    final now = DateTime.now();
    switch (timeframe) {
      case TimeFrame.last7Days:
        return {
          'start': DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 7)),
          'end': DateTime(now.year, now.month, now.day)
              .add(const Duration(days: 1)),
        };
      case TimeFrame.last30Days:
        return {
          'start': DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 30)),
          'end': DateTime(now.year, now.month, now.day)
              .add(const Duration(days: 1)),
        };
      case TimeFrame.last90Days:
        return {
          'start': DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 90)),
          'end': DateTime(now.year, now.month, now.day)
              .add(const Duration(days: 1)),
        };
      case TimeFrame.thisMonth:
        return {
          'start': DateTime(now.year, now.month, 1),
          'end': DateTime(now.year, now.month + 1, 1),
        };
      case TimeFrame.lastMonth:
        final lastMonth = DateTime(now.year, now.month - 1, 1);
        final thisMonth = DateTime(now.year, now.month, 1);
        return {
          'start': lastMonth,
          'end': thisMonth,
        };
      case TimeFrame.thisYear:
        return {
          'start': DateTime(now.year, 1, 1),
          'end': DateTime(now.year + 1, 1, 1),
        };
      case TimeFrame.custom:
        return {'start': now, 'end': now};
    }
  }

  /// Get analytics data for a specific storage type and timeframe
  Future<Map<String, dynamic>> getAnalyticsData({
    required String? storageType,
    required TimeFrame timeframe,
    DateTime? customStart,
    DateTime? customEnd,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    Map<String, DateTime> dateRange;
    if (timeframe == TimeFrame.custom && 
        customStart != null && 
        customEnd != null) {
      dateRange = {
        'start': DateTime(customStart.year, customStart.month, customStart.day),
        'end': DateTime(customEnd.year, customEnd.month, customEnd.day)
            .add(const Duration(days: 1)),
      };
    } else {
      dateRange = _getDateRange(timeframe);
    }

    // Get all storage documents for user
    final querySnapshot = await _firestore
        .collection('storage')
        .where('userId', isEqualTo: user.uid)
        .get();

    // Filter by storage type and date
    final filteredDocs = querySnapshot.docs.where((doc) {
      final data = doc.data();
      
      // Filter by type
      if (storageType != null && storageType.isNotEmpty) {
        final docType = (data['type'] as String? ?? '').toLowerCase();
        if (docType != storageType.toLowerCase()) return false;
      }

      // Filter by date
      final timestamp = data['timestamp'] as Timestamp?;
      if (timestamp == null) return false;
      final date = timestamp.toDate();
      return date.isAfter(dateRange['start']!) && 
             date.isBefore(dateRange['end']!);
    }).toList();

    // Group by date for time series
    final Map<String, List<Map<String, dynamic>>> dailyData = {};
    final List<Map<String, dynamic>> allData = [];

    for (final doc in filteredDocs) {
      final data = doc.data();
      final timestamp = data['timestamp'] as Timestamp?;
      if (timestamp == null) continue;

      final date = timestamp.toDate();
      final dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

      final docData = {
        'id': doc.id,
        'timestamp': timestamp,
        'date': dateKey,
        'data': data['data'] as Map<String, dynamic>? ?? {},
        'type': data['type'] as String? ?? '',
      };

      allData.add(docData);

      if (!dailyData.containsKey(dateKey)) {
        dailyData[dateKey] = [];
      }
      dailyData[dateKey]!.add(docData);
    }

    // Sort dates
    final sortedDates = dailyData.keys.toList()..sort();

    // Extract numeric fields dynamically from data
    final numericFields = <String>{};
    for (final doc in filteredDocs) {
      final data = doc.data()['data'] as Map<String, dynamic>? ?? {};
      data.forEach((key, value) {
        if (value is num) {
          numericFields.add(key);
        }
      });
    }

    // Calculate totals for each numeric field
    final totals = <String, double>{};
    for (final field in numericFields) {
      totals[field] = 0.0;
      for (final doc in filteredDocs) {
        final data = doc.data()['data'] as Map<String, dynamic>? ?? {};
        final value = data[field];
        if (value is num) {
          totals[field] = totals[field]! + value.toDouble();
        }
      }
    }

    // Calculate daily aggregates
    final dailyAggregates = <String, Map<String, double>>{};
    for (final dateKey in sortedDates) {
      dailyAggregates[dateKey] = {};
      for (final field in numericFields) {
        dailyAggregates[dateKey]![field] = 0.0;
      }

      for (final docData in dailyData[dateKey]!) {
        final data = docData['data'] as Map<String, dynamic>;
        for (final field in numericFields) {
          final value = data[field];
          if (value is num) {
            dailyAggregates[dateKey]![field] = 
                (dailyAggregates[dateKey]![field] ?? 0.0) + value.toDouble();
          }
        }
      }
    }

    // Calculate averages
    final averages = <String, double>{};
    final dayCount = sortedDates.length;
    for (final field in numericFields) {
      if (dayCount > 0) {
        averages[field] = totals[field]! / dayCount;
      } else {
        averages[field] = 0.0;
      }
    }

    return {
      'totalCount': filteredDocs.length,
      'dateRange': {
        'start': dateRange['start'],
        'end': dateRange['end'],
      },
      'totals': totals,
      'averages': averages,
      'numericFields': numericFields.toList(),
      'dailyAggregates': dailyAggregates,
      'sortedDates': sortedDates,
      'allData': allData,
    };
  }

  /// Get comparison data between two timeframes
  Future<Map<String, dynamic>> getComparisonData({
    required String? storageType,
    required TimeFrame currentTimeframe,
    required TimeFrame previousTimeframe,
  }) async {
    final currentData = await getAnalyticsData(
      storageType: storageType,
      timeframe: currentTimeframe,
    );

    final previousData = await getAnalyticsData(
      storageType: storageType,
      timeframe: previousTimeframe,
    );

    final currentTotals = currentData['totals'] as Map<String, double>;
    final previousTotals = previousData['totals'] as Map<String, double>;
    final currentCount = currentData['totalCount'] as int;
    final previousCount = previousData['totalCount'] as int;

    // Calculate percentage changes
    final changes = <String, Map<String, dynamic>>{};
    final allFields = <String>{...currentTotals.keys, ...previousTotals.keys};

    for (final field in allFields) {
      final current = currentTotals[field] ?? 0.0;
      final previous = previousTotals[field] ?? 0.0;
      final change = previous != 0 
          ? ((current - previous) / previous * 100)
          : (current > 0 ? 100.0 : 0.0);

      changes[field] = {
        'current': current,
        'previous': previous,
        'change': change,
        'absoluteChange': current - previous,
      };
    }

    final countChange = previousCount != 0
        ? ((currentCount - previousCount) / previousCount * 100)
        : (currentCount > 0 ? 100.0 : 0.0);

    return {
      'current': currentData,
      'previous': previousData,
      'fieldChanges': changes,
      'countChange': countChange,
      'countAbsoluteChange': currentCount - previousCount,
    };
  }
}

