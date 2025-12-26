import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:personal_ai_tracker/utils/constants.dart';
import 'storage_service.dart';

class GoogleAiService {
  GenerativeModel? _model;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final StorageService _storageService = StorageService();

  /// Initialize the Google AI model with the Firestore tool
  Future<void> initializeModel() async {
    print('[GoogleAI] Starting model initialization...');
    final apiKey = dotenv.env['GOOGLE_AI_API_KEY'];

    if (apiKey == null || apiKey.isEmpty) {
      print(
        '[GoogleAI] ERROR: GOOGLE_AI_API_KEY not found in environment variables',
      );
      throw Exception('GOOGLE_AI_API_KEY not found in environment variables');
    }

    print('[GoogleAI] API Key found: ${apiKey.substring(0, 10)}...');

    // Define tools for the AI model
    print('[GoogleAI] Creating function declarations...');

    // Tool 1: Add to test collection (legacy)
    final testTool = FunctionDeclaration(
      'add_to_test_collection',
      'Adds a document to the test collection in Firestore. '
          'Use this when the user wants to save or record something.',
      Schema(
        SchemaType.object,
        properties: {
          'message': Schema(
            SchemaType.string,
            description: 'The message or content to save',
          ),
          'data': Schema(
            SchemaType.string,
            description: 'Additional data or context (optional)',
            nullable: true,
          ),
        },
      ),
    );

    // Tool 2: Track nutrition, workout, study, or habits
    final storageTool = FunctionDeclaration(
      'track_activity',
      'Tracks user activities like nutrition (food intake), workout (exercise), study (learning), or habits. '
          'Use this when the user mentions eating food, exercising, studying, or completing habits. '
          'Automatically determines the type (nutrition/workout/study/habits) and extracts relevant information. '
          'For nutrition: extract food name, quantity, protein (g), calories, carbs (g), fats (g), unit, mealType. '
          'For workout: extract exercise name, duration (hours), sets, reps, weight (kg), caloriesBurned, intensity. '
          'For study: extract subject, duration (hours), topic, notes, difficulty. '
          'For habits: extract habitName, completed (boolean), notes, streak (days).',
      Schema(
        SchemaType.object,
        properties: {
          'type': Schema(
            SchemaType.string,
            description:
                'The type of activity: "nutrition", "workout", "study", or "habits"',
          ),
          'data': Schema(
            SchemaType.object,
            description:
                'Activity-specific data as a JSON object. Extract all relevant fields from the user message.',
            properties: {},
          ),
        },
      ),
    );

    print('[GoogleAI] Function declarations created');

    // Initialize the model with tools
    // In version 0.4.7, tools parameter accepts a list of Tool objects
    // Each Tool contains functionDeclarations
    _model = GenerativeModel(
      model: AppConstants.googleAiModel,
      apiKey: apiKey,
      tools: [
        Tool(functionDeclarations: [testTool, storageTool]),
      ],
    );
    print('[GoogleAI] Model initialized successfully with 2 tools!');
  }

  /// Check if model is initialized
  bool get isInitialized => _model != null;

