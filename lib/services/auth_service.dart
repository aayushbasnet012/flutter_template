import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign in with email and password
  Future<UserCredential?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      // Handle other types of errors (network, API errors, etc.)
      final errorMessage = e.toString();
      if (errorMessage.contains('INVALID_LOGIN_CREDENTIALS') ||
          errorMessage.contains('invalid-credential')) {
        throw 'Invalid email or password. Please check your credentials and try again.';
      }
      if (errorMessage.contains('network') ||
          errorMessage.contains('NetworkError')) {
        throw 'Network error. Please check your internet connection and try again.';
      }
      throw 'An unexpected error occurred. Please try again.';
    }
  }

  // Register with email and password
  Future<UserCredential?> registerWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      // Handle other types of errors (network, API errors, etc.)
      final errorMessage = e.toString();
      if (errorMessage.contains('network') ||
          errorMessage.contains('NetworkError')) {
        throw 'Network error. Please check your internet connection and try again.';
      }
      throw 'An unexpected error occurred. Please try again.';
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw 'Error signing out. Please try again.';
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occurred. Please try again.';
    }
  }

  // Handle Firebase Auth exceptions
  String _handleAuthException(FirebaseAuthException e) {
    // Check error message for additional context
    final errorMessage = e.message?.toLowerCase() ?? '';

    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak. Please use a stronger password.';
      case 'email-already-in-use':
        return 'An account already exists for that email. Please sign in instead.';
      case 'invalid-email':
        return 'The email address is invalid. Please enter a valid email address.';
      case 'user-not-found':
        return 'No account found with this email. Please check your email or sign up.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-credential':
      case 'invalid-verification-code':
      case 'invalid-verification-id':
        return 'Invalid credentials. Please check your email and password and try again.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled. Please contact support.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection and try again.';
      case 'requires-recent-login':
        return 'This operation requires recent authentication. Please sign out and sign in again.';
      case 'credential-already-in-use':
        return 'This credential is already associated with a different account.';
      case 'invalid-action-code':
        return 'The action code is invalid or has expired.';
      case 'expired-action-code':
        return 'The action code has expired. Please request a new one.';
      default:
        // Check if the error message contains specific error codes
        if (errorMessage.contains('invalid_login_credentials') ||
            errorMessage.contains('invalid-credential')) {
          return 'Invalid email or password. Please check your credentials and try again.';
        }
        if (errorMessage.contains('network') ||
            errorMessage.contains('networkerror')) {
          return 'Network error. Please check your internet connection and try again.';
        }
        // Return a user-friendly message or the original message if available
        return e.message?.isNotEmpty == true
            ? e.message!
            : 'An authentication error occurred. Please try again.';
    }
  }
}
