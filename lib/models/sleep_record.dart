import 'dart:convert';

class SleepRecord {
  final String id;
  final DateTime date;
  final int durationMinutes;
  final int sleepQuality; // 1 to 5
  final int sheepCounted;
  final String notes;

  SleepRecord({
    required this.id,
    required this.date,
    required this.durationMinutes,
    required this.sleepQuality,
    required this.sheepCounted,
    required this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'durationMinutes': durationMinutes,
      'sleepQuality': sleepQuality,
      'sheepCounted': sheepCounted,
      'notes': notes,
    };
  }

  factory SleepRecord.fromMap(Map<String, dynamic> map) {
    return SleepRecord(
      id: map['id'] ?? '',
      date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
      durationMinutes: map['durationMinutes'] ?? 0,
      sleepQuality: map['sleepQuality'] ?? 3,
      sheepCounted: map['sheepCounted'] ?? 0,
      notes: map['notes'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory SleepRecord.fromJson(String source) => SleepRecord.fromMap(json.decode(source));
}
