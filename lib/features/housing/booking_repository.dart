import 'dart:typed_data';

import 'models/booking_receipt.dart';

/// Repository untuk transaksi booking.
abstract interface class BookingRepository {
  Future<BookingReceipt> createBooking({
    required int roomId,
    required DateTime startDate,
    required int durationMonths,
    required int occupants,
    required String proofFileName,
    required Uint8List proofBytes,
  });
}