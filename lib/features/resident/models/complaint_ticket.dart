class ComplaintTicket {
  const ComplaintTicket({
    required this.id,
    required this.title,
    required this.category,
    required this.categoryLabel,
    required this.description,
    required this.status,
    required this.statusLabel,
    required this.logs,
    required this.createdAt,
    this.userName,
    this.userNim,
  });

  final int id;
  final String title;
  final String category;
  final String categoryLabel;
  final String description;
  final String status;
  final String statusLabel;
  final List<ComplaintTicketLog> logs;
  final DateTime? createdAt;
  final String? userName;
  final String? userNim;

  factory ComplaintTicket.fromJson(Map<String, dynamic> json) {
    final logValues = json['logs'];
    final userValue = json['user'];
    final user = userValue is Map<String, dynamic> ? userValue : const {};
    return ComplaintTicket(
      id: _asInt(json['id']),
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? '',
      categoryLabel: json['category_label'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? '',
      statusLabel: json['status_label'] as String? ?? '',
      logs: logValues is List
          ? logValues
                .whereType<Map<String, dynamic>>()
                .map(ComplaintTicketLog.fromJson)
                .toList(growable: false)
          : const [],
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      userName: user['name'] as String?,
      userNim: user['nim'] as String?,
    );
  }
}

class ComplaintTicketLog {
  const ComplaintTicketLog({
    required this.statusLabel,
    required this.note,
    required this.createdAt,
  });

  final String statusLabel;
  final String? note;
  final DateTime? createdAt;

  factory ComplaintTicketLog.fromJson(Map<String, dynamic> json) =>
      ComplaintTicketLog(
        statusLabel: json['status_label'] as String? ?? '',
        note: json['note'] as String?,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      );
}

int _asInt(Object? value) => value is num ? value.toInt() : 0;
