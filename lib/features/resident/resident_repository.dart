import 'dart:typed_data';

import '../housing/housing_repository.dart';
import 'models/booking_record.dart';
import 'models/complaint_ticket.dart';
import 'models/damage_report.dart';
import 'models/handover_record.dart';
import 'models/support_message.dart';

abstract interface class ResidentRepository implements HousingRepository {
  Future<void> markAnnouncementRead(int announcementId);

  Future<List<BookingRecord>> fetchMyBookings();

  Future<BookingRecord> cancelBooking(int bookingId);

  Future<List<BookingRecord>> fetchAdminBookings();

  Future<BookingRecord> updateBookingPayment({
    required int bookingId,
    required String paymentStatus,
  });

  Future<List<DamageReport>> fetchDamageReports();

  Future<List<ComplaintTicket>> fetchComplaints();

  Future<ComplaintTicket> createComplaint({
    required String title,
    required String category,
    required String description,
  });

  Future<List<ComplaintTicket>> fetchAdminComplaints();

  Future<ComplaintTicket> updateComplaint({
    required int complaintId,
    required String status,
    String? note,
  });

  Future<DamageReport> createDamageReport({
    required String category,
    required String description,
    String? photoFileName,
    Uint8List? photoBytes,
  });

  Future<List<HandoverRecord>> fetchHandovers();

  Future<HandoverRecord> createHandover({
    required String type,
    required List<HandoverItemSubmission> items,
    required Uint8List signatureBytes,
    String? notes,
    String? photoFileName,
    Uint8List? photoBytes,
  });

  Future<SupportThread> fetchSupportThread();

  Future<SupportMessage> sendSupportMessage(String body);

  Future<List<SupportConversation>> fetchSupportInbox();

  Future<AdminSupportThread> fetchAdminSupportThread(int conversationId);

  Future<SupportMessage> replyToSupportConversation(
    int conversationId,
    String body,
  );
}
