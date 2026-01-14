enum ReminderFrequency {
  daily,
  weekly,
  monthly;

  String get displayName {
    switch (this) {
      case ReminderFrequency.daily:
        return 'Harian';
      case ReminderFrequency.weekly:
        return 'Mingguan';
      case ReminderFrequency.monthly:
        return 'Bulanan';
    }
  }
}

class SopReminder {
  final int? id;
  final int sopId;
  final ReminderFrequency frequency;
  final String time; // Format: HH:mm
  final bool enabled;
  final DateTime? lastTriggered;

  SopReminder({
    this.id,
    required this.sopId,
    required this.frequency,
    required this.time,
    this.enabled = true,
    this.lastTriggered,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sop_id': sopId,
      'frequency': frequency.name,
      'time': time,
      'enabled': enabled ? 1 : 0,
      'last_triggered': lastTriggered?.toIso8601String(),
    };
  }

  factory SopReminder.fromMap(Map<String, dynamic> map) {
    return SopReminder(
      id: map['id'] as int?,
      sopId: map['sop_id'] as int,
      frequency: ReminderFrequency.values.firstWhere(
        (e) => e.name == map['frequency'],
      ),
      time: map['time'] as String,
      enabled: map['enabled'] == 1,
      lastTriggered: map['last_triggered'] != null
          ? DateTime.parse(map['last_triggered'] as String)
          : null,
    );
  }

  SopReminder copyWith({
    int? id,
    int? sopId,
    ReminderFrequency? frequency,
    String? time,
    bool? enabled,
    DateTime? lastTriggered,
  }) {
    return SopReminder(
      id: id ?? this.id,
      sopId: sopId ?? this.sopId,
      frequency: frequency ?? this.frequency,
      time: time ?? this.time,
      enabled: enabled ?? this.enabled,
      lastTriggered: lastTriggered ?? this.lastTriggered,
    );
  }
}
