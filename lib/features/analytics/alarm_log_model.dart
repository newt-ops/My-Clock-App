class AlarmLogModel {
  final int? id;
  final int alarmId;
  final String label;
  final int scheduledAtMs;
  final int dismissedAtMs;
  final int attempts;
  final int phraseLength;

  const AlarmLogModel({
    this.id,
    required this.alarmId,
    required this.label,
    required this.scheduledAtMs,
    required this.dismissedAtMs,
    required this.attempts,
    required this.phraseLength,
  });

  Map<String, dynamic> toDbMap() => {
        if (id != null) 'id': id,
        'alarm_id': alarmId,
        'label': label,
        'scheduled_at_ms': scheduledAtMs,
        'dismissed_at_ms': dismissedAtMs,
        'attempts': attempts,
        'phrase_length': phraseLength,
      };

  factory AlarmLogModel.fromDbMap(Map<String, dynamic> map) {
    return AlarmLogModel(
      id: map['id'] as int?,
      alarmId: map['alarm_id'] as int,
      label: map['label'] as String? ?? 'Alarm',
      scheduledAtMs: map['scheduled_at_ms'] as int,
      dismissedAtMs: map['dismissed_at_ms'] as int,
      attempts: map['attempts'] as int? ?? 1,
      phraseLength: map['phrase_length'] as int? ?? 0,
    );
  }
}
