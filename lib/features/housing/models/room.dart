class Room {
  const Room({
    required this.id,
    required this.code,
    required this.name,
    required this.floor,
    required this.gender,
    required this.genderLabel,
    required this.capacity,
    required this.deposit,
    required this.imageUrl,
    required this.remainingSlots,
    required this.availabilityStatus,
    required this.availabilityLabel,
    this.description,
    this.facilities = const [],
    this.schedule = const [],
  });

  final int id;
  final String code;
  final String name;
  final int floor;
  final String gender;
  final String genderLabel;
  final int capacity;
  final int deposit;
  final String? imageUrl;
  final int remainingSlots;
  final String availabilityStatus;
  final String availabilityLabel;
  final String? description;
  final List<String> facilities;
  final List<RoomDay> schedule;

  bool get isFull => remainingSlots <= 0;

  factory Room.fromJson(Map<String, dynamic> json) {
    final availability = _asMap(json['availability']);
    final facilitiesSource = json['facilities'] ?? json['facility_list'];
    final scheduleSource = json['schedule'] ?? json['schedules'];
    final rawName = json['name'] ?? json['room_name'] ?? json['title'];
    final rawCode = json['code'] ?? json['room_code'];
    final rawGender = json['gender'] ?? json['gender_type'];
    final rawGenderLabel = json['gender_label'] ?? json['gender_name'];
    final rawStatus = json['availability_status'] ?? availability['status'] ?? json['status'];
    final rawStatusLabel = json['availability_label'] ?? availability['label'] ?? json['status_label'];

    return Room(
      id: _asInt(json['id']),
      code: rawCode is String ? rawCode : '',
      name: rawName is String && rawName.trim().isNotEmpty
          ? rawName
          : 'Kamar ${rawCode is String ? rawCode : ''}',
      floor: _asInt(json['lantai']),
      gender: rawGender is String ? rawGender : '',
      genderLabel: rawGenderLabel is String ? rawGenderLabel : '',
      capacity: _asInt(json['capacity']),
      deposit: _asInt(json['deposit']),
      imageUrl: json['image_url'] as String?,
      remainingSlots: _asInt(json['remaining_slots']),
      availabilityStatus: rawStatus is String ? rawStatus : 'tersedia',
      availabilityLabel: rawStatusLabel is String ? rawStatusLabel : 'Tersedia',
      description: json['description'] as String?,
      facilities: _parseFacilities(facilitiesSource),
      schedule: _parseSchedule(scheduleSource),
    );
  }

  static List<String> _parseFacilities(Object? facilitiesSource) {
    if (facilitiesSource is! List) return const [];

    return facilitiesSource
        .map((entry) {
          if (entry is String) return entry;
          if (entry is Map) {
            final value = entry['name'] ?? entry['label'] ?? entry['title'] ?? entry['facility'];
            return value is String ? value : '';
          }
          return '';
        })
        .where((value) => value.trim().isNotEmpty)
        .toList(growable: false);
  }

  static List<RoomDay> _parseSchedule(Object? scheduleSource) {
    if (scheduleSource is! List) return const [];

    return scheduleSource
        .whereType<Map>()
        .map((entry) => RoomDay.fromJson(
              Map<String, dynamic>.from(entry),
            ))
        .toList(growable: false);
  }
}

class RoomDay {
  const RoomDay({
    required this.date,
    required this.dayLabel,
    required this.occupied,
    required this.capacity,
    required this.isFull,
  });

  final DateTime? date;
  final String dayLabel;
  final int occupied;
  final int capacity;
  final bool isFull;

  factory RoomDay.fromJson(Map<String, dynamic> json) {
    return RoomDay(
      date: DateTime.tryParse(json['date'] as String? ?? ''),
      dayLabel: json['day_label'] as String? ?? '',
      occupied: _asInt(json['occupied']),
      capacity: _asInt(json['capacity']),
      isFull: json['is_full'] == true,
    );
  }
}

Map<String, dynamic> _asMap(Object? value) =>
    value is Map<String, dynamic> ? value : const {};

int _asInt(Object? value) => value is num ? value.toInt() : 0;
