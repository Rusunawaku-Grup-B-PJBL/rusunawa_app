import 'booking_repository.dart';
import 'models/announcement.dart';
import 'models/room.dart';

/// Repository data utama (kamar dan pengumuman).
/// Tetap meng-implements BookingRepository supaya ApiClient dan kode lama
/// tidak perlu diubah.
abstract interface class HousingRepository implements BookingRepository {
  Future<List<Room>> fetchRooms();

  Future<Room> fetchRoom(int id);

  Future<List<Announcement>> fetchAnnouncements();
}