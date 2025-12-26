import 'package:flutter/material.dart';

/// Helper utility functions
class Helpers {
  /// Shows a snackbar message
  static void showSnackBar(
    BuildContext context, {
    required String message,
    Color? backgroundColor,
    Duration duration = const Duration(seconds: 4),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        duration: duration,
      ),
    );
  }

  /// Shows success snackbar
  static void showSuccess(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
  }) {
    showSnackBar(
      context,
      message: message,
      backgroundColor: Colors.green,
      duration: duration,
    );
  }

  /// Shows error snackbar
  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    showSnackBar(
      context,
      message: message,
      backgroundColor: Colors.red,
      duration: duration,
    );
  }

  /// Formats email for display (masks part of email)
  static String maskEmail(String email) {
    if (email.isEmpty) return email;

    final parts = email.split('@');
    if (parts.length != 2) return email;

    final username = parts[0];
    final domain = parts[1];

    if (username.length <= 2) {
      return '${username[0]}***@$domain';
    }

    return '${username.substring(0, 2)}***@$domain';
  }

  /// Gets initials from name or email
  static String getInitials(String? nameOrEmail) {
    if (nameOrEmail == null || nameOrEmail.isEmpty) {
      return 'U';
    }

    // If it's an email, use the part before @
    final text = nameOrEmail.contains('@')
        ? nameOrEmail.split('@')[0]
        : nameOrEmail;

    // Get first character, uppercase
    return text.substring(0, 1).toUpperCase();
  }

  /// Truncates text with ellipsis
  static String truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }
}
