class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.body,
    required this.createdAt,
  });

  final int id;
  final int senderId;
  final String senderName;
  final String senderRole;
  final String body;
  final DateTime? createdAt;

  factory SupportMessage.fromJson(Map<String, dynamic> json) => SupportMessage(
    id: _asInt(json['id']),
    senderId: _asInt(json['sender_id']),
    senderName: json['sender_name'] as String? ?? '',
    senderRole: json['sender_role'] as String? ?? '',
    body: json['body'] as String? ?? '',
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
  );
}

class SupportThread {
  const SupportThread({required this.conversationId, required this.messages});

  final int? conversationId;
  final List<SupportMessage> messages;

  factory SupportThread.fromJson(Map<String, dynamic> json) {
    final messageValues = json['messages'];
    return SupportThread(
      conversationId: json['conversation_id'] is num
          ? (json['conversation_id'] as num).toInt()
          : null,
      messages: messageValues is List
          ? messageValues
                .whereType<Map<String, dynamic>>()
                .map(SupportMessage.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

class SupportConversation {
  const SupportConversation({
    required this.id,
    required this.status,
    required this.userName,
    required this.userNim,
    required this.unreadCount,
    required this.latestMessage,
  });

  final int id;
  final String status;
  final String userName;
  final String userNim;
  final int unreadCount;
  final SupportMessage? latestMessage;

  factory SupportConversation.fromJson(Map<String, dynamic> json) {
    final userValue = json['user'];
    final user = userValue is Map<String, dynamic> ? userValue : const {};
    final messageValue = json['latest_message'];

    return SupportConversation(
      id: _asInt(json['id']),
      status: json['status'] as String? ?? 'open',
      userName: user['name'] as String? ?? '',
      userNim: user['nim'] as String? ?? '',
      unreadCount: _asInt(json['unread_count']),
      latestMessage: messageValue is Map<String, dynamic>
          ? SupportMessage.fromJson(messageValue)
          : null,
    );
  }
}

class AdminSupportThread {
  const AdminSupportThread({
    required this.conversationId,
    required this.status,
    required this.userName,
    required this.messages,
  });

  final int conversationId;
  final String status;
  final String userName;
  final List<SupportMessage> messages;

  factory AdminSupportThread.fromJson(Map<String, dynamic> json) {
    final userValue = json['user'];
    final user = userValue is Map<String, dynamic> ? userValue : const {};
    final messageValues = json['messages'];
    return AdminSupportThread(
      conversationId: _asInt(json['id']),
      status: json['status'] as String? ?? 'open',
      userName: user['name'] as String? ?? '',
      messages: messageValues is List
          ? messageValues
                .whereType<Map<String, dynamic>>()
                .map(SupportMessage.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

int _asInt(Object? value) => value is num ? value.toInt() : 0;
