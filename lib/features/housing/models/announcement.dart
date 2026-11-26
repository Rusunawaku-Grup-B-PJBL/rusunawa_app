class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.publishedAt,
    required this.isRead,
  });

  final int id;
  final String title;
  final String body;
  final DateTime? publishedAt;
  final bool isRead;

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: _asInt(json['id']),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
      isRead: json['is_read'] == true,
    );
  }
}

int _asInt(Object? value) => value is num ? value.toInt() : 0;
