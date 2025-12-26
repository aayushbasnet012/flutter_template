import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Service for handling file uploads to Firebase Storage
class FileStorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Upload a file to Firebase Storage
  /// Returns the download URL
  Future<String> uploadFile({
    required File file,
    required String fileName,
    String? folder,
  }) async {
    print('[FileStorage] Uploading file: $fileName');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    try {
      // Create storage path
      final path = folder != null
          ? 'users/${user.uid}/$folder/$fileName'
          : 'users/${user.uid}/files/$fileName';

      // Upload file
      final ref = _storage.ref().child(path);
      final uploadTask = ref.putFile(file);

      // Wait for upload to complete
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      print('[FileStorage] File uploaded successfully: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      print('[FileStorage] ERROR uploading file: $e');
      throw Exception('Error uploading file: $e');
    }
  }

  /// Upload image from bytes
  Future<String> uploadImageFromBytes({
    required List<int> bytes,
    required String fileName,
    String? folder,
  }) async {
    print('[FileStorage] Uploading image from bytes: $fileName');

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    try {
      // Create storage path
      final path = folder != null
          ? 'users/${user.uid}/$folder/$fileName'
          : 'users/${user.uid}/images/$fileName';

      // Determine content type based on file extension
      String contentType = 'image/jpeg';
      final extension = fileName.toLowerCase().split('.').last;
      switch (extension) {
        case 'png':
          contentType = 'image/png';
          break;
        case 'gif':
          contentType = 'image/gif';
          break;
        case 'webp':
          contentType = 'image/webp';
          break;
        case 'bmp':
          contentType = 'image/bmp';
          break;
        case 'jpg':
        case 'jpeg':
        default:
          contentType = 'image/jpeg';
      }

      // Upload file with proper metadata
      final ref = _storage.ref().child(path);
      final uploadTask = ref.putData(
        Uint8List.fromList(bytes),
        SettableMetadata(
          contentType: contentType,
          cacheControl: 'public, max-age=31536000',
        ),
      );

      // Wait for upload to complete
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      print('[FileStorage] Image uploaded successfully: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      print('[FileStorage] ERROR uploading image: $e');

      // Provide more helpful error message for CORS issues
      if (kIsWeb && e.toString().toLowerCase().contains('cors')) {
        throw Exception(
          'CORS error: Please configure CORS in Firebase Storage. '
          'Go to Firebase Console > Storage > Rules and add CORS configuration.',
        );
      }

      throw Exception('Error uploading image: $e');
    }
  }

  /// Download file from URL to temporary file
  Future<File> downloadFile(String url) async {
    print('[FileStorage] Downloading file from: $url');

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Failed to download file: ${response.statusCode}');
      }

      // Get temporary directory
      final tempDir = await getTemporaryDirectory();
      final fileName = url.split('/').last.split('?').first;
      final file = File('${tempDir.path}/$fileName');

      // Write file
      await file.writeAsBytes(response.bodyBytes);

      print('[FileStorage] File downloaded successfully: ${file.path}');
      return file;
    } catch (e) {
      print('[FileStorage] ERROR downloading file: $e');
      throw Exception('Error downloading file: $e');
    }
  }

  /// Delete file from Firebase Storage
  Future<void> deleteFile(String url) async {
    print('[FileStorage] Deleting file: $url');

    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
      print('[FileStorage] File deleted successfully');
    } catch (e) {
      print('[FileStorage] ERROR deleting file: $e');
      throw Exception('Error deleting file: $e');
    }
  }

  /// Get file extension from path
  String getFileExtension(String path) {
    return path.split('.').last.toLowerCase();
  }

  /// Check if file is an image
  bool isImage(String path) {
    final ext = getFileExtension(path);
    return ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'].contains(ext);
  }

  /// Generate unique file name
  String generateFileName(String originalName) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${timestamp}_$originalName';
  }
}
