class DamageReport {
  const DamageReport({
    required this.id,
    required this.roomCode,
    required this.category,
    required this.categoryLabel,
    required this.description,
    required this.photoUrl,
    required this.status,
    required this.statusLabel,
    required this.technicianName,
    required this.logs,
    required this.createdAt,
  });

  final int id;
  final String roomCode;
  final String category;
  final String categoryLabel;
  final String description;
  final String? photoUrl;
  final String status;
  final String statusLabel;
  final String? technicianName;
  final List<DamageReportLog> logs;
  final DateTime? createdAt;

  factory DamageReport.fromJson(Map<String, dynamic> json) {
    final logValues = json['logs'];
    return DamageReport(
      id: _asInt(json['id']),
      roomCode: json['room_code'] as String? ?? '',
      category: json['category'] as String? ?? '',
      categoryLabel: json['category_label'] as String? ?? '',
      description: json['description'] as String? ?? '',
      photoUrl: json['photo_url'] as String?,
      status: json['status'] as String? ?? '',
      statusLabel: json['status_label'] as String? ?? '',
      technicianName: json['technician_name'] as String?,
      logs: logValues is List
          ? logValues
                .whereType<Map<String, dynamic>>()
                .map(DamageReportLog.fromJson)
                .toList(growable: false)
          : const [],
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }
}

class DamageReportLog {
  const DamageReportLog({
    required this.statusLabel,
    required this.note,
    required this.createdAt,
  });

  final String statusLabel;
  final String? note;
  final DateTime? createdAt;

  factory DamageReportLog.fromJson(Map<String, dynamic> json) =>
      DamageReportLog(
        statusLabel: json['status_label'] as String? ?? '',
        note: json['note'] as String?,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      );
}

int _asInt(Object? value) => value is num ? value.toInt() : 0;
