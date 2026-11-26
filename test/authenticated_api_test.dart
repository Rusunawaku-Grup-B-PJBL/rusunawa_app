import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rusunawa_app/core/network/api_client.dart';

void main() {
  test('Authenticated requests include the persisted bearer token', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final storage = const FlutterSecureStorage();
    await storage.write(key: 'rusunawa_access_token', value: 'audit-token');

    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer audit-token');
      return http.Response(
        jsonEncode({'data': []}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = ApiClient(
      storage: storage,
      httpClient: client,
      baseUrl: 'http://localhost/api',
    );

    await api.fetchAnnouncements();
    client.close();
  });
}
