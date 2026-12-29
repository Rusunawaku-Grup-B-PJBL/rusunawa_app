import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rusunawa_app/core/network/api_client.dart';

void main() {
  test('cancelBooking mengirim PATCH dan membaca status', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});

    final api = ApiClient(
      baseUrl: 'http://test/api',
      httpClient: MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/bookings/17/cancel');
        return http.Response(
          '{"data":{"id":17,"status":"dibatalkan"}}',
          200,
        );
      }),
    );

    final booking = await api.cancelBooking(17);

    expect(booking.status, 'dibatalkan');
  });
}