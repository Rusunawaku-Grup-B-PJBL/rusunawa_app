class BookingReceipt {
  const BookingReceipt({
    required this.id,
    required this.roomName,
    required this.roomCode,
    required this.deposit,
    required this.startDate,
    required this.endDate,
    required this.durationMonths,
    required this.occupants,
    required this.paymentStatusLabel,
    required this.statusLabel,
  });

  final int id;
  final String roomName;
  final String roomCode;
  final int deposit;
  final DateTime? startDate;
  final DateTime? endDate;
  final int durationMonths;
  final int occupants;
  final String paymentStatusLabel;
  final String statusLabel;

  factory BookingReceipt.fromJson(Map<String, dynamic> json) {
    final room = json['room'];
    final roomData = room is Map<String, dynamic> ? room : const {};

    return BookingReceipt(
      id: json['id'] is num ? (json['id'] as num).toInt() : 0,
      roomName: roomData['name'] as String? ?? 'Kamar',
      roomCode: roomData['code'] as String? ?? '',
      deposit: roomData['deposit'] is num
          ? (roomData['deposit'] as num).toInt()
          : 0,
      startDate: DateTime.tryParse(json['start_date'] as String? ?? ''),
      endDate: DateTime.tryParse(json['end_date'] as String? ?? ''),
      durationMonths: json['duration_months'] is num
          ? (json['duration_months'] as num).toInt()
          : 0,
      occupants: json['occupants'] is num
          ? (json['occupants'] as num).toInt()
          : 0,
      paymentStatusLabel:
          json['payment_status_label'] as String? ?? 'Menunggu verifikasi',
      statusLabel: json['status_label'] as String? ?? 'Aktif',
    );
  }
}
