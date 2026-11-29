import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/view_model_support.dart';
import '../booking_repository.dart';
import '../housing_repository.dart';
import '../models/booking_receipt.dart';
import '../models/room.dart';

class BookingViewModel extends ChangeNotifier with SafeNotifier {
  BookingViewModel({
    required HousingRepository housing,
    required BookingRepository bookings,
  })  : _housing = housing,
        _bookings = bookings;

  final HousingRepository _housing;
  final BookingRepository _bookings;

  LoadStatus _roomStatus = LoadStatus.loading;
  Room? _room;
  String? _roomError;

  bool _submitting = false;
  String? _errorMessage;
  String? _startDateError;
  String? _proofError;

  LoadStatus get roomStatus => _roomStatus;
  Room? get room => _room;
  String? get roomError => _roomError;
  bool get submitting => _submitting;
  String? get errorMessage => _errorMessage;
  String? get startDateError => _startDateError;
  String? get proofError => _proofError;

  Future<void> loadRoom(int roomId) async {
    _roomStatus = LoadStatus.loading;
    _roomError = null;
    notifyListeners();
    try {
      _room = await _housing.fetchRoom(roomId);
      _roomStatus = LoadStatus.success;
    } on ApiException catch (error) {
      _roomStatus = LoadStatus.error;
      _roomError = error.message;
    } catch (_) {
      _roomStatus = LoadStatus.error;
      _roomError = 'Informasi kamar belum dapat dimuat.';
    }
    notifyListeners();
  }

  /// Mengirim pengajuan. Mengembalikan receipt bila sukses, null bila gagal.
  /// Error 422 dipetakan per field (start_date, payment_proof).
  Future<BookingReceipt?> submit({
    required int roomId,
    required DateTime startDate,
    required int durationMonths,
    required int occupants,
    required String proofFileName,
    required Uint8List proofBytes,
  }) async {
    if (_submitting) return null;
    _submitting = true;
    _errorMessage = null;
    _startDateError = null;
    _proofError = null;
    notifyListeners();

    try {
      return await _bookings.createBooking(
        roomId: roomId,
        startDate: startDate,
        durationMonths: durationMonths,
        occupants: occupants,
        proofFileName: proofFileName,
        proofBytes: proofBytes,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
      _proofError = error.firstErrorFor('payment_proof');
      _startDateError = error.firstErrorFor('start_date');
      return null;
    } catch (_) {
      _errorMessage =
          'Pengajuan booking gagal dikirim. Periksa koneksi lalu coba lagi.';
      return null;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  void clearStartDateError() {
    if (_startDateError == null) return;
    _startDateError = null;
    notifyListeners();
  }

  void clearErrors() {
    _errorMessage = null;
    _startDateError = null;
    _proofError = null;
    notifyListeners();
  }
}