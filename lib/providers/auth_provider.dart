import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';

// Auth service provider
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

// Auth state provider
final authStateProvider = StreamProvider<User?>((ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges;
});

// Sign in provider
final signInProvider = FutureProvider.family<UserCredential?, SignInParams>((
  ref,
  params,
) async {
  final authService = ref.watch(authServiceProvider);
  return await authService.signInWithEmailAndPassword(
    email: params.email,
    password: params.password,
  );
});

class SignInParams {
  final String email;
  final String password;

  SignInParams({required this.email, required this.password});
}

// Register provider
final registerProvider = FutureProvider.family<UserCredential?, RegisterParams>(
  (ref, params) async {
    final authService = ref.watch(authServiceProvider);
    return await authService.registerWithEmailAndPassword(
      email: params.email,
      password: params.password,
    );
  },
);

class RegisterParams {
  final String email;
  final String password;

  RegisterParams({required this.email, required this.password});
}

// Sign out provider
final signOutProvider = FutureProvider<void>((ref) async {
  final authService = ref.watch(authServiceProvider);
  return await authService.signOut();
});

// Reset password provider
final resetPasswordProvider = FutureProvider.family<void, String>((
  ref,
  email,
) async {
  final authService = ref.watch(authServiceProvider);
  return await authService.resetPassword(email);
});
