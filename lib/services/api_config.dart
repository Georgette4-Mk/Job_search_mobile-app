import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String defaultBaseUrl = 'http://127.0.0.1:8000/api';
  static const String androidBaseUrl = 'http://192.168.12.55:8000/api';
  static const String webBaseUrl = 'http://localhost:8000/api';

  static String resolveBaseUrl({
    String? override,
    required bool isWeb,
    required bool isAndroid,
    required bool isIOS,
    bool useAdbReverse = false,
  }) {
    if (override != null && override.trim().isNotEmpty) {
      return override.trim().replaceAll(RegExp(r'/+$'), '');
    }

    const configured = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    if (configured.isNotEmpty) {
      return configured.replaceAll(RegExp(r'/+$'), '');
    }

    if (isWeb) {
      return webBaseUrl;
    }

    if (isAndroid) {
      if (useAdbReverse) {
        return webBaseUrl;
      }
      return androidBaseUrl;
    }

    if (isIOS) {
      return defaultBaseUrl;
    }

    return defaultBaseUrl;
  }

  static String get baseUrl {
    const useAdbReverse = String.fromEnvironment(
      'API_USE_ADB_REVERSE',
      defaultValue: 'false',
    );

    return resolveBaseUrl(
      override: const String.fromEnvironment('API_BASE_URL', defaultValue: ''),
      isWeb: kIsWeb,
      isAndroid: Platform.isAndroid,
      isIOS: Platform.isIOS,
      useAdbReverse: useAdbReverse.toLowerCase() == 'true',
    );
  }
}