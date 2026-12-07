import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Logger terpusat yang aman dan mati pada mode release (AI.md C-10, H-07)
class AppLogger {
  const AppLogger._();

  static const String _name = 'LOOPIN';

  static void debug(String message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      developer.log(
        message,
        name: _name,
        level: 500,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  static void info(String message) {
    if (kDebugMode) {
      developer.log(message, name: _name, level: 800);
    }
  }

  static void warning(String message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      developer.log(
        message,
        name: _name,
        level: 900,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      developer.log(
        message,
        name: _name,
        level: 1000,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
