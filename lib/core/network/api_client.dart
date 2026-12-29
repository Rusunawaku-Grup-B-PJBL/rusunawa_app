import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config.dart';
import '../models/app_user.dart';
import 'api_exception.dart';
import '../../features/auth/auth_repository.dart';
import '../../features/housing/models/announcement.dart';
import '../../features/housing/models/booking_receipt.dart';
import '../../features/housing/models/room.dart';
import '../../features/resident/models/booking_record.dart';
import '../../features/resident/models/complaint_ticket.dart';
import '../../features/resident/models/damage_report.dart';
import '../../features/resident/models/handover_record.dart';
import '../../features/resident/models/support_message.dart';
import '../../features/resident/resident_repository.dart';

class ApiClient implements AuthRepository, ResidentRepository {
  ApiClient({
    FlutterSecureStorage? storage,
    http.Client? httpClient,
    String? baseUrl,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _httpClient = httpClient ?? http.Client(),
       _baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  static const _tokenKey = 'rusunawa_access_token';

  final FlutterSecureStorage _storage;
  final http.Client _httpClient;
  final String _baseUrl;
  Future<void> Function()? _unauthorizedHandler;

  @override
  void setUnauthorizedHandler(Future<void> Function() handler) {
    _unauthorizedHandler = handler;
  }

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _request(
      'POST',
      '/login',
      body: {'email': email, 'password': password},
      includeToken: false,
    );
    return _authResultFrom(response);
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
    final response = await _request(
      'POST',
      '/register',
      body: {
        'name': name,
        'nim': nim,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
      includeToken: false,
    );
    return _authResultFrom(response);
  }

  @override
  Future<AppUser> me() async {
    final response = await _request('GET', '/me');
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(message: 'Data profil dari server tidak valid.');
    }
    return AppUser.fromJson(data);
  }

  @override
  Future<List<Room>> fetchRooms() async {
    final response = await _request('GET', '/rooms');
    final payload = response['data'] ?? response['rooms'] ?? response['items'];
    final data = _extractListData(payload);
    if (data is! List) {
      throw const ApiException(
        message: 'Daftar kamar dari server tidak valid.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(Room.fromJson)
        .toList(growable: false);
  }

  @override
  Future<Room> fetchRoom(int id) async {
    final response = await _request('GET', '/rooms/$id');
    final payload = response['data'] ?? response['room'] ?? response['item'];
    final data = _extractMapData(payload);
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Detail kamar dari server tidak valid.',
      );
    }
    return Room.fromJson(data);
  }

  @override
  Future<List<Announcement>> fetchAnnouncements() async {
    final response = await _request('GET', '/announcements');
    final payload = response['data'] ?? response['announcements'] ?? response['items'];
    final data = _extractListData(payload);
    if (data is! List) {
      throw const ApiException(
        message: 'Daftar pengumuman dari server tidak valid.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(Announcement.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> markAnnouncementRead(int announcementId) async {
    await _request('POST', '/announcements/$announcementId/read');
  }

  @override
  Future<List<BookingRecord>> fetchMyBookings() async => _listFromResponse(
    await _request('GET', '/bookings/mine'),
    'Daftar booking dari server tidak valid.',
    _bookingRecordFromJson,
  );

    @override
  Future<BookingRecord> cancelBooking(int bookingId) async {
    final response = await _request('PATCH', '/bookings/$bookingId/cancel');
    return _bookingRecordFromJson(
      _requiredDataMap(response, 'Data booking dari server tidak valid.'),
    );
  }

  @override
  Future<List<BookingRecord>> fetchAdminBookings() async => _listFromResponse(
    await _request('GET', '/admin/bookings'),
    'Daftar booking belum dapat dimuat.',
    _bookingRecordFromJson,
  );

  @override
  Future<BookingRecord> updateBookingPayment({
    required int bookingId,
    required String paymentStatus,
  }) async {
    final response = await _request(
      'PATCH',
      '/admin/bookings/$bookingId/payment',
      body: {'payment_status': paymentStatus},
    );
    return BookingRecord.fromJson(
      _normalizeBookingData(
        _requiredDataMap(response, 'Data booking dari server tidak valid.'),
      ),
    );
  }

  BookingRecord _bookingRecordFromJson(Map<String, dynamic> json) =>
      BookingRecord.fromJson(_normalizeBookingData(json));

  Map<String, dynamic> _normalizeBookingData(Map<String, dynamic> json) {
    final proofValue = json['payment_proof_url'];
    if (proofValue is! String || proofValue.trim().isEmpty) return json;

    final proofUri = Uri.parse(proofValue.trim());
    final apiUri = Uri.parse(_baseUrl);
    Uri normalizedUri;
    if (proofUri.hasScheme) {
      final isLoopbackHost = const {
        'localhost',
        '127.0.0.1',
        '::1',
      }.contains(proofUri.host.toLowerCase());
      normalizedUri = isLoopbackHost
          ? Uri(
              scheme: apiUri.scheme,
              host: apiUri.host,
              port: apiUri.hasPort ? apiUri.port : null,
              path: proofUri.path,
              query: proofUri.hasQuery ? proofUri.query : null,
              fragment: proofUri.hasFragment ? proofUri.fragment : null,
            )
          : proofUri;
    } else if (proofUri.hasAuthority) {
      normalizedUri = apiUri.resolveUri(proofUri);
    } else {
      final path = proofUri.path;
      final normalizedPath = path.startsWith('/')
          ? path
          : path.startsWith('storage/')
          ? '/$path'
          : '/storage/$path';
      normalizedUri = Uri(
        scheme: apiUri.scheme,
        host: apiUri.host,
        port: apiUri.hasPort ? apiUri.port : null,
        path: normalizedPath,
        query: proofUri.hasQuery ? proofUri.query : null,
        fragment: proofUri.hasFragment ? proofUri.fragment : null,
      );
    }

    return {...json, 'payment_proof_url': normalizedUri.toString()};
  }

  @override
  Future<List<DamageReport>> fetchDamageReports() async => _listFromResponse(
    await _request('GET', '/damage-reports/mine'),
    'Daftar laporan dari server tidak valid.',
    DamageReport.fromJson,
  );

  @override
  Future<List<ComplaintTicket>> fetchComplaints() async => _listFromResponse(
    await _request('GET', '/complaints/mine'),
    'Daftar keluhan dari server tidak valid.',
    ComplaintTicket.fromJson,
  );

  @override
  Future<ComplaintTicket> createComplaint({
    required String title,
    required String category,
    required String description,
  }) async {
    final response = await _request(
      'POST',
      '/complaints',
      body: {'title': title, 'category': category, 'description': description},
    );
    return ComplaintTicket.fromJson(
      _requiredDataMap(response, 'Data keluhan dari server tidak valid.'),
    );
  }

  @override
  Future<List<ComplaintTicket>> fetchAdminComplaints() async =>
      _listFromResponse(
        await _request('GET', '/admin/complaints'),
        'Daftar keluhan belum dapat dimuat.',
        ComplaintTicket.fromJson,
      );

  @override
  Future<ComplaintTicket> updateComplaint({
    required int complaintId,
    required String status,
    String? note,
  }) async {
    final response = await _request(
      'PATCH',
      '/admin/complaints/$complaintId',
      body: {'status': status, 'note': note},
    );
    return ComplaintTicket.fromJson(
      _requiredDataMap(response, 'Data keluhan dari server tidak valid.'),
    );
  }

  @override
  Future<DamageReport> createDamageReport({
    required String category,
    required String description,
    String? photoFileName,
    Uint8List? photoBytes,
  }) async {
    final request = await _multipartRequest('/damage-reports');
    request.fields.addAll({'category': category, 'description': description});
    if (photoFileName != null && photoBytes != null) {
      _addImageFile(request, 'photo', photoFileName, photoBytes);
    }

    return DamageReport.fromJson(
      _requiredDataMap(
        await _send(request, timeout: const Duration(seconds: 30)),
        'Data laporan dari server tidak valid.',
      ),
    );
  }

  @override
  Future<List<HandoverRecord>> fetchHandovers() async => _listFromResponse(
    await _request('GET', '/handovers/mine'),
    'Daftar serah-terima dari server tidak valid.',
    HandoverRecord.fromJson,
  );

  @override
  Future<HandoverRecord> createHandover({
    required String type,
    required List<HandoverItemSubmission> items,
    required Uint8List signatureBytes,
    String? notes,
    String? photoFileName,
    Uint8List? photoBytes,
  }) async {
    final request = await _multipartRequest('/handovers');
    request.fields['type'] = type;
    if (notes != null && notes.trim().isNotEmpty) {
      request.fields['notes'] = notes.trim();
    }
    for (var index = 0; index < items.length; index++) {
      request.fields['items[$index][item_name]'] = items[index].itemName;
      request.fields['items[$index][condition]'] = items[index].condition;
    }
    request.files.add(
      http.MultipartFile.fromBytes(
        'signature',
        signatureBytes,
        filename: 'tanda-tangan.png',
        contentType: MediaType('image', 'png'),
      ),
    );
    if (photoFileName != null && photoBytes != null) {
      _addImageFile(request, 'photo', photoFileName, photoBytes);
    }

    return HandoverRecord.fromJson(
      _requiredDataMap(
        await _send(request, timeout: const Duration(seconds: 30)),
        'Data serah-terima dari server tidak valid.',
      ),
    );
  }

  @override
  Future<SupportThread> fetchSupportThread() async {
    final data = _requiredDataMap(
      await _request('GET', '/support/messages'),
      'Data percakapan dari server tidak valid.',
    );
    return SupportThread.fromJson(data);
  }

  @override
  Future<SupportMessage> sendSupportMessage(String body) async {
    final response = await _request(
      'POST',
      '/support/messages',
      body: {'body': body},
    );
    return SupportMessage.fromJson(
      _requiredDataMap(response, 'Data pesan dari server tidak valid.'),
    );
  }

  @override
  Future<List<SupportConversation>> fetchSupportInbox() async =>
      _listFromResponse(
        await _request('GET', '/admin/support/conversations'),
        'Daftar percakapan dari server tidak valid.',
        SupportConversation.fromJson,
      );

  @override
  Future<AdminSupportThread> fetchAdminSupportThread(int conversationId) async {
    final data = _requiredDataMap(
      await _request('GET', '/admin/support/conversations/$conversationId'),
      'Data percakapan dari server tidak valid.',
    );
    return AdminSupportThread.fromJson(data);
  }

  @override
  Future<SupportMessage> replyToSupportConversation(
    int conversationId,
    String body,
  ) async {
    final response = await _request(
      'POST',
      '/admin/support/conversations/$conversationId/messages',
      body: {'body': body},
    );
    return SupportMessage.fromJson(
      _requiredDataMap(response, 'Data pesan dari server tidak valid.'),
    );
  }

  @override
  Future<BookingReceipt> createBooking({
    required int roomId,
    required DateTime startDate,
    required int durationMonths,
    required int occupants,
    required String proofFileName,
    required Uint8List proofBytes,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/bookings'),
    )..headers['Accept'] = 'application/json';
    final token = await readToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.fields.addAll({
      'room_id': '$roomId',
      'start_date': _formatDate(startDate),
      'duration_months': '$durationMonths',
      'occupants': '$occupants',
    });

    final extension = proofFileName.split('.').last.toLowerCase();
    final mediaType = switch (extension) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'pdf' => MediaType('application', 'pdf'),
      _ => throw const ApiException(
        message: 'Bukti pembayaran harus berupa JPG, PNG, atau PDF.',
      ),
    };
    request.files.add(
      http.MultipartFile.fromBytes(
        'payment_proof',
        proofBytes,
        filename: proofFileName,
        contentType: mediaType,
      ),
    );

    final response = await _send(request);
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Data booking dari server tidak valid.',
      );
    }
    return BookingReceipt.fromJson(data);
  }

