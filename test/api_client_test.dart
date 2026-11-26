import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rusunawa_app/core/network/api_client.dart';
import 'package:rusunawa_app/core/network/api_exception.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('Login mengirim data dan membaca respons berbungkus data', () async {
    late http.Request capturedRequest;
    final client = MockClient((request) async {
      capturedRequest = request;
      return http.Response(
        jsonEncode({
          'data': {
            'user': {
              'id': 7,
              'name': 'Budi Santoso',
              'nim': '12345678',
              'email': 'budi@ubbg.ac.id',
              'phone': '081234567890',
              'role': 'penghuni',
            },
            'token': 'token-uji',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = ApiClient(
      httpClient: client,
      baseUrl: 'http://localhost:8000/api',
    );

    final result = await api.login(
      email: 'budi@ubbg.ac.id',
      password: 'rahasia123',
    );

    expect(capturedRequest.url.path, '/api/login');
    expect(jsonDecode(capturedRequest.body), {
      'email': 'budi@ubbg.ac.id',
      'password': 'rahasia123',
    });
    expect(capturedRequest.headers['Authorization'], isNull);
    expect(result.user.name, 'Budi Santoso');
    expect(result.token, 'token-uji');
    client.close();
  });

  test(
    'Login 422 mempertahankan sesi dan memetakan kesalahan validasi',
    () async {
      const storage = FlutterSecureStorage();
      await storage.write(key: 'rusunawa_access_token', value: 'token-aktif');
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'message': 'Email atau kata sandi salah.',
            'errors': {
              'email': ['Email atau kata sandi salah.'],
            },
          }),
          422,
          headers: {'content-type': 'application/json'},
        ),
      );
      final api = ApiClient(
        storage: storage,
        httpClient: client,
        baseUrl: 'http://localhost:8000/api',
      );
      var unauthorizedCalls = 0;
      api.setUnauthorizedHandler(() async {
        unauthorizedCalls++;
      });

      await expectLater(
        api.login(email: 'budi@ubbg.ac.id', password: 'salah'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 422)
              .having(
                (error) => error.firstErrorFor('email'),
                'email error',
                'Email atau kata sandi salah.',
              ),
        ),
      );

      expect(await api.readToken(), 'token-aktif');
      expect(unauthorizedCalls, 0);
      client.close();
    },
  );

  test('Respons 401 menjalankan pembersihan sesi', () async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'rusunawa_access_token', value: 'token-lama');
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'message': 'Unauthenticated.',
          'errors': <String, Object>{},
        }),
        401,
        headers: {'content-type': 'application/json'},
      ),
    );
    final api = ApiClient(
      storage: storage,
      httpClient: client,
      baseUrl: 'http://localhost:8000/api',
    );
    var unauthorizedCalls = 0;
    api.setUnauthorizedHandler(() async {
      unauthorizedCalls++;
      await api.clearToken();
    });

    await expectLater(
      api.me(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          401,
        ),
      ),
    );

    expect(unauthorizedCalls, 1);
    expect(await api.readToken(), isNull);
    client.close();
  });

  test(
    'URL bukti booking memakai host API yang dapat diakses perangkat',
    () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'data': [
              {
                'id': 12,
                'room': {'name': 'Kamar A-101', 'code': 'A-101'},
                'payment_proof_url':
                    'http://localhost/storage/bukti/transfer.png',
              },
              {
                'id': 13,
                'room': {'name': 'Kamar A-102', 'code': 'A-102'},
                'payment_proof_url': 'bukti/transfer-lain.png',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final api = ApiClient(
        httpClient: client,
        baseUrl: 'http://10.27.231.79:8000/api',
      );

      final bookings = await api.fetchAdminBookings();

      expect(bookings.map((booking) => booking.paymentProofUrl), [
        'http://10.27.231.79:8000/storage/bukti/transfer.png',
        'http://10.27.231.79:8000/storage/bukti/transfer-lain.png',
      ]);
      client.close();
    },
  );
}
