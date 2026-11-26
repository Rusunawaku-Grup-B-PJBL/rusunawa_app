class HandoverRecord {
  const HandoverRecord({
    required this.id,
    required this.bookingId,
    required this.roomCode,
    required this.type,
    required this.typeLabel,
    required this.notes,
    required this.photoUrl,
    required this.signatureUrl,
    required this.items,
    required this.createdAt,
  });

  final int id;
  final int bookingId;
  final String roomCode;
  final String type;
  final String typeLabel;
  final String? notes;
  final String? photoUrl;
  final String? signatureUrl;
  final List<HandoverItem> items;
  final DateTime? createdAt;

  factory HandoverRecord.fromJson(Map<String, dynamic> json) {
    final itemValues = json['items'];
    return HandoverRecord(
      id: _asInt(json['id']),
      bookingId: _asInt(json['booking_id']),
      roomCode: json['room_code'] as String? ?? '',
      type: json['type'] as String? ?? '',
      typeLabel: json['type_label'] as String? ?? '',
      notes: json['notes'] as String?,
      photoUrl: json['photo_url'] as String?,
      signatureUrl: json['signature_url'] as String?,
      items: itemValues is List
          ? itemValues
                .whereType<Map<String, dynamic>>()
                .map(HandoverItem.fromJson)
                .toList(growable: false)
          : const [],
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }
}

class HandoverItem {
  const HandoverItem({required this.itemName, required this.condition});

  final String itemName;
  final String condition;

  factory HandoverItem.fromJson(Map<String, dynamic> json) => HandoverItem(
    itemName: json['item_name'] as String? ?? '',
    condition: json['condition'] as String? ?? '',
  );
}

class HandoverItemSubmission {
  const HandoverItemSubmission({
    required this.itemName,
    required this.condition,
  });

  final String itemName;
  final String condition;
}

int _asInt(Object? value) => value is num ? value.toInt() : 0;
