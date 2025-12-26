import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Notifier for pre-populating chat message from quick actions
class ChatMessageNotifier extends Notifier<String?> {
  @override
  String? build() {
    return null;
  }

  void setMessage(String? message) {
    state = message;
  }
}

/// Provider for pre-populating chat message from quick actions
final chatMessageProvider = NotifierProvider<ChatMessageNotifier, String?>(() {
  return ChatMessageNotifier();
});
