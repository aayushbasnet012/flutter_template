import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../services/google_ai_service.dart';
import '../services/chat_service.dart';

/// Provider for Google AI Service instance
final googleAiServiceProvider = Provider<GoogleAiService>((ref) {
  return GoogleAiService();
});

/// Provider for checking if the model is initialized
final isModelInitializedProvider = Provider<bool>((ref) {
  final service = ref.watch(googleAiServiceProvider);
  return service.isInitialized;
});

/// Chat message model
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final List<String>? fileUrls; // URLs of attached files
  final bool isError; // Whether this is an error message
  final String? errorType; // Type of error (network, api, etc.)

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.fileUrls,
    this.isError = false,
    this.errorType,
  });
}

/// Notifier for managing chat messages
class ChatMessagesNotifier extends Notifier<List<ChatMessage>> {
  @override
  List<ChatMessage> build() {
    return [];
  }

  void addMessage(
    String text,
    bool isUser, {
    List<String>? fileUrls,
    bool isError = false,
    String? errorType,
  }) {
    state = [
      ...state,
      ChatMessage(
        text: text,
        isUser: isUser,
        timestamp: DateTime.now(),
        fileUrls: fileUrls,
        isError: isError,
        errorType: errorType,
      ),
    ];
  }

  void clearMessages() {
    state = [];
  }
}

/// State provider for chat messages
final chatMessagesProvider =
    NotifierProvider<ChatMessagesNotifier, List<ChatMessage>>(() {
      return ChatMessagesNotifier();
    });

/// Provider for Chat Service instance
final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService();
});

/// Notifier for current conversation ID
class ConversationIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    return null;
  }

  void setConversationId(String? id) {
    state = id;
  }
}

/// Provider for current conversation ID
final conversationIdProvider =
    NotifierProvider<ConversationIdNotifier, String?>(() {
      return ConversationIdNotifier();
    });

/// Notifier for current conversation title
class ConversationTitleNotifier extends Notifier<String?> {
  @override
  String? build() {
    return null;
  }

  void setTitle(String? title) {
    state = title;
  }
}

/// Provider for current conversation title
final conversationTitleProvider =
    NotifierProvider<ConversationTitleNotifier, String?>(() {
      return ConversationTitleNotifier();
    });

/// Provider for loading chat history
final chatHistoryProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((
  ref,
) async {
  final chatService = ref.read(chatServiceProvider);
  final conversationId = ref.watch(conversationIdProvider);

  if (conversationId == null) {
    return null;
  }

  return await chatService.loadConversation(conversationId);
});

/// Provider for initializing the model
final initializeModelProvider = FutureProvider.autoDispose<void>((ref) async {
  final service = ref.read(googleAiServiceProvider);
  await service.initializeModel();
});

/// Provider for sending messages with optional files
final sendMessageProvider = FutureProvider.family<String, SendMessageParams>((
  ref,
  params,
) async {
  final service = ref.read(googleAiServiceProvider);
  final messages = ref.read(chatMessagesProvider);

  // Convert chat messages to Content format for history
  // Only include messages from the current conversation
  final history = messages.map((msg) {
    if (msg.isUser) {
      if (msg.fileUrls != null && msg.fileUrls!.isNotEmpty) {
        // For messages with files, we'll reconstruct the content
        // For now, just use text - history reconstruction with files is complex
        return Content.text(msg.text);
      }
      return Content.text(msg.text);
    } else {
      return Content.model([TextPart(msg.text)]);
    }
  }).toList();

  return await service.sendMessage(
    params.message,
    history: history,
    fileUrls: params.fileUrls,
  );
});

/// Parameters for sending a message
class SendMessageParams {
  final String message;
  final List<String>? fileUrls;

  SendMessageParams({required this.message, this.fileUrls});
}
