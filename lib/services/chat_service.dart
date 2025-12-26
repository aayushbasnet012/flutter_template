import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Service for managing chat conversations
class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get current user ID
  String? get userId => _auth.currentUser?.uid;

  /// Create a new conversation
  Future<String> createConversation({String? title}) async {
    print('[ChatService] Creating new conversation');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final conversationId = DateTime.now().millisecondsSinceEpoch.toString();
    final conversationData = {
      'userId': user.uid,
      'title': title ?? 'New Chat',
      'time': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'messages': <Map<String, dynamic>>[],
    };

    print('[ChatService] Adding conversation to Firestore');
    await _firestore
        .collection('conversations')
        .doc(conversationId)
        .set(conversationData);
    print('[ChatService] Conversation created: $conversationId');

    return conversationId;
  }

  /// Add a message to a conversation
  Future<void> addMessage({
    required String conversationId,
    required String message,
    required bool isUser,
    List<String>? fileUrls,
  }) async {
    print('[ChatService] Adding message to conversation: $conversationId');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final messageData = {
      'user': isUser ? user.uid : 'system',
      'message': message,
      if (fileUrls != null && fileUrls.isNotEmpty) 'fileUrls': fileUrls,
    };

    // Use arrayUnion to add message to the array
    await _firestore.collection('conversations').doc(conversationId).update({
      'messages': FieldValue.arrayUnion([messageData]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    print('[ChatService] Message added to conversation');
  }

  /// Update conversation title
  Future<void> updateConversationTitle({
    required String conversationId,
    required String title,
  }) async {
    print('[ChatService] Updating conversation title: $title');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    await _firestore.collection('conversations').doc(conversationId).update({
      'title': title,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    print('[ChatService] Conversation title updated');
  }

  /// Load a conversation by ID
  Future<Map<String, dynamic>?> loadConversation(String conversationId) async {
    print('[ChatService] Loading conversation: $conversationId');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final doc = await _firestore
        .collection('conversations')
        .doc(conversationId)
        .get();

    if (!doc.exists) {
      print('[ChatService] Conversation not found');
      return null;
    }

    final data = doc.data() as Map<String, dynamic>;

    // Verify user owns this conversation
    if (data['userId'] != user.uid) {
      throw Exception('Unauthorized access to conversation');
    }

    print(
      '[ChatService] Conversation loaded: ${data['messages']?.length ?? 0} messages',
    );
    return {'id': doc.id, ...data};
  }

  /// Get the latest conversation for the current user
  Future<Map<String, dynamic>?> getLatestConversation() async {
    print('[ChatService] Getting latest conversation');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    // First get all conversations for user, then sort in memory
    // This avoids requiring a Firestore index
    final querySnapshot = await _firestore
        .collection('conversations')
        .where('userId', isEqualTo: user.uid)
        .get();

    if (querySnapshot.docs.isEmpty) {
      print('[ChatService] No previous conversations found');
      return null;
    }

    // Sort by updatedAt in memory
    final sortedDocs = querySnapshot.docs.toList()
      ..sort((a, b) {
        final aTime = a.data()['updatedAt'] as Timestamp?;
        final bTime = b.data()['updatedAt'] as Timestamp?;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });

    final doc = sortedDocs.first;

    final data = doc.data();
    print('[ChatService] Latest conversation found: ${doc.id}');

    return {'id': doc.id, ...data};
  }

  /// Get all conversations for the current user
  Future<List<Map<String, dynamic>>> getAllConversations() async {
    print('[ChatService] Getting all conversations');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    // Get all conversations and sort in memory to avoid index requirement
    final querySnapshot = await _firestore
        .collection('conversations')
        .where('userId', isEqualTo: user.uid)
        .get();

    // Sort by updatedAt in memory
    final sortedDocs = querySnapshot.docs.toList()
      ..sort((a, b) {
        final aTime = a.data()['updatedAt'] as Timestamp?;
        final bTime = b.data()['updatedAt'] as Timestamp?;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });

    print('[ChatService] Found ${sortedDocs.length} conversations');

    return sortedDocs.map((doc) {
      final data = doc.data();
      final messages = data['messages'] as List<dynamic>? ?? [];
      return {'id': doc.id, ...data, 'messageCount': messages.length};
    }).toList();
  }

  /// Delete a conversation
  Future<void> deleteConversation(String conversationId) async {
    print('[ChatService] Deleting conversation: $conversationId');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    // Verify ownership before deleting
    final doc = await _firestore
        .collection('conversations')
        .doc(conversationId)
        .get();

    if (!doc.exists) {
      throw Exception('Conversation not found');
    }

    final data = doc.data();
    if (data?['userId'] != user.uid) {
      throw Exception('Unauthorized: Cannot delete this conversation');
    }

    await _firestore.collection('conversations').doc(conversationId).delete();

    print('[ChatService] Conversation deleted');
  }
}
