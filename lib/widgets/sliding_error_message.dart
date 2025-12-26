import 'package:flutter/material.dart';

class SlidingErrorMessage extends StatelessWidget {
  final String message;
  final Color? backgroundColor;
  final Color? textColor;
  final double opacity;
  final Duration animationDuration;

  const SlidingErrorMessage({
    super.key,
    required this.message,
    this.backgroundColor,
    this.textColor,
    this.opacity = 0.9,
    this.animationDuration = const Duration(milliseconds: 600),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: -1.0, end: 0.0),
      duration: animationDuration,
      curve: Curves.easeOut,
      builder: (context, value, child) {
        final screenWidth = MediaQuery.of(context).size.width;
        return Transform.translate(
          offset: Offset(0, value * 100),
          child: Opacity(
            opacity: opacity,
            child: Center(
              child: SizedBox(
                width: screenWidth * 0.8,
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: backgroundColor ?? Colors.red,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: textColor ?? Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Success message variant
class SlidingSuccessMessage extends StatelessWidget {
  final String message;
  final Color? backgroundColor;
  final Color? textColor;
  final double opacity;
  final Duration animationDuration;

  const SlidingSuccessMessage({
    super.key,
    required this.message,
    this.backgroundColor,
    this.textColor,
    this.opacity = 0.9,
    this.animationDuration = const Duration(milliseconds: 600),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: -1.0, end: 0.0),
      duration: animationDuration,
      curve: Curves.easeOut,
      builder: (context, value, child) {
        final screenWidth = MediaQuery.of(context).size.width;
        return Transform.translate(
          offset: Offset(0, value * 100),
          child: Opacity(
            opacity: opacity,
            child: Center(
              child: SizedBox(
                width: screenWidth * 0.8,
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: backgroundColor ?? Colors.green,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: textColor ?? Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