  AuthResult _authResultFrom(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic> ||
        data['user'] is! Map<String, dynamic> ||
        data['token'] is! String ||
        (data['token'] as String).isEmpty) {
      throw const ApiException(
        message: 'Respons autentikasi dari server tidak valid.',
      );
    }

    return AuthResult(
      user: AppUser.fromJson(data['user'] as Map<String, dynamic>),
      token: data['token'] as String,
    );
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool includeToken = true,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';

    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    if (includeToken) {
      final token = await readToken();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
    }

    return _send(request);
  }

  Future<Map<String, dynamic>> _send(
    http.BaseRequest request, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    late final http.Response response;
    try {
      final streamed = await _httpClient.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException(
        message:
            'Server tidak merespons. Pastikan HP dan laptop berada di Wi-Fi yang sama dan alamat API benar.',
      );
    } on SocketException {
      throw const ApiException(
        message:
            'Tidak dapat terhubung ke server. Pastikan HP dan laptop berada di Wi-Fi yang sama dan alamat API benar.',
      );
    } on http.ClientException {
      throw const ApiException(
        message:
            'Tidak dapat terhubung ke server. Pastikan HP dan laptop berada di Wi-Fi yang sama dan alamat API benar.',
      );
    }

    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        statusCode: response.statusCode,
        message: 'Server mengirim respons yang tidak dapat dibaca.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw ApiException(
        statusCode: response.statusCode,
        message: 'Format respons server tidak valid.',
      );
    }

    if (response.statusCode == 401) {
      debugPrint('API unauthorized: ${request.method} ${request.url.path}');
      final sessionCheckPath = Uri.parse('$_baseUrl/me').path;
      final sessionIsUnauthorized = request.url.path == sessionCheckPath ||
          await _sessionIsUnauthorized();
      if (sessionIsUnauthorized) {
        if (_unauthorizedHandler case final handler?) {
          await handler();
        } else {
          await clearToken();
        }
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        statusCode: response.statusCode,
        message: decoded['message'] as String? ?? 'Permintaan gagal.',
        errors: _parseErrors(decoded['errors']),
      );
    }

    return decoded;
  }

  Future<bool> _sessionIsUnauthorized() async {
    final token = await readToken();
    if (token == null || token.isEmpty) return true;

    final request = http.Request('GET', Uri.parse('$_baseUrl/me'))
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer $token';

    try {
      final streamed = await _httpClient.send(request).timeout(
        const Duration(seconds: 8),
      );
      final response = await http.Response.fromStream(streamed).timeout(
        const Duration(seconds: 8),
      );
      return response.statusCode == 401;
    } on TimeoutException {
      return false;
    } on SocketException {
      return false;
    } on http.ClientException {
      return false;
    }
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  List<T> _listFromResponse<T>(
    Map<String, dynamic> response,
    String errorMessage,
    T Function(Map<String, dynamic>) parse,
  ) {
    final payload = response['data'] ?? response['items'] ?? response['records'];
    final data = _extractListData(payload);
    if (data is! List) {
      throw ApiException(message: errorMessage);
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(parse)
        .toList(growable: false);
  }

  Map<String, dynamic> _requiredDataMap(
    Map<String, dynamic> response,
    String errorMessage,
  ) {
    final payload = response['data'] ?? response['item'] ?? response['record'];
    final data = _extractMapData(payload);
    if (data is! Map<String, dynamic>) {
      throw ApiException(message: errorMessage);
    }
    return data;
  }

  Object? _extractListData(Object? data) {
    if (data is List) return data;
    if (data is! Map) return data;

    if (data.length == 1) {
      final singleValue = data.values.first;
      if (singleValue is List) return singleValue;
    }

    for (final key in const ['rooms', 'items', 'data', 'results', 'records']) {
      final value = data[key];
      if (value is List) return value;
    }

    return data;
  }

  Object? _extractMapData(Object? data) {
    if (data is! Map) return data;

    if (data.length == 1) {
      final singleValue = data.values.first;
      if (singleValue is Map) return singleValue;
    }

    if (data.length == 1 && data.containsKey('data') && data['data'] is Map) {
      return data['data'];
    }

    return data;
  }

  Future<http.MultipartRequest> _multipartRequest(String path) async {
    final request = http.MultipartRequest('POST', Uri.parse('$_baseUrl$path'))
      ..headers['Accept'] = 'application/json';
    final token = await readToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    return request;
  }

  void _addImageFile(
    http.MultipartRequest request,
    String field,
    String fileName,
    Uint8List bytes,
  ) {
    final extension = fileName.split('.').last.toLowerCase();
    final subtype = switch (extension) {
      'jpg' || 'jpeg' => 'jpeg',
      'png' => 'png',
      _ => throw const ApiException(
        message: 'Berkas gambar harus berupa JPG atau PNG.',
      ),
    };
    request.files.add(
      http.MultipartFile.fromBytes(
        field,
        bytes,
        filename: fileName,
        contentType: MediaType('image', subtype),
      ),
    );
  }

  Map<String, List<String>> _parseErrors(Object? value) {
    if (value is! Map<String, dynamic>) {
      return const {};
    }

    return value.map((key, messages) {
      if (messages is String) {
        return MapEntry(key, [messages]);
      }
      if (messages is List) {
        return MapEntry(key, messages.whereType<String>().toList());
      }
      return MapEntry(key, const <String>[]);
    });
  }
}
