import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rusunawa_app/core/network/api_exception.dart';
import 'package:rusunawa_app/core/network/api_client.dart';
import 'package:rusunawa_app/features/resident/models/handover_record.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('Status baca, booking, laporan, dan serah-terima dipetakan', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      return switch (request.url.path) {
        '/api/announcements/8/read' => _jsonResponse({
          'data': {'id': 8, 'is_read': true},
        }),
        '/api/bookings/mine' => _jsonResponse({
          'data': [_bookingJson],
        }),
        '/api/damage-reports/mine' => _jsonResponse({
          'data': [_damageReportJson],
        }),
        '/api/handovers/mine' => _jsonResponse({
          'data': [_handoverJson],
        }),
        _ => throw StateError('Unexpected URL: ${request.url}'),
      };
    });
    final api = ApiClient(httpClient: client, baseUrl: 'http://localhost/api');

    await api.markAnnouncementRead(8);
    final bookings = await api.fetchMyBookings();
    final reports = await api.fetchDamageReports();
    final handovers = await api.fetchHandovers();

    expect(bookings.single.roomCode, 'A-101');
    expect(bookings.single.checkinDone, isFalse);
    expect(reports.single.statusLabel, 'Diproses');
    expect(reports.single.logs.single.note, 'Petugas ditugaskan.');
    expect(handovers.single.items, hasLength(6));
    expect(paths, [
      '/api/announcements/8/read',
      '/api/bookings/mine',
      '/api/damage-reports/mine',
      '/api/handovers/mine',
    ]);
    client.close();
  });

  test('Admin dapat memuat dan memverifikasi booking penghuni', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.method == 'GET') {
        return _jsonResponse({
          'data': [
            {
              ..._bookingJson,
              'payment_status': 'menunggu',
              'payment_status_label': 'Menunggu verifikasi',
              'payment_proof_url': 'http://localhost/storage/bukti.png',
              'user': {'name': 'Budi Santoso', 'nim': '12345678'},
            },
          ],
        });
      }
      return _jsonResponse({
        'data': {
          ..._bookingJson,
          'payment_status': 'terverifikasi',
          'payment_status_label': 'Terverifikasi',
        },
      });
    });
    final api = ApiClient(httpClient: client, baseUrl: 'http://localhost/api');

    final bookings = await api.fetchAdminBookings();
    final updated = await api.updateBookingPayment(
      bookingId: 12,
      paymentStatus: 'terverifikasi',
    );

    expect(bookings.single.paymentStatus, 'menunggu');
    expect(
      bookings.single.paymentProofUrl,
      'http://localhost/storage/bukti.png',
    );
    expect(bookings.single.userName, 'Budi Santoso');
    expect(updated.paymentStatus, 'terverifikasi');
    expect(requests.map((request) => request.url.path), [
      '/api/admin/bookings',
      '/api/admin/bookings/12/payment',
    ]);
    expect(requests.last.body, contains('"payment_status":"terverifikasi"'));
    client.close();
  });

  test(
    'Form laporan dan serah-terima dikirim dengan multipart yang benar',
    () async {
      const storage = FlutterSecureStorage();
      await storage.write(key: 'rusunawa_access_token', value: 'token-checkin');
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/damage-reports') {
          return _jsonResponse({'data': _damageReportJson});
        }
        return _jsonResponse({'data': _handoverJson});
      });
      final api = ApiClient(
        storage: storage,
        httpClient: client,
        baseUrl: 'http://localhost/api',
      );

      await api.createDamageReport(
        category: 'ac',
        description: 'AC tidak dingin.',
        photoFileName: 'kondisi.jpg',
        photoBytes: Uint8List.fromList([1, 2]),
      );
      await api.createHandover(
        type: 'checkin',
        notes: 'Kondisi baik.',
        items:
            const [
                  'Kunci kamar',
                  'Kasur & bantal',
                  'Lemari',
                  'AC',
                  'Lampu',
                  'Kran & kamar mandi',
                ]
                .map(
                  (item) =>
                      HandoverItemSubmission(itemName: item, condition: 'baik'),
                )
                .toList(),
        signatureBytes: Uint8List.fromList([3, 4]),
      );

      expect(requests, hasLength(2));
      expect(requests[0].url.path, '/api/damage-reports');
      expect(requests[0].headers['Authorization'], 'Bearer token-checkin');
      expect(requests[0].body, contains('name="category"\r\n\r\nac'));
      expect(
        requests[0].body,
        contains('name="description"\r\n\r\nAC tidak dingin.'),
      );
      expect(requests[0].body, contains('filename="kondisi.jpg"'));
      expect(requests[1].url.path, '/api/handovers');
      expect(requests[1].headers['Authorization'], 'Bearer token-checkin');
      expect(requests[1].body, contains('name="type"\r\n\r\ncheckin'));
      expect(requests[1].body, contains('name="items[0][item_name]"'));
      expect(requests[1].body, contains('Kran & kamar mandi'));
      expect(requests[1].body, contains('filename="tanda-tangan.png"'));
      expect(requests[1].body, contains('content-type: image/png'));
      client.close();
    },
  );

  test('401 check-in tidak mengeluarkan sesi yang masih valid', () async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'rusunawa_access_token', value: 'token-checkin');
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      if (request.url.path == '/api/handovers') {
        return http.Response(
          jsonEncode({'message': 'Unauthorized.'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/me') {
        expect(request.headers['Authorization'], 'Bearer token-checkin');
        return _jsonResponse({'data': <String, Object?>{}});
      }
      throw StateError('Unexpected URL: ${request.url}');
    });
    final api = ApiClient(
      storage: storage,
      httpClient: client,
      baseUrl: 'http://localhost/api',
    );
    var unauthorizedCalls = 0;
    api.setUnauthorizedHandler(() async {
      unauthorizedCalls++;
      await api.clearToken();
    });

    await expectLater(
      api.createHandover(
        type: 'checkin',
        items: const [
          HandoverItemSubmission(itemName: 'Kunci kamar', condition: 'baik'),
        ],
        signatureBytes: Uint8List.fromList([1]),
      ),
      throwsA(isA<ApiException>()),
    );

    expect(paths, ['/api/handovers', '/api/me']);
    expect(await api.readToken(), 'token-checkin');
    expect(unauthorizedCalls, 0);
    client.close();
  });

  test('Keluhan umum dapat dikirim, dipantau, dan diperbarui admin', () async {
    final paths = <String>[];
    final requestBodies = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      if (request.method != 'GET') requestBodies.add(request.body);
      if (request.url.path == '/api/complaints/mine' ||
          request.url.path == '/api/admin/complaints') {
        return _jsonResponse({
          'data': [_complaintJson],
        });
      }
      if (request.url.path == '/api/complaints') {
        return _jsonResponse({'data': _complaintJson});
      }
      return _jsonResponse({
        'data': {
          ..._complaintJson,
          'status': 'diproses',
          'status_label': 'Diproses',
        },
      });
    });
    final api = ApiClient(httpClient: client, baseUrl: 'http://localhost/api');

    final created = await api.createComplaint(
      title: 'Lampu koridor mati',
      category: 'fasilitas',
      description: 'Lampu koridor lantai dua mati.',
    );
    final residentTickets = await api.fetchComplaints();
    final adminTickets = await api.fetchAdminComplaints();
    final updated = await api.updateComplaint(
      complaintId: 9,
      status: 'diproses',
      note: 'Petugas ditugaskan.',
    );

    expect(created.statusLabel, 'Dikirim');
    expect(residentTickets.single.title, 'Lampu koridor mati');
    expect(adminTickets.single.userName, 'Budi Santoso');
    expect(updated.status, 'diproses');
    expect(paths, [
      '/api/complaints',
      '/api/complaints/mine',
      '/api/admin/complaints',
      '/api/admin/complaints/9',
    ]);
    expect(requestBodies.first, contains('"category":"fasilitas"'));
    expect(requestBodies.last, contains('"status":"diproses"'));
    client.close();
  });

  test(
    'Chat penghuni dan endpoint balasan admin memakai kontrak API',
    () async {
      final paths = <String>[];
      final client = MockClient((request) async {
        paths.add(request.url.path);
        if (request.method == 'GET' &&
            request.url.path == '/api/support/messages') {
          return _jsonResponse({
            'data': {
              'conversation_id': 3,
              'messages': [_messageJson],
            },
          });
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/admin/support/conversations') {
          return _jsonResponse({
            'data': [
              {
                'id': 3,
                'status': 'open',
                'user': {'id': 2, 'name': 'Budi Santoso', 'nim': '12345678'},
                'unread_count': 1,
                'latest_message': _messageJson,
              },
            ],
          });
        }
        if (request.method == 'GET') {
          return _jsonResponse({
            'data': {
              'id': 3,
              'status': 'open',
              'user': {'id': 2, 'name': 'Budi Santoso'},
              'messages': [_messageJson],
            },
          });
        }
        return _jsonResponse({'data': _messageJson});
      });
      final api = ApiClient(
        httpClient: client,
        baseUrl: 'http://localhost/api',
      );

      final thread = await api.fetchSupportThread();
      final message = await api.sendSupportMessage('Mohon bantuan.');
      final inbox = await api.fetchSupportInbox();
      final adminThread = await api.fetchAdminSupportThread(3);
      await api.replyToSupportConversation(3, 'Kami tindak lanjuti.');

      expect(thread.conversationId, 3);
      expect(message.senderRole, 'penghuni');
      expect(inbox.single.unreadCount, 1);
      expect(adminThread.userName, 'Budi Santoso');
      expect(paths, [
        '/api/support/messages',
        '/api/support/messages',
        '/api/admin/support/conversations',
        '/api/admin/support/conversations/3',
        '/api/admin/support/conversations/3/messages',
      ]);
      client.close();
    },
  );
}

