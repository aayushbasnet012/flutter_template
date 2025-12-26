import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/auth_provider.dart';
import '../../providers/google_ai_provider.dart';
import '../../providers/google_ai_provider.dart'
    show ChatMessage, SendMessageParams;
import '../../services/file_storage_service.dart';
import '../help/help_support_screen.dart';
import '../settings/settings_screen.dart';
import '../notifications/notifications_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../analytics/analytics_screen.dart';
import '../../providers/notification_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/chat_message_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  /// Navigate to chat tab (index 2)
  void navigateToChatTab() {
    setState(() {
      _currentIndex = 2;
    });
  }

  late final List<Widget> _pages = [
    const DashboardScreen(),
    const NotificationsScreen(),
    const ChatPage(),
    const AnalyticsScreen(),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final user = authState.value;
    final conversationTitle = ref.watch(conversationTitleProvider);

    // Watch navigation provider to handle tab changes from other screens
    final navigationIndex = ref.watch(navigationIndexProvider);
    if (navigationIndex != _currentIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _currentIndex = navigationIndex;
          });
        }
      });
    }

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: _currentIndex == 2 && conversationTitle != null
            ? GestureDetector(
                onTap: () => _showEditTitleDialog(context),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        conversationTitle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.edit,
                      size: 16,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ],
                ),
              )
            : const Text('Personal AI Tracker'),
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () {
            _scaffoldKey.currentState?.openDrawer();
          },
        ),
        actions: _currentIndex == 2
            ? [
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _createNewChat(context),
                  tooltip: 'New Chat',
                ),
                IconButton(
                  icon: const Icon(Icons.history),
                  onPressed: () => _showConversationHistory(context),
                  tooltip: 'View chat history',
                ),
              ]
            : null,
      ),
      drawer: _buildDrawer(context, user),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          // Update navigation provider to keep it in sync
          ref.read(navigationIndexProvider.notifier).setIndex(index);
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: 'Notifications',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: 'Analytics',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  void _createNewChat(BuildContext context) async {
    try {
      // Clear current conversation state - don't create a conversation yet
      ref.read(conversationIdProvider.notifier).setConversationId(null);
      ref.read(conversationTitleProvider.notifier).setTitle('New Chat');
      ref.read(chatMessagesProvider.notifier).clearMessages();

      // Clear message controller if we have access to it
      // The chat page will handle clearing its own controller

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('New chat started'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting new chat: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _showConversationHistory(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => const ConversationHistorySheet(),
    );
  }

  Future<void> _showEditTitleDialog(BuildContext context) async {
    final currentTitle = ref.read(conversationTitleProvider) ?? 'New Chat';
    final conversationId = ref.read(conversationIdProvider);
    final titleController = TextEditingController(text: currentTitle);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Chat Title'),
        content: TextField(
          controller: titleController,
          decoration: const InputDecoration(
            hintText: 'Enter chat title',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
          maxLength: 50,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, titleController.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && conversationId != null) {
      try {
        final chatService = ref.read(chatServiceProvider);
        await chatService.updateConversationTitle(
          conversationId: conversationId,
          title: result,
        );
        ref.read(conversationTitleProvider.notifier).setTitle(result);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Title updated'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating title: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildDrawer(BuildContext context, User? user) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Text(
                    user?.email?.substring(0, 1).toUpperCase() ?? 'U',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.email ?? 'User',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Home'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.help),
            title: const Text('Help & Support'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HelpSupportScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Notifications'),
            trailing: Consumer(
              builder: (context, ref, child) {
                final countAsync = ref.watch(notificationCountProvider);
                return countAsync.when(
                  data: (count) {
                    if (count > 0) {
                      return Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          count > 99 ? '99+' : count.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                );
              },
            ),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationsScreen(),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              await _handleLogout(context);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    AwesomeDialog(
      context: context,
      dialogType: DialogType.warning,
      animType: AnimType.scale,
      title: 'Logout',
      desc: 'Are you sure you want to logout?',
      btnCancelText: 'Cancel',
      btnCancelOnPress: () {},
      btnOkText: 'Logout',
      btnOkColor: Colors.red,
      btnOkOnPress: () async {
        try {
          await ref.read(signOutProvider.future);
          if (context.mounted) {
            AwesomeDialog(
              context: context,
              dialogType: DialogType.success,
              animType: AnimType.scale,
              title: 'Success',
              desc: 'Signed out successfully',
              btnOkText: 'OK',
              btnOkOnPress: () {},
            ).show();
          }
        } catch (e) {
          if (context.mounted) {
            AwesomeDialog(
              context: context,
              dialogType: DialogType.error,
              animType: AnimType.scale,
              title: 'Error',
              desc: 'Error signing out: $e',
              btnOkText: 'OK',
              btnOkOnPress: () {},
            ).show();
          }
        }
      },
      buttonsTextStyle: const TextStyle(fontSize: 16),
      buttonsBorderRadius: BorderRadius.circular(12),
    ).show();
  }
}

// Dashboard page is now in lib/screens/dashboard/dashboard_screen.dart

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.task,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Tasks',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your tasks will appear here',
              style: TextStyle(fontSize: 16, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// AnalyticsPage is now in lib/screens/analytics/analytics_screen.dart

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({super.key});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isInitialized = false;
  bool _isLoading = false;
  bool _isInitializing = false;
  bool _isLoadingHistory = false;
  String? _currentConversationId;
  List<String> _attachedFiles = []; // URLs of attached files
  SendMessageParams? _lastFailedMessage; // Last failed message for retry

  @override
  void initState() {
    super.initState();
    // Initialize the model and load history when the page loads
    _initializeTool();
    _loadChatHistory();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Check if there's a pre-populated message from quick actions
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final preMessage = ref.read(chatMessageProvider);
      if (preMessage != null && preMessage.isNotEmpty && mounted) {
        _messageController.text = preMessage;
        // Clear the provider so it doesn't populate again
        ref.read(chatMessageProvider.notifier).setMessage(null);
      }

      // If no conversation ID is set, ensure we start fresh
      final convId = ref.read(conversationIdProvider);
      if (convId == null && _currentConversationId == null) {
        // Clear any existing messages and start fresh
        ref.read(chatMessagesProvider.notifier).clearMessages();
        ref.read(conversationTitleProvider.notifier).setTitle('New Chat');
        _messageController.clear();
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeTool() async {
    print('[ChatPage] Auto-initializing tool on page load...');
    if (_isInitializing) return;

    setState(() {
      _isInitializing = true;
    });

    try {
      print('[ChatPage] Calling initializeModelProvider...');
      await ref.read(initializeModelProvider.future);
      print('[ChatPage] Model initialized successfully');

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _isInitializing = false;
        });
        print('[ChatPage] State updated: _isInitialized = true');
      }
    } catch (e, stackTrace) {
      print('[ChatPage] ERROR initializing tool: $e');
      print('[ChatPage] Stack trace: $stackTrace');

      if (mounted) {
        setState(() {
          _isInitializing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error initializing AI: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _loadChatHistory() async {
    print('[ChatPage] Loading chat history...');
    if (_isLoadingHistory) return;

    setState(() {
      _isLoadingHistory = true;
    });

    try {
      // Check if there's an explicit conversation ID to load
      final existingConvId = ref.read(conversationIdProvider);

      if (existingConvId != null) {
        // Load the specific conversation
        print('[ChatPage] Loading conversation: $existingConvId');
        final chatService = ref.read(chatServiceProvider);
        final conversation = await chatService.loadConversation(existingConvId);

        if (conversation != null) {
          _currentConversationId = existingConvId;
          final title = conversation['title'] as String? ?? 'New Chat';
          ref.read(conversationTitleProvider.notifier).setTitle(title);

          // Load messages from conversation
          final messages = conversation['messages'] as List<dynamic>? ?? [];
          print('[ChatPage] Loaded ${messages.length} messages from history');

          // Convert to ChatMessage and add to provider
          if (messages.isNotEmpty && mounted) {
            // Clear existing messages and add history
            ref.read(chatMessagesProvider.notifier).clearMessages();

            for (final msg in messages) {
              final msgMap = msg as Map<String, dynamic>;
              final messageText = msgMap['message'] as String? ?? '';
              final userId = msgMap['user'] as String?;
              final currentUserId = _auth.currentUser?.uid;
              final isUser = userId == currentUserId;
              final fileUrls = (msgMap['fileUrls'] as List<dynamic>?)
                  ?.map((e) => e as String)
                  .toList();

              ref
                  .read(chatMessagesProvider.notifier)
                  .addMessage(messageText, isUser, fileUrls: fileUrls);
            }

            // Scroll to bottom after loading
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _scrollToBottom();
            });
          }
        }
      } else {
        // No conversation ID - start fresh
        print('[ChatPage] No conversation ID - starting fresh chat');
        ref.read(conversationTitleProvider.notifier).setTitle('New Chat');
        ref.read(chatMessagesProvider.notifier).clearMessages();
        _currentConversationId = null;
      }
    } catch (e, stackTrace) {
      print('[ChatPage] ERROR loading chat history: $e');
      print('[ChatPage] Stack trace: $stackTrace');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingHistory = false;
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    print('[ChatPage] _sendMessage called with: "$message"');
    print('[ChatPage] _isInitialized: $_isInitialized');

    if (message.isEmpty && _attachedFiles.isEmpty) {
      print('[ChatPage] Message and files are empty, returning');
      return;
    }

    if (!_isInitialized) {
      print('[ChatPage] Tool not initialized, returning');
      return;
    }

    final chatService = ref.read(chatServiceProvider);

    // Get or create conversation ID
    // Check provider first, then local state
    final providerConvId = ref.read(conversationIdProvider);
    if (_currentConversationId == null && providerConvId != null) {
      _currentConversationId = providerConvId;
      print(
        '[ChatPage] Using conversation ID from provider: $_currentConversationId',
      );
    } else if (_currentConversationId == null) {
      // Create new conversation
      _currentConversationId = await chatService.createConversation();
      ref.read(conversationTitleProvider.notifier).setTitle('New Chat');
      ref
          .read(conversationIdProvider.notifier)
          .setConversationId(_currentConversationId);
      print('[ChatPage] Created new conversation ID: $_currentConversationId');
    }

    // Add user message to chat
    print('[ChatPage] Adding user message to chat');
    ref
        .read(chatMessagesProvider.notifier)
        .addMessage(
          message.isEmpty ? '[Files attached]' : message,
          true,
          fileUrls: _attachedFiles.isNotEmpty ? _attachedFiles : null,
        );

    // Save user message to Firestore
    try {
      await chatService.addMessage(
        conversationId: _currentConversationId!,
        message: message.isEmpty ? '[Files attached]' : message,
        isUser: true,
        fileUrls: _attachedFiles.isNotEmpty ? _attachedFiles : null,
      );
      print('[ChatPage] User message saved to Firestore');
    } catch (e) {
      print('[ChatPage] ERROR saving user message: $e');
      // Show warning but don't block - message is already in UI
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Message sent, but failed to save to history'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }

    final filesToSend = List<String>.from(_attachedFiles);
    _messageController.clear();
    setState(() {
      _attachedFiles = [];
    });

    // Scroll to bottom
    _scrollToBottom();

    setState(() {
      _isLoading = true;
    });
    print('[ChatPage] Loading state set to true');

    // Store message params for potential retry
    final messageParams = SendMessageParams(
      message: message.isEmpty ? 'Please analyze the attached files.' : message,
      fileUrls: filesToSend.isNotEmpty ? filesToSend : null,
    );
    _lastFailedMessage = messageParams;

    try {
      print('[ChatPage] Calling sendMessageProvider...');
      final response = await ref.read(
        sendMessageProvider(messageParams).future,
      );
      print('[ChatPage] Received response: "$response"');

      // Clear error state on success
      _lastFailedMessage = null;

      // Add AI response to chat
      print('[ChatPage] Adding AI response to chat');
      ref.read(chatMessagesProvider.notifier).addMessage(response, false);

      // Save AI response to Firestore
      try {
        await chatService.addMessage(
          conversationId: _currentConversationId!,
          message: response,
          isUser: false,
        );
        print('[ChatPage] AI response saved to Firestore');
      } catch (e) {
        print('[ChatPage] ERROR saving AI response: $e');
        // Non-critical error - response is already shown
      }

      if (mounted) {
        _scrollToBottom();
      }
    } catch (e, stackTrace) {
      print('[ChatPage] ERROR in _sendMessage: $e');
      print('[ChatPage] Stack trace: $stackTrace');

      // Parse error and show user-friendly message
      final errorMessage = _parseErrorMessage(e);

      // Add error message to chat
      ref
          .read(chatMessagesProvider.notifier)
          .addMessage(
            errorMessage,
            false,
            isError: true,
            errorType: _getErrorType(e),
          );

      // Show error snackbar with retry option
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () {
                if (_lastFailedMessage != null) {
                  _retryLastMessage();
                }
              },
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        print('[ChatPage] Loading state set to false');
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatMessagesProvider);
    final isModelInit = ref.watch(isModelInitializedProvider);
    final conversationId = ref.watch(conversationIdProvider);

    // Update local conversation ID from provider
    if (conversationId != null && _currentConversationId != conversationId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _currentConversationId = conversationId;
          });
        }
      });
    }

    // Update local state when model is initialized
    if (isModelInit && !_isInitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _isInitialized = true;
          });
        }
      });
    }

    // Show loading screen while initializing
    if (_isInitializing || !_isInitialized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text(
              _isInitializing ? 'Initializing AI...' : 'Loading chat...',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Chat Messages
        Expanded(
          child: messages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 64,
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Start a conversation',
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Try: "I ate 4 eggs today" or "I studied 2 hours on AI"',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return _buildMessageBubble(message, context);
                  },
                ),
        ),

        // Loading indicator
        if (_isLoading && messages.isNotEmpty)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text('AI is thinking...'),
              ],
            ),
          ),

        // Attached files preview
        if (_attachedFiles.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _attachedFiles.length,
              itemBuilder: (context, index) {
                final fileUrl = _attachedFiles[index];
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey),
                  ),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          fileUrl,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Icon(Icons.insert_drive_file),
                            );
                          },
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _attachedFiles.removeAt(index);
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

        // Message Input
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: Row(
              children: [
                IconButton(
                  onPressed: _isLoading ? null : _pickImage,
                  icon: const Icon(Icons.image),
                  tooltip: 'Pick image',
                ),
                IconButton(
                  onPressed: _isLoading ? null : _pickFile,
                  icon: const Icon(Icons.attach_file),
                  tooltip: 'Pick file',
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _isLoading ? null : _sendMessage,
                  icon: const Icon(Icons.send),
                  style: IconButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickImage() async {
    if (kIsWeb) {
      // On web, use file picker instead
      await _pickFile();
      return;
    }

    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image != null) {
        await _uploadAndAttachFile(File(image.path), 'image');
      }
    } catch (e) {
      print('[ChatPage] ERROR picking image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickFile() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: kIsWeb, // On web, we need file data
      );

      if (result != null) {
        if (kIsWeb) {
          // Handle web file upload
          final file = result.files.single;
          if (file.bytes != null) {
            await _uploadAndAttachFileFromBytes(
              file.bytes!,
              file.name,
              file.extension ?? '',
            );
          }
        } else {
          // Handle mobile file upload
          if (result.files.single.path != null) {
            await _uploadAndAttachFile(File(result.files.single.path!), 'file');
          }
        }
      }
    } catch (e) {
      print('[ChatPage] ERROR picking file: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _uploadAndAttachFile(File file, String type) async {
    try {
      setState(() {
        _isLoading = true;
      });

      final fileStorageService = FileStorageService();
      final fileName = fileStorageService.generateFileName(
        file.path.split('/').last,
      );
      final folder = type == 'image' ? 'images' : 'files';

      final downloadUrl = await fileStorageService.uploadFile(
        file: file,
        fileName: fileName,
        folder: folder,
      );

      setState(() {
        _attachedFiles.add(downloadUrl);
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File uploaded successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('[ChatPage] ERROR uploading file: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _uploadAndAttachFileFromBytes(
    List<int> bytes,
    String fileName,
    String extension,
  ) async {
    try {
      setState(() {
        _isLoading = true;
      });

      final fileStorageService = FileStorageService();
      final generatedFileName = fileStorageService.generateFileName(fileName);
      final folder = fileStorageService.isImage(fileName) ? 'images' : 'files';

      final downloadUrl = await fileStorageService.uploadImageFromBytes(
        bytes: bytes,
        fileName: generatedFileName,
        folder: folder,
      );

      setState(() {
        _attachedFiles.add(downloadUrl);
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File uploaded successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('[ChatPage] ERROR uploading file from bytes: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Parse error message to user-friendly format
  String _parseErrorMessage(dynamic error) {
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('network') || errorString.contains('connection')) {
      return 'Network error: Please check your internet connection and try again.';
    } else if (errorString.contains('timeout')) {
      return 'Request timed out. Please try again.';
    } else if (errorString.contains('permission') ||
        errorString.contains('unauthorized')) {
      return 'Permission denied. Please check your authentication.';
    } else if (errorString.contains('quota') || errorString.contains('limit')) {
      return 'API quota exceeded. Please try again later.';
    } else if (errorString.contains('model not initialized')) {
      return 'AI model not ready. Please wait a moment and try again.';
    } else if (errorString.contains('invalid') ||
        errorString.contains('malformed')) {
      return 'Invalid request. Please check your message and try again.';
    } else {
      return 'An error occurred: ${error.toString().split(':').last.trim()}';
    }
  }

  /// Get error type from exception
  String? _getErrorType(dynamic error) {
    final errorString = error.toString().toLowerCase();
    if (errorString.contains('network') || errorString.contains('connection')) {
      return 'network';
    } else if (errorString.contains('timeout')) {
      return 'timeout';
    } else if (errorString.contains('permission') ||
        errorString.contains('unauthorized')) {
      return 'auth';
    } else if (errorString.contains('quota') || errorString.contains('limit')) {
      return 'quota';
    } else if (errorString.contains('model not initialized')) {
      return 'initialization';
    } else {
      return 'unknown';
    }
  }

  /// Retry last failed message
  Future<void> _retryLastMessage() async {
    if (_lastFailedMessage == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await ref.read(
        sendMessageProvider(_lastFailedMessage!).future,
      );

      // Remove error message and add successful response
      final messages = ref.read(chatMessagesProvider);
      if (messages.isNotEmpty && messages.last.isError) {
        ref.read(chatMessagesProvider.notifier).clearMessages();
        for (var i = 0; i < messages.length - 1; i++) {
          ref
              .read(chatMessagesProvider.notifier)
              .addMessage(
                messages[i].text,
                messages[i].isUser,
                fileUrls: messages[i].fileUrls,
              );
        }
      }

      ref.read(chatMessagesProvider.notifier).addMessage(response, false);
      _lastFailedMessage = null;

      if (mounted) {
        _scrollToBottom();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message sent successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      final errorMessage = _parseErrorMessage(e);
      ref
          .read(chatMessagesProvider.notifier)
          .addMessage(
            errorMessage,
            false,
            isError: true,
            errorType: _getErrorType(e),
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Retry failed: $errorMessage'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildMessageBubble(ChatMessage message, BuildContext context) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: message.isError
              ? Colors.red.shade100
              : message.isUser
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: message.isError
              ? Border.all(color: Colors.red, width: 1)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Display attached files (images)
            if (message.fileUrls != null && message.fileUrls!.isNotEmpty)
              ...message.fileUrls!.map((fileUrl) {
                final isImage = fileUrl.toLowerCase().contains(
                  RegExp(r'\.(jpg|jpeg|png|gif|webp)$'),
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: isImage
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            fileUrl,
                            width: 200,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 200,
                                height: 100,
                                color: Colors.grey[300],
                                child: const Center(
                                  child: Icon(Icons.broken_image),
                                ),
                              );
                            },
                          ),
                        )
                      : GestureDetector(
                          onTap: () {
                            // Open file URL
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.insert_drive_file),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'File attached',
                                    style: TextStyle(
                                      color: message.isUser
                                          ? Colors.white
                                          : Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                );
              }).toList(),
            // Display message text
            if (message.text.isNotEmpty && message.text != '[Files attached]')
              Row(
                children: [
                  if (message.isError) ...[
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      message.text,
                      style: TextStyle(
                        color: message.isError
                            ? Colors.red.shade900
                            : message.isUser
                            ? Colors.white
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 16,
                        fontStyle: message.isError
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),
                  ),
                ],
              ),
            if (message.text.isNotEmpty && message.text != '[Files attached]')
              const SizedBox(height: 4),
            Text(
              _formatTime(message.timestamp),
              style: TextStyle(
                color: message.isUser
                    ? Colors.white70
                    : Theme.of(
                        context,
                      ).colorScheme.onSurfaceVariant.withOpacity(0.6),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    }
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Profile',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your profile information will appear here',
              style: TextStyle(fontSize: 16, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Conversation History Bottom Sheet
class ConversationHistorySheet extends ConsumerStatefulWidget {
  const ConversationHistorySheet({super.key});

  @override
  ConsumerState<ConversationHistorySheet> createState() =>
      _ConversationHistorySheetState();
}

class _ConversationHistorySheetState
    extends ConsumerState<ConversationHistorySheet> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _conversations = [];

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final chatService = ref.read(chatServiceProvider);
      final conversations = await chatService.getAllConversations();

      // Transform conversations for display
      final displayConversations = conversations.map((conv) {
        final messages = conv['messages'] as List<dynamic>? ?? [];
        String firstMessage = '';
        if (messages.isNotEmpty) {
          final firstMsg = messages.first as Map<String, dynamic>?;
          firstMessage = firstMsg?['message'] as String? ?? '';
        }

        return {
          'id': conv['id'],
          'title': conv['title'] as String? ?? 'New Chat',
          'preview': firstMessage,
          'timestamp':
              conv['updatedAt'] as Timestamp? ?? conv['time'] as Timestamp?,
          'messageCount': messages.length,
        };
      }).toList();

      setState(() {
        _conversations = displayConversations;
        _isLoading = false;
      });
    } catch (e) {
      print('[ConversationHistory] ERROR loading conversations: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadConversation(String conversationId) async {
    print('[ConversationHistory] Loading conversation: $conversationId');

    try {
      final chatService = ref.read(chatServiceProvider);
      final conversation = await chatService.loadConversation(conversationId);

      if (conversation == null) {
        throw Exception('Conversation not found');
      }

      final messages = conversation['messages'] as List<dynamic>? ?? [];
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;

      // Clear current messages and load conversation
      ref.read(chatMessagesProvider.notifier).clearMessages();
      for (final msg in messages) {
        final msgMap = msg as Map<String, dynamic>;
        final messageText = msgMap['message'] as String? ?? '';
        final userId = msgMap['user'] as String?;
        final isUser = userId == currentUserId;
        final fileUrls = (msgMap['fileUrls'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList();

        ref
            .read(chatMessagesProvider.notifier)
            .addMessage(messageText, isUser, fileUrls: fileUrls);
      }

      // Update conversation ID
      ref
          .read(conversationIdProvider.notifier)
          .setConversationId(conversationId);

      // Close the sheet
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      print('[ConversationHistory] ERROR loading conversation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading conversation: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _startNewConversation() async {
    print('[ConversationHistory] Starting new conversation');

    // Clear current conversation - don't create one yet
    ref.read(chatMessagesProvider.notifier).clearMessages();
    ref.read(conversationIdProvider.notifier).setConversationId(null);
    ref.read(conversationTitleProvider.notifier).setTitle('New Chat');

    // Close the sheet
    if (mounted) {
      Navigator.pop(context);
    }
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown';
    final date = timestamp.toDate();
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Chat History',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _startNewConversation,
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('New Chat'),
                  ),
                ],
              ),
            ),

            const Divider(),

            // Conversations list
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _conversations.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No chat history',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Start a conversation to see it here',
                            style: Theme.of(
                              context,
                            ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(8),
                      itemCount: _conversations.length,
                      itemBuilder: (context, index) {
                        final conv = _conversations[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primary,
                            child: const Icon(Icons.chat, color: Colors.white),
                          ),
                          title: Text(
                            conv['title'] as String? ?? 'New Chat',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if ((conv['preview'] as String?)?.isNotEmpty ==
                                  true)
                                Text(
                                  conv['preview'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              if ((conv['preview'] as String?)?.isNotEmpty ==
                                  true)
                                const SizedBox(height: 2),
                              Text(
                                '${conv['messageCount']} messages • ${_formatTimestamp(conv['timestamp'] as Timestamp?)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              final chatService = ref.read(chatServiceProvider);
                              await chatService.deleteConversation(
                                conv['id'] as String,
                              );
                              _loadConversations();
                            },
                            tooltip: 'Delete conversation',
                          ),
                          onTap: () => _loadConversation(conv['id'] as String),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
