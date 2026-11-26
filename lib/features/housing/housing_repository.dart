import 'dart:typed_data';

import 'models/announcement.dart';
import 'models/booking_receipt.dart';
import 'models/room.dart';

abstract interface class HousingRepository {
  Future<List<Room>> fetchRooms();

  Future<Room> fetchRoom(int id);

  Future<List<Announcement>> fetchAnnouncements();

  Future<BookingReceipt> createBooking({
    required int roomId,
    required DateTime startDate,
    required int durationMonths,
    required int occupants,
    required String proofFileName,
    required Uint8List proofBytes,
  });
}
