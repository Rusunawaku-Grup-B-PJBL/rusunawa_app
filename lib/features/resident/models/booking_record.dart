class BookingRecord {
  const BookingRecord({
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
    required this.checkinDone,
    required this.checkoutDone,
    required this.createdAt,
    this.paymentStatus = 'menunggu',
    this.status = '',
    this.paymentProofUrl,
    this.userName,
    this.userNim,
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
  final bool checkinDone;
  final bool checkoutDone;
  final DateTime? createdAt;
  final String paymentStatus;
  final String status;
  final String? paymentProofUrl;
  final String? userName;
  final String? userNim;

  factory BookingRecord.fromJson(Map<String, dynamic> json) {
    final roomValue = json['room'];
    final room = roomValue is Map<String, dynamic> ? roomValue : const {};
    final userValue = json['user'];
    final user = userValue is Map<String, dynamic> ? userValue : const {};

    return BookingRecord(
      id: _asInt(json['id']),
      roomName: room['name'] as String? ?? 'Kamar',
      roomCode: room['code'] as String? ?? '',
      deposit: _asInt(room['deposit']),
      startDate: DateTime.tryParse(json['start_date'] as String? ?? ''),
      endDate: DateTime.tryParse(json['end_date'] as String? ?? ''),
      durationMonths: _asInt(json['duration_months']),
      occupants: _asInt(json['occupants']),
      paymentStatusLabel:
          json['payment_status_label'] as String? ?? 'Menunggu verifikasi',
          status: json['status'] as String? ?? '',
      statusLabel: json['status_label'] as String? ?? 'Aktif',
      checkinDone: json['checkin_done'] == true,
      checkoutDone: json['checkout_done'] == true,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      paymentStatus: json['payment_status'] as String? ?? 'menunggu',
      paymentProofUrl: json['payment_proof_url'] as String?,
      userName: user['name'] as String?,
      userNim: user['nim'] as String?,
    );
  }
}

int _asInt(Object? value) => value is num ? value.toInt() : 0;
