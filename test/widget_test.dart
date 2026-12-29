import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rusunawa_app/app.dart';
import 'package:rusunawa_app/core/models/app_user.dart';
import 'package:rusunawa_app/core/network/api_exception.dart';
import 'package:rusunawa_app/features/auth/auth_repository.dart';
import 'package:rusunawa_app/features/auth/session_controller.dart';
import 'package:rusunawa_app/features/housing/models/announcement.dart';
import 'package:rusunawa_app/features/housing/models/booking_receipt.dart';
import 'package:rusunawa_app/features/housing/models/room.dart';
import 'package:rusunawa_app/features/resident/models/booking_record.dart';
import 'package:rusunawa_app/features/resident/models/complaint_ticket.dart';
import 'package:rusunawa_app/features/resident/models/damage_report.dart';
import 'package:rusunawa_app/features/resident/models/handover_record.dart';
import 'package:rusunawa_app/features/resident/models/support_message.dart';
import 'package:rusunawa_app/features/resident/resident_repository.dart';

void main() {
  testWidgets('Akun tanpa sesi diarahkan ke layar daftar', (tester) async {
    final repository = FakeAuthRepository();
    final session = SessionController(repository: repository);

    await tester.pumpWidget(
      RusunawaApp(session: session, housing: FakeHousingRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rusunawa UBBG'), findsOneWidget);
    expect(find.text('Sudah punya akun?'), findsOneWidget);
  });

  testWidgets('Registrasi berhasil mengarahkan pengguna ke halaman masuk', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final session = SessionController(repository: repository);

    await tester.pumpWidget(
      RusunawaApp(session: session, housing: FakeHousingRepository()),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Budi Santoso');
    await tester.enterText(fields.at(1), '12345678');
    await tester.enterText(fields.at(2), 'budi@ubbg.ac.id');
    await tester.enterText(fields.at(3), '081234567890');
    await tester.enterText(fields.at(4), 'password123');
    await tester.enterText(fields.at(5), 'password123');
    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Masuk untuk booking kamar, lapor kerusakan, dan serah terima.',
      ),
      findsOneWidget,
    );
    expect(session.status, SessionStatus.signedOut);
    expect(repository.token, isNull);
    expect(repository.clearTokenCalls, 1);
  });

  testWidgets('Kegagalan memulihkan sesi menyediakan jalan ke halaman masuk', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..token = 'token-tersimpan'
      ..restoreError = const ApiException(message: 'Server tidak tersedia.');
    final session = SessionController(repository: repository);
    await session.restore();

    await tester.pumpWidget(
      RusunawaApp(session: session, housing: FakeHousingRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Server tidak tersedia.'), findsOneWidget);
    await tester.tap(find.text('Lanjut ke halaman masuk'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Masuk untuk booking kamar, lapor kerusakan, dan serah terima.',
      ),
      findsOneWidget,
    );
    expect(repository.token, 'token-tersimpan');
    expect(repository.clearTokenCalls, 0);
  });

  testWidgets('Tautan masuk membuka layar masuk', (tester) async {
    final session = SessionController(repository: FakeAuthRepository());

    await tester.pumpWidget(
      RusunawaApp(session: session, housing: FakeHousingRepository()),
    );
    await tester.pumpAndSettle();
    final loginLink = find.text('Masuk').last;
    await tester.ensureVisible(loginLink);
    await tester.pumpAndSettle();
    await tester.tap(loginLink);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Masuk untuk booking kamar, lapor kerusakan, dan serah terima.',
      ),
      findsOneWidget,
    );
    expect(find.text('Belum punya akun?'), findsOneWidget);
  });

  testWidgets('Navbar membuka beranda, layanan, dan pilihan kamar', (
    tester,
  ) async {
    final repository = FakeAuthRepository()..token = 'token-aktif';
    final session = SessionController(repository: repository);
    final housing = FakeHousingRepository();

    await tester.pumpWidget(RusunawaApp(session: session, housing: housing));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Budi'), findsOneWidget);
    expect(find.text('Jam malam mulai 22.00'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Layanan'));
    await tester.pumpAndSettle();
    expect(find.text('Layanan penghuni'), findsNWidgets(2));
    expect(find.text('Riwayat booking'), findsOneWidget);

    await tester.tap(find.text('Pilih kamar').last);
    await tester.pumpAndSettle();
    expect(find.text('Kamar A-101'), findsOneWidget);

    await tester.tap(find.text('Kamar A-101'));
    await tester.pumpAndSettle();

    expect(find.text('Detail kamar'), findsOneWidget);
    expect(find.text('Tentang kamar'), findsOneWidget);
    expect(find.text('Kamar mandi dalam'), findsOneWidget);

    await tester.tap(find.text('Ajukan booking'));
    await tester.pumpAndSettle();
    expect(find.text('Formulir booking'), findsOneWidget);
    await tester.ensureVisible(find.text('Kirim pengajuan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim pengajuan'));
    await tester.pumpAndSettle();
    expect(find.text('Bukti pembayaran wajib dilampirkan.'), findsOneWidget);
  });

  testWidgets('Admin mendapat dashboard dan akses cepat pengelolaan', (
    tester,
  ) async {
    final auth = FakeAuthRepository(role: 'admin')..token = 'token-admin';
    final session = SessionController(repository: auth);
    final housing = FakeHousingRepository();

    await tester.pumpWidget(RusunawaApp(session: session, housing: housing));
    await tester.pumpAndSettle();

    expect(find.text('DASHBOARD ADMIN'), findsOneWidget);
    expect(find.text('Booking menunggu verifikasi'), findsOneWidget);
    expect(find.text('Keluhan perlu ditangani'), findsOneWidget);
    expect(find.text('Pesan belum dibaca'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Verifikasi booking'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Verifikasi booking'));
    await tester.pumpAndSettle();
    expect(find.text('Menunggu verifikasi (0)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Keluhan penghuni'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Keluhan penghuni'), findsOneWidget);
    expect(find.text('Pilih kamar'), findsNothing);

    await tester.ensureVisible(find.text('Pesan penghuni'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pesan penghuni'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pesan dari penghuni.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Menunggu verifikasi (0)'), findsOneWidget);
    expect(
      find.text('Tidak ada pengajuan yang menunggu verifikasi.'),
      findsOneWidget,
    );
  });

  testWidgets('Admin dapat memverifikasi pembayaran booking penghuni', (
    tester,
  ) async {
    final auth = FakeAuthRepository(role: 'admin')..token = 'token-admin';
    final session = SessionController(repository: auth);
    final housing = FakeHousingRepository()
      ..pendingAdminBookings = [_booking()];

    await tester.pumpWidget(RusunawaApp(session: session, housing: housing));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verifikasi'));
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi booking'), findsOneWidget);
    expect(find.text('Pilih kamar'), findsNothing);
    expect(find.text('Menunggu verifikasi (1)'), findsOneWidget);
    expect(find.text('Budi Santoso · 12345678'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Verifikasi'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Verifikasi'),
      ),
    );
    await tester.pumpAndSettle();
    expect(housing.pendingAdminBookings.single.paymentStatus, 'terverifikasi');
    expect(housing.pendingAdminBookings.single.paymentStatus, 'terverifikasi');
  });

  testWidgets('Admin dapat menolak booking penghuni', (tester) async {
    final auth = FakeAuthRepository(role: 'admin')..token = 'token-admin';
    final session = SessionController(repository: auth);
    final housing = FakeHousingRepository()
      ..pendingAdminBookings = [_booking()];

    await tester.pumpWidget(RusunawaApp(session: session, housing: housing));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verifikasi'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Tolak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tolak pengajuan'));
    await tester.pumpAndSettle();

    expect(housing.pendingAdminBookings.single.paymentStatus, 'ditolak');
    expect(find.text('Pengajuan booking berhasil ditolak.'), findsOneWidget);
  });

  testWidgets('Pengumuman yang ditandai dibaca hilang dari beranda', (
    tester,
  ) async {
    final repository = FakeAuthRepository()..token = 'token-aktif';
    final session = SessionController(repository: repository);
    final housing = FakeHousingRepository();

    await tester.pumpWidget(RusunawaApp(session: session, housing: housing));
    await tester.pumpAndSettle();
    expect(find.text('Jam malam mulai 22.00'), findsOneWidget);

    await tester.tap(find.text('Jam malam mulai 22.00'));
    await tester.pumpAndSettle();
    expect(find.text('Detail pengumuman'), findsOneWidget);
    await tester.tap(find.text('Tandai sudah dibaca'));
    await tester.pumpAndSettle();

    expect(find.text('Jam malam mulai 22.00'), findsNothing);
    expect(housing.markedAnnouncementId, 1);
    await tester.tap(find.text('Lihat semua'));
    await tester.pumpAndSettle();
    expect(find.text('Jam malam mulai 22.00'), findsOneWidget);
    expect(find.textContaining('Sudah dibaca'), findsOneWidget);
  });

  testWidgets('Layanan keluhan membuka formulir dan memvalidasi isian', (
    tester,
  ) async {
    final repository = FakeAuthRepository()..token = 'token-aktif';
    final session = SessionController(repository: repository);

    await tester.pumpWidget(
      RusunawaApp(session: session, housing: FakeHousingRepository()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Layanan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluhan umum'));
    await tester.pumpAndSettle();

    expect(find.text('Keluhan umum'), findsOneWidget);
    await tester.tap(find.text('Sampaikan keluhan'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kirim keluhan'));
    await tester.tap(find.text('Kirim keluhan'));
    await tester.pumpAndSettle();

    expect(find.text('Judul keluhan wajib diisi.'), findsOneWidget);
    expect(find.text('Deskripsi minimal 5 karakter.'), findsOneWidget);
  });

  test('Sesi tidak menghapus token saat API gagal selain 401', () async {
    final repository = FakeAuthRepository()
      ..token = 'token-tersimpan'
      ..restoreError = const ApiException(
        statusCode: null,
        message: 'Server tidak tersedia.',
      );
    final session = SessionController(repository: repository);

    await session.restore();

    expect(session.status, SessionStatus.unavailable);
    expect(repository.token, 'token-tersimpan');
    expect(repository.clearTokenCalls, 0);
    session.dispose();
  });

  test(
    'Pemulihan sesi yang macet berakhir dengan status unavailable',
    () async {
      final repository = FakeAuthRepository()
        ..token = 'token-tersimpan'
        ..pendingTokenRead = Completer<String?>();
      final session = SessionController(
        repository: repository,
        restoreTimeout: const Duration(milliseconds: 10),
      );

      await session.restore();

      expect(session.status, SessionStatus.unavailable);
      expect(session.restoreError, contains('Pemeriksaan sesi terlalu lama'));
      session.dispose();
    },
  );

  testWidgets(
    'Error pemulihan sesi yang tidak terduga tidak membuat splash macet',
    (tester) async {
      final repository = FakeAuthRepository()
        ..token = 'token-tersimpan'
        ..readTokenError = StateError('secure storage unavailable');
      final session = SessionController(repository: repository);

      await session.restore();

      expect(session.status, SessionStatus.unavailable);
      expect(
        session.restoreError,
        'Sesi tidak dapat diperiksa. Coba lagi atau lanjut ke halaman masuk.',
      );

      await tester.pumpWidget(
        RusunawaApp(session: session, housing: FakeHousingRepository()),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Sesi tidak dapat diperiksa. Coba lagi atau lanjut ke halaman masuk.',
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  test('Sesi menghapus token tidak valid saat API memberi 401', () async {
    final repository = FakeAuthRepository()
      ..token = 'token-tidak-valid'
      ..restoreError = const ApiException(
        statusCode: 401,
        message: 'Token tidak valid.',
      );
    final session = SessionController(repository: repository);

    await session.restore();

    expect(session.status, SessionStatus.signedOut);
    expect(repository.token, isNull);
    expect(repository.clearTokenCalls, 1);
    session.dispose();
  });
}

BookingRecord _booking({String paymentStatus = 'menunggu'}) => BookingRecord(
  id: 12,
  roomName: 'Kamar A-101',
  roomCode: 'A-101',
  deposit: 500000,
  startDate: DateTime(2026, 11, 3),
  endDate: DateTime(2026, 12, 3),
  durationMonths: 1,
  occupants: 1,
  paymentStatusLabel: paymentStatus == 'terverifikasi'
      ? 'Terverifikasi'
      : 'Menunggu verifikasi',
  statusLabel: 'Aktif',
  checkinDone: false,
  checkoutDone: false,
  createdAt: DateTime(2026, 11, 3),
  paymentStatus: paymentStatus,
  paymentProofUrl: 'http://localhost/storage/bukti.png',
  userName: 'Budi Santoso',
  userNim: '12345678',
);

class FakeHousingRepository implements ResidentRepository {
    @override
  Future<BookingRecord> cancelBooking(int bookingId) async =>
      throw UnimplementedError();
  static final room = Room(
    id: 1,
    code: 'A-101',
    name: 'Kamar A-101',
    floor: 1,
    gender: 'putra',
    genderLabel: 'Putra',
    capacity: 4,
    deposit: 500000,
    imageUrl: null,
    remainingSlots: 2,
    availabilityStatus: 'tersedia',
    availabilityLabel: 'Tersedia',
    description: 'Kamar bersama untuk mahasiswa.',
    facilities: ['AC', 'Kamar mandi dalam', 'Wi-Fi'],
    schedule: [
      RoomDay(
        date: DateTime(2026, 11, 3),
        dayLabel: 'Selasa',
        occupied: 2,
        capacity: 4,
        isFull: false,
      ),
    ],
  );

  @override
  Future<BookingReceipt> createBooking({
    required int roomId,
    required DateTime startDate,
    required int durationMonths,
    required int occupants,
    required String proofFileName,
    required Uint8List proofBytes,
  }) async {
    return BookingReceipt(
      id: 10,
      roomName: room.name,
      roomCode: room.code,
      deposit: room.deposit,
      startDate: startDate,
      endDate: startDate.add(Duration(days: 30 * durationMonths)),
      durationMonths: durationMonths,
      occupants: occupants,
      paymentStatusLabel: 'Menunggu verifikasi',
      statusLabel: 'Aktif',
    );
  }

  List<Announcement> announcements = [
    Announcement(
      id: 1,
      title: 'Jam malam mulai 22.00',
      body: 'Penghuni diharapkan mengikuti jam malam.',
      publishedAt: null,
      isRead: false,
    ),
  ];
  int? markedAnnouncementId;
  List<BookingRecord> pendingAdminBookings = [];

  @override
  Future<void> markAnnouncementRead(int announcementId) async {
    markedAnnouncementId = announcementId;
    announcements = announcements
        .map(
          (announcement) => Announcement(
            id: announcement.id,
            title: announcement.title,
            body: announcement.body,
            publishedAt: announcement.publishedAt,
            isRead: announcement.id == announcementId || announcement.isRead,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<Announcement>> fetchAnnouncements() async => announcements;

  @override
  Future<Room> fetchRoom(int id) async => room;

  @override
  Future<List<Room>> fetchRooms() async => [room];

  @override
  Future<List<BookingRecord>> fetchMyBookings() async => const [];

  @override
  Future<List<BookingRecord>> fetchAdminBookings() async =>
      pendingAdminBookings;

  @override
  Future<BookingRecord> updateBookingPayment({
    required int bookingId,
    required String paymentStatus,
  }) async {
    final booking = _booking(paymentStatus: paymentStatus);
    pendingAdminBookings = pendingAdminBookings
        .map((item) => item.id == bookingId ? booking : item)
        .toList(growable: false);
    return booking;
  }

  @override
  Future<List<DamageReport>> fetchDamageReports() async => const [];

  @override
  Future<List<ComplaintTicket>> fetchComplaints() async => const [];

  @override
  Future<ComplaintTicket> createComplaint({
    required String title,
    required String category,
    required String description,
  }) async => ComplaintTicket(
    id: 1,
    title: title,
    category: category,
    categoryLabel: category,
    description: description,
    status: 'dikirim',
    statusLabel: 'Dikirim',
    logs: const [],
    createdAt: DateTime(2026, 11, 3),
  );

  @override
  Future<List<ComplaintTicket>> fetchAdminComplaints() async => const [];

  @override
  Future<ComplaintTicket> updateComplaint({
    required int complaintId,
    required String status,
    String? note,
  }) async => ComplaintTicket(
    id: complaintId,
    title: 'Keluhan uji',
    category: 'lainnya',
    categoryLabel: 'Lainnya',
    description: 'Deskripsi keluhan.',
    status: status,
    statusLabel: status,
    logs: const [],
    createdAt: DateTime(2026, 11, 3),
  );

  @override
  Future<DamageReport> createDamageReport({
    required String category,
    required String description,
    String? photoFileName,
    Uint8List? photoBytes,
  }) async => DamageReport(
    id: 1,
    roomCode: room.code,
    category: category,
    categoryLabel: category,
    description: description,
    photoUrl: null,
    status: 'dilaporkan',
    statusLabel: 'Dilaporkan',
    technicianName: null,
    logs: const [],
    createdAt: DateTime(2026, 11, 3),
  );

  @override
  Future<List<HandoverRecord>> fetchHandovers() async => const [];

  @override
  Future<HandoverRecord> createHandover({
    required String type,
    required List<HandoverItemSubmission> items,
    required Uint8List signatureBytes,
    String? notes,
    String? photoFileName,
    Uint8List? photoBytes,
  }) async => HandoverRecord(
    id: 1,
    bookingId: 1,
    roomCode: room.code,
    type: type,
    typeLabel: type,
    notes: notes,
    photoUrl: null,
    signatureUrl: null,
    items: const [],
    createdAt: DateTime(2026, 11, 3),
  );

  @override
  Future<SupportThread> fetchSupportThread() async =>
      const SupportThread(conversationId: null, messages: []);

  @override
  Future<SupportMessage> sendSupportMessage(String body) async =>
      SupportMessage(
        id: 1,
        senderId: 1,
        senderName: 'Budi Santoso',
        senderRole: 'penghuni',
        body: body,
        createdAt: DateTime(2026, 11, 3),
      );

  @override
  Future<List<SupportConversation>> fetchSupportInbox() async => const [];

  @override
  Future<AdminSupportThread> fetchAdminSupportThread(
    int conversationId,
  ) async => AdminSupportThread(
    conversationId: conversationId,
    status: 'open',
    userName: 'Budi Santoso',
    messages: const [],
  );

  @override
  Future<SupportMessage> replyToSupportConversation(
    int conversationId,
    String body,
  ) async => SupportMessage(
    id: 2,
    senderId: 2,
    senderName: 'Admin',
    senderRole: 'admin',
    body: body,
    createdAt: DateTime(2026, 11, 3),
  );
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.role = 'penghuni'});

  final String role;
  String? token;
  ApiException? restoreError;
  Object? readTokenError;
  Completer<String?>? pendingTokenRead;
  int clearTokenCalls = 0;
  Future<void> Function()? _unauthorizedHandler;

  AppUser get _user => AppUser(
    id: 1,
    name: 'Budi Santoso',
    nim: '12345678',
    email: 'penghuni@ubbg.ac.id',
    phone: '081234567890',
    role: role,
  );

  @override
  void setUnauthorizedHandler(Future<void> Function() handler) {
    _unauthorizedHandler = handler;
  }

  @override
  Future<void> clearToken() async {
    clearTokenCalls++;
    token = null;
  }

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    return AuthResult(user: _user, token: 'token-uji');
  }

  @override
  Future<AppUser> me() async {
    if (restoreError case final error?) {
      if (error.statusCode == 401) {
        await _unauthorizedHandler?.call();
      }
      throw error;
    }
    return _user;
  }

  @override
  Future<String?> readToken() {
    if (readTokenError case final error?) return Future.error(error);
    return pendingTokenRead?.future ?? Future.value(token);
  }

  @override
  Future<AuthResult> register({
    required String name,
    required String nim,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    return AuthResult(user: _user, token: 'token-uji');
  }

  @override
  Future<void> saveToken(String value) async {
    token = value;
  }
}