  /// Send a message and handle tool calls
  /// files: List of file URLs (images or documents) to include in the message
  Future<String> sendMessage(
    String userMessage, {
    List<Content>? history,
    List<String>? fileUrls,
  }) async {
    print('[GoogleAI] sendMessage called with: "$userMessage"');
    print('[GoogleAI] History length: ${history?.length ?? 0}');

    if (_model == null) {
      print('[GoogleAI] ERROR: Model not initialized');
      throw Exception('Model not initialized. Call initializeModel() first.');
    }

    try {
      // Create chat session
      print('[GoogleAI] Starting chat session...');
      final chat = _model!.startChat(history: history ?? []);
      print('[GoogleAI] Chat session started');

      // Prepare content with text and files
      print('[GoogleAI] Preparing message content...');
      final contentParts = <Part>[];

      // Add text message
      if (userMessage.isNotEmpty) {
        contentParts.add(TextPart(userMessage));
      }

      // Add file content (images or documents)
      if (fileUrls != null && fileUrls.isNotEmpty) {
        print('[GoogleAI] Processing ${fileUrls.length} file(s)...');
        for (final fileUrl in fileUrls) {
          try {
            // Download file to check if it's an image
            final response = await http.get(Uri.parse(fileUrl));

            if (response.statusCode != 200) {
              print(
                '[GoogleAI] Failed to download file: ${response.statusCode}',
              );
              continue;
            }

            // Check content type or file extension
            final contentType = response.headers['content-type'] ?? '';
            final isImage =
                contentType.startsWith('image/') ||
                fileUrl.toLowerCase().contains(
                  RegExp(r'\.(jpg|jpeg|png|gif|webp)$'),
                );

            if (isImage) {
              // It's an image - convert to bytes
              final imageBytes = response.bodyBytes;
              print(
                '[GoogleAI] Adding image to content (${imageBytes.length} bytes)',
              );

              // Determine MIME type
              String mimeType = 'image/jpeg';
              if (contentType.isNotEmpty) {
                mimeType = contentType;
              } else if (fileUrl.toLowerCase().endsWith('.png')) {
                mimeType = 'image/png';
              } else if (fileUrl.toLowerCase().endsWith('.gif')) {
                mimeType = 'image/gif';
              } else if (fileUrl.toLowerCase().endsWith('.webp')) {
                mimeType = 'image/webp';
              }

              contentParts.add(
                DataPart(mimeType, Uint8List.fromList(imageBytes)),
              );
            } else {
              // For non-image files, we'll include the URL in text
              print('[GoogleAI] Adding file URL to text: $fileUrl');
              contentParts.add(TextPart('\n[File attached: $fileUrl]'));
            }
          } catch (e) {
            print('[GoogleAI] ERROR processing file $fileUrl: $e');
            // Continue with other files
          }
        }
      }

      // Send user message with content
      print('[GoogleAI] Sending message to AI...');
      final userContent = Content.multi(contentParts);
      final response = await chat.sendMessage(userContent);
      print('[GoogleAI] Received response from AI');
      print('[GoogleAI] Response text: ${response.text}');
      print(
        '[GoogleAI] Function calls count: ${response.functionCalls.length}',
      );

      // Check if the response contains function calls
      if (response.functionCalls.isNotEmpty) {
        print(
          '[GoogleAI] Processing ${response.functionCalls.length} function call(s)...',
        );
        // Handle function calls
        final functionResponses = <FunctionResponse>[];

        for (final functionCall in response.functionCalls) {
          print('[GoogleAI] Function call: ${functionCall.name}');
          print('[GoogleAI] Function args: ${functionCall.args}');

          if (functionCall.name == 'add_to_test_collection') {
            print('[GoogleAI] Executing add_to_test_collection function...');
            // Execute the function
            final result = await _handleAddToTestCollection(functionCall.args);
            print('[GoogleAI] Function executed successfully: $result');

            // Create function response
            functionResponses.add(
              FunctionResponse('add_to_test_collection', {
                'success': true,
                'result': result,
              }),
            );
            print('[GoogleAI] Function response created');
          } else if (functionCall.name == 'track_activity') {
            print('[GoogleAI] Executing track_activity function...');
            // Execute the function
            final result = await _handleTrackActivity(functionCall.args);
            print('[GoogleAI] Function executed successfully: $result');

            // Create function response
            functionResponses.add(
              FunctionResponse('track_activity', {
                'success': true,
                'result': result,
              }),
            );
            print('[GoogleAI] Function response created');
          }
        }

        // Send function responses back to the model
        print('[GoogleAI] Sending function responses back to model...');
        final finalResponse = await chat.sendMessage(
          Content.model([...functionResponses]),
        );
        print('[GoogleAI] Final response received: ${finalResponse.text}');

        return finalResponse.text ?? 'Document added successfully!';
      }

      // No function calls, return the response text
      print('[GoogleAI] No function calls, returning response text');
      return response.text ?? 'No response from AI';
    } catch (e, stackTrace) {
      print('[GoogleAI] ERROR in sendMessage: $e');
      print('[GoogleAI] Stack trace: $stackTrace');
      throw Exception('Error sending message: $e');
    }
  }

  /// Handle the add_to_test_collection function call
  Future<String> _handleAddToTestCollection(Map<String, dynamic> args) async {
    print('[GoogleAI] _handleAddToTestCollection called with args: $args');
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('[GoogleAI] ERROR: User not authenticated');
        throw Exception('User not authenticated');
      }

      print('[GoogleAI] User authenticated: ${user.email}');
      final message = args['message'] as String? ?? '';
      final data = args['data'] as String?;
      print('[GoogleAI] Message: $message');
      print('[GoogleAI] Data: $data');

      // Create document data
      final documentData = {
        'message': message,
        'userId': user.uid,
        'userEmail': user.email ?? '',
        'timestamp': FieldValue.serverTimestamp(),
        if (data != null) 'data': data,
      };
      print('[GoogleAI] Document data prepared: $documentData');

      // Add document to Firestore "test" collection
      print('[GoogleAI] Adding document to Firestore collection "test"...');
      await _firestore.collection('test').add(documentData);
      print('[GoogleAI] Document added successfully to Firestore');

      return 'Document added to test collection successfully';
    } catch (e, stackTrace) {
      print('[GoogleAI] ERROR in _handleAddToTestCollection: $e');
      print('[GoogleAI] Stack trace: $stackTrace');
      throw Exception('Error adding document to Firestore: $e');
    }
  }

  /// Handle the track_activity function call
  Future<String> _handleTrackActivity(Map<String, dynamic> args) async {
    print('[GoogleAI] _handleTrackActivity called with args: $args');
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('[GoogleAI] ERROR: User not authenticated');
        throw Exception('User not authenticated');
      }

      print('[GoogleAI] User authenticated: ${user.email}');

      final type = args['type'] as String?;
      final data = args['data'] as Map<String, dynamic>?;

      if (type == null || type.isEmpty) {
        throw Exception('Type is required');
      }

      if (data == null || data.isEmpty) {
        throw Exception('Data is required');
      }

      print('[GoogleAI] Type: $type');
      print('[GoogleAI] Data: $data');

      // Add to storage using StorageService
      final docId = await _storageService.addToStorage(type: type, data: data);

      print('[GoogleAI] Activity tracked successfully: $docId');

      // Return success message based on type
      String message;
      switch (type.toLowerCase()) {
        case 'nutrition':
          message = 'Nutrition data saved successfully!';
          break;
        case 'workout':
          message = 'Workout data saved successfully!';
          break;
        case 'study':
          message = 'Study session saved successfully!';
          break;
        case 'habits':
          message = 'Habit tracked successfully!';
          break;
        default:
          message = 'Activity tracked successfully!';
      }

      return message;
    } catch (e, stackTrace) {
      print('[GoogleAI] ERROR in _handleTrackActivity: $e');
      print('[GoogleAI] Stack trace: $stackTrace');
      throw Exception('Error tracking activity: $e');
    }
  }

  /// Get chat history (for maintaining conversation context)
  List<Content> getChatHistory() {
    // This can be extended to store/retrieve chat history
    return [];
  }
}