http.Response _jsonResponse(Map<String, Object?> body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

final Map<String, Object?> _bookingJson = {
  'id': 12,
  'room': {'id': 1, 'name': 'Kamar A-101', 'code': 'A-101', 'deposit': 500000},
  'start_date': '2026-11-01',
  'end_date': '2026-12-01',
  'duration_months': 1,
  'occupants': 2,
  'payment_status_label': 'Terverifikasi',
  'status_label': 'Aktif',
  'checkin_done': false,
  'checkout_done': false,
  'created_at': '2026-10-25T10:00:00Z',
};

final Map<String, Object?> _damageReportJson = {
  'id': 5,
  'room_code': 'A-101',
  'category': 'ac',
  'category_label': 'AC',
  'description': 'AC tidak dingin.',
  'photo_url': null,
  'status': 'diproses',
  'status_label': 'Diproses',
  'technician_name': 'Petugas',
  'logs': [
    {
      'status': 'diproses',
      'status_label': 'Diproses',
      'note': 'Petugas ditugaskan.',
      'created_at': '2026-11-02T10:00:00Z',
    },
  ],
  'created_at': '2026-11-01T10:00:00Z',
};

final Map<String, Object?> _handoverJson = {
  'id': 7,
  'booking_id': 12,
  'room_code': 'A-101',
  'type': 'checkin',
  'type_label': 'Check-in',
  'notes': 'Kondisi baik.',
  'photo_url': null,
  'signature_url': '/storage/signature.png',
  'items': [
    'Kunci kamar',
    'Kasur & bantal',
    'Lemari',
    'AC',
    'Lampu',
    'Kran & kamar mandi',
  ].map((name) => {'item_name': name, 'condition': 'baik'}).toList(),
  'created_at': '2026-11-03T10:00:00Z',
};

final Map<String, Object?> _messageJson = {
  'id': 11,
  'sender_id': 2,
  'sender_name': 'Budi Santoso',
  'sender_role': 'penghuni',
  'body': 'Mohon bantuan.',
  'created_at': '2026-11-03T10:00:00Z',
};

final Map<String, Object?> _complaintJson = {
  'id': 9,
  'title': 'Lampu koridor mati',
  'category': 'fasilitas',
  'category_label': 'Fasilitas',
  'description': 'Lampu koridor lantai dua mati.',
  'status': 'dikirim',
  'status_label': 'Dikirim',
  'logs': [
    {
      'status': 'dikirim',
      'status_label': 'Dikirim',
      'note': 'Keluhan diterima.',
      'created_at': '2026-11-03T10:00:00Z',
    },
  ],
  'user': {'name': 'Budi Santoso', 'nim': '12345678'},
  'created_at': '2026-11-03T10:00:00Z',
};
