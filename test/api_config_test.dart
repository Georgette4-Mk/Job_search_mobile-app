import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_job_search_app/services/api_config.dart';

void main() {
  group('ApiConfig', () {
    test('uses an explicit override when provided', () {
      expect(
        ApiConfig.resolveBaseUrl(
          override: 'http://192.168.1.50:8000/api',
          isWeb: false,
          isAndroid: false,
          isIOS: false,
        ),
        'http://192.168.1.50:8000/api',
      );
    });

    test('uses localhost for web', () {
      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: true,
          isAndroid: false,
          isIOS: false,
        ),
        'http://localhost:8000/api',
      );
    });

    test('uses 10.0.2.2 for Android emulator by default', () {
      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: false,
          isAndroid: true,
          isIOS: false,
        ),
        'http://10.0.2.2:8000/api',
      );
    });

    test('uses localhost for Android when adb reverse is enabled', () {
      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: false,
          isAndroid: true,
          isIOS: false,
          useAdbReverse: true,
        ),
        'http://localhost:8000/api',
      );
    });

    test('uses localhost for iOS by default', () {
      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: false,
          isAndroid: false,
          isIOS: true,
        ),
        'http://127.0.0.1:8000/api',
      );
    });
  });
}
