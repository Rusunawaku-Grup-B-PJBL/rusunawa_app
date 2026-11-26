import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rusunawa_app/core/network/api_client.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('Daftar kamar dan pengumuman dipetakan dari respons API', () async {
    final requests = <http.BaseRequest>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/api/rooms') {
        return _jsonResponse({
          'data': [_roomJson],
        });
      }
      return _jsonResponse({
        'data': [
          {
            'id': 5,
            'title': 'Jam malam',
            'body': 'Jam malam mulai pukul 22.00.',
            'published_at': '2026-04-15T10:00:00Z',
          },
        ],
      });
    });
    final api = ApiClient(httpClient: client, baseUrl: 'http://localhost/api');

    final rooms = await api.fetchRooms();
    final announcements = await api.fetchAnnouncements();

    expect(rooms, hasLength(1));
    expect(rooms.single.name, 'Kamar A-101');
    expect(rooms.single.availabilityStatus, 'tersisa_1');
    expect(rooms.single.schedule.single.isFull, isTrue);
    expect(announcements.single.title, 'Jam malam');
    expect(announcements.single.publishedAt, DateTime.utc(2026, 4, 15, 10));
    expect(requests.map((request) => request.url.path), [
      '/api/rooms',
      '/api/announcements',
    ]);
    client.close();
  });

  test('Daftar kamar tetap terbaca saat API membungkus data di rooms', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/rooms') {
        return _jsonResponse({
          'data': {'rooms': [_roomJson]},
        });
      }
      return _jsonResponse({'data': []});
    });
    final api = ApiClient(httpClient: client, baseUrl: 'http://localhost/api');

    final rooms = await api.fetchRooms();

    expect(rooms, hasLength(1));
    expect(rooms.single.name, 'Kamar A-101');
    expect(rooms.single.facilities, ['AC', 'Wi-Fi']);
    client.close();
  });

  test('Pengajuan booking memakai multipart sesuai kontrak API', () async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'rusunawa_access_token', value: 'token-uji');
    late http.Request capturedRequest;
    final client = MockClient((request) async {
      capturedRequest = request;
      return _jsonResponse({
        'data': {
          'id': 21,
          'room': {
            'id': 1,
            'name': 'Kamar A-101',
            'code': 'A-101',
            'deposit': 500000,
          },
          'start_date': '2026-05-04',
          'end_date': '2026-06-03',
          'duration_months': 1,
          'occupants': 2,
          'payment_status_label': 'Menunggu verifikasi',
          'status_label': 'Aktif',
        },
      });
    });
    final api = ApiClient(
      storage: storage,
      httpClient: client,
      baseUrl: 'http://localhost/api',
    );

    final receipt = await api.createBooking(
      roomId: 1,
      startDate: DateTime(2026, 5, 4),
      durationMonths: 1,
      occupants: 2,
      proofFileName: 'bukti.pdf',
      proofBytes: Uint8List.fromList([1, 2, 3]),
    );

    expect(capturedRequest.url.path, '/api/bookings');
    expect(capturedRequest.headers['Authorization'], 'Bearer token-uji');
    expect(
      capturedRequest.headers['Content-Type'],
      startsWith('multipart/form-data; boundary='),
    );
    expect(capturedRequest.body, contains('name="room_id"\r\n\r\n1'));
    expect(
      capturedRequest.body,
      contains('name="start_date"\r\n\r\n2026-05-04'),
    );
    expect(capturedRequest.body, contains('name="duration_months"\r\n\r\n1'));
    expect(capturedRequest.body, contains('name="occupants"\r\n\r\n2'));
    expect(capturedRequest.body, contains('name="payment_proof"'));
    expect(capturedRequest.body, contains('filename="bukti.pdf"'));
    expect(capturedRequest.body, contains('content-type: application/pdf'));
    expect(receipt.roomCode, 'A-101');
    expect(receipt.paymentStatusLabel, 'Menunggu verifikasi');
    client.close();
  });
}

http.Response _jsonResponse(Map<String, Object?> body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

final Map<String, Object?> _roomJson = {
  'id': 1,
  'code': 'A-101',
  'name': 'Kamar A-101',
  'floor': 1,
  'gender': 'putra',
  'gender_label': 'Putra',
  'capacity': 4,
  'deposit': 500000,
  'image_url': null,
  'remaining_slots': 1,
  'availability': {'status': 'tersisa_1', 'label': 'Tersisa 1'},
  'description': 'Kamar mahasiswa.',
  'facilities': ['AC', 'Wi-Fi'],
  'schedule': [
    {
      'date': '2026-04-15',
      'day_label': 'Rabu',
      'occupied': 4,
      'capacity': 4,
      'is_full': true,
    },
  ],
};
