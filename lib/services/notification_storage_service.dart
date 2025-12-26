import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Service for managing notification storage in Firestore
class NotificationStorageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get current user ID
  String? get userId => _auth.currentUser?.uid;

  /// Save a notification to Firestore
  Future<String> saveNotification({
    required String title,
    required String body,
    required DateTime scheduledDateTime,
    required int notificationId,
    Map<String, dynamic>? relatedData,
  }) async {
    print('[NotificationStorage] Saving notification to Firestore');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final notificationData = {
      'userId': user.uid,
      'title': title,
      'body': body,
      'scheduledDateTime': Timestamp.fromDate(scheduledDateTime),
      'notificationId': notificationId,
      'status': 'scheduled',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (relatedData != null) 'relatedData': relatedData,
    };

    final docRef = await _firestore
        .collection('notifications')
        .add(notificationData);
    print('[NotificationStorage] Notification saved: ${docRef.id}');

    return docRef.id;
  }

  /// Get all notifications for the current user
  Future<List<Map<String, dynamic>>> getUserNotifications({
    String? status, // Filter by status: 'scheduled', 'completed', 'cancelled'
  }) async {
    print('[NotificationStorage] Getting user notifications (status: $status)');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    Query query = _firestore
        .collection('notifications')
        .where('userId', isEqualTo: user.uid);

    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }

    // Get all documents without orderBy to avoid index requirement
    final querySnapshot = await query.get();

    print(
      '[NotificationStorage] Found ${querySnapshot.docs.length} notifications',
    );

    // Sort in memory by scheduledDateTime
    final notifications = querySnapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return <String, dynamic>{'id': doc.id, ...data};
    }).toList();

    // Sort by scheduledDateTime in ascending order
    notifications.sort((a, b) {
      final aTime = a['scheduledDateTime'] as Timestamp?;
      final bTime = b['scheduledDateTime'] as Timestamp?;
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return aTime.compareTo(bTime);
    });

    return notifications;
  }

  /// Update notification status
  Future<void> updateNotificationStatus({
    required String notificationDocId,
    required String status, // 'scheduled', 'completed', 'cancelled'
  }) async {
    print('[NotificationStorage] Updating notification status: $status');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    // Verify ownership
    final doc = await _firestore
        .collection('notifications')
        .doc(notificationDocId)
        .get();
    if (!doc.exists) {
      throw Exception('Notification not found');
    }

    final data = doc.data();
    if (data?['userId'] != user.uid) {
      throw Exception('Unauthorized: Cannot update this notification');
    }

    await _firestore.collection('notifications').doc(notificationDocId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
      if (status == 'completed') 'completedAt': FieldValue.serverTimestamp(),
      if (status == 'cancelled') 'cancelledAt': FieldValue.serverTimestamp(),
    });

    print('[NotificationStorage] Notification status updated');
  }

  /// Delete a notification
  Future<void> deleteNotification(String notificationDocId) async {
    print('[NotificationStorage] Deleting notification: $notificationDocId');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    // Verify ownership
    final doc = await _firestore
        .collection('notifications')
        .doc(notificationDocId)
        .get();
    if (!doc.exists) {
      throw Exception('Notification not found');
    }

    final data = doc.data();
    if (data?['userId'] != user.uid) {
      throw Exception('Unauthorized: Cannot delete this notification');
    }

    await _firestore
        .collection('notifications')
        .doc(notificationDocId)
        .delete();
    print('[NotificationStorage] Notification deleted');
  }

  /// Get notification by document ID
  Future<Map<String, dynamic>?> getNotificationById(
    String notificationDocId,
  ) async {
    print('[NotificationStorage] Getting notification: $notificationDocId');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final doc = await _firestore
        .collection('notifications')
        .doc(notificationDocId)
        .get();

    if (!doc.exists) {
      return null;
    }

    final data = doc.data();
    if (data?['userId'] != user.uid) {
      throw Exception('Unauthorized: Cannot access this notification');
    }

    return {'id': doc.id, ...?data};
  }

  /// Get notification count by status
  Future<int> getNotificationCount({String? status}) async {
    print('[NotificationStorage] Getting notification count (status: $status)');

    final notifications = await getUserNotifications(status: status);
    return notifications.length;
  }
}
