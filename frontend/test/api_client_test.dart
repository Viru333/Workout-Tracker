import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/core/api/api_client.dart';

void main() {
  group('ApiClient and ApiException Tests', () {
    test('ApiException formats message and status code', () {
      final ex = ApiException('Incorrect email or password', statusCode: 401);
      expect(ex.message, 'Incorrect email or password');
      expect(ex.statusCode, 401);
      expect(ex.toString(), 'Incorrect email or password');
    });

    test('ApiClient initializes with custom baseUrl', () {
      final client = ApiClient(baseUrl: 'http://192.168.1.100:8000');
      expect(client, isNotNull);
    });
  });
}
