import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Service for managing storage_type and storage collections
class StorageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get current user ID
  String? get userId => _auth.currentUser?.uid;

  /// Get or create a storage type
  Future<String> getOrCreateStorageType(String typeName) async {
    print('[StorageService] Getting or creating storage type: $typeName');
    
    // Normalize type name (lowercase, trim)
    final normalizedName = typeName.toLowerCase().trim();
    
    // Check if storage type exists
    final querySnapshot = await _firestore
        .collection('storage_type')
        .where('name', isEqualTo: normalizedName)
        .limit(1)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      final docId = querySnapshot.docs.first.id;
      print('[StorageService] Storage type exists: $docId');
      return docId;
    }

    // Create new storage type
    print('[StorageService] Creating new storage type: $normalizedName');
    final docRef = await _firestore.collection('storage_type').add({
      'name': normalizedName,
      'description': _getTypeDescription(normalizedName),
      'createdAt': FieldValue.serverTimestamp(),
    });

    print('[StorageService] Storage type created: ${docRef.id}');
    return docRef.id;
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

  /// Add data to storage collection
  Future<String> addToStorage({
    required String type,
    required Map<String, dynamic> data,
  }) async {
    print('[StorageService] Adding to storage - type: $type, data: $data');
    
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    // Get or create storage type
    final storageTypeId = await getOrCreateStorageType(type);

    // Prepare storage document
    final storageData = {
      'userId': user.uid,
      'storageTypeId': storageTypeId,
      'type': type.toLowerCase(),
      'data': data,
      'timestamp': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    };

    print('[StorageService] Adding document to storage collection');
    final docRef = await _firestore.collection('storage').add(storageData);
    print('[StorageService] Document added: ${docRef.id}');

    return docRef.id;
  }

  /// Extract nutrition data from user message
  Map<String, dynamic> extractNutritionData({
    required String food,
    int? quantity,
    double? protein,
    double? calories,
    double? carbs,
    double? fats,
    String? unit,
    String? mealType,
  }) {
    return {
      'food': food,
      if (quantity != null) 'quantity': quantity,
      if (protein != null) 'protein': protein,
      if (calories != null) 'calories': calories,
      if (carbs != null) 'carbs': carbs,
      if (fats != null) 'fats': fats,
      if (unit != null) 'unit': unit,
      if (mealType != null) 'mealType': mealType,
    };
  }

  /// Extract study data from user message
  Map<String, dynamic> extractStudyData({
    required String subject,
    double? duration,
    String? topic,
    String? notes,
    String? difficulty,
  }) {
    return {
      'subject': subject,
      if (duration != null) 'duration': duration,
      if (topic != null) 'topic': topic,
      if (notes != null) 'notes': notes,
      if (difficulty != null) 'difficulty': difficulty,
    };
  }

  /// Extract workout data from user message
  Map<String, dynamic> extractWorkoutData({
    required String exercise,
    double? duration,
    int? sets,
    int? reps,
    double? weight,
    double? caloriesBurned,
    String? intensity,
  }) {
    return {
      'exercise': exercise,
      if (duration != null) 'duration': duration,
      if (sets != null) 'sets': sets,
      if (reps != null) 'reps': reps,
      if (weight != null) 'weight': weight,
      if (caloriesBurned != null) 'caloriesBurned': caloriesBurned,
      if (intensity != null) 'intensity': intensity,
    };
  }

  /// Extract habit data from user message
  Map<String, dynamic> extractHabitData({
    required String habitName,
    bool? completed,
    String? notes,
    int? streak,
  }) {
    return {
      'habitName': habitName,
      if (completed != null) 'completed': completed,
      if (notes != null) 'notes': notes,
      if (streak != null) 'streak': streak,
    };
  }
}

