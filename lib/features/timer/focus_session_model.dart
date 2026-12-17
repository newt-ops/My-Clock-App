class FocusSessionModel {
  final int? id;
  final int? presetId;
  final String label;
  final String category;
  final int colorValue;
  final int startedAtMs;
  final int endedAtMs;
  final int plannedSeconds;
  final int actualSeconds;
  final bool completed;

  const FocusSessionModel({
    this.id,
    this.presetId,
    required this.label,
    required this.category,
    required this.colorValue,
    required this.startedAtMs,
    required this.endedAtMs,
    required this.plannedSeconds,
    required this.actualSeconds,
    required this.completed,
  });

  Map<String, dynamic> toDbMap() => {
        if (id != null) 'id': id,
        'preset_id': presetId,
        'label': label,
        'category': category,
        'color_value': colorValue,
        'started_at_ms': startedAtMs,
        'ended_at_ms': endedAtMs,
        'planned_seconds': plannedSeconds,
        'actual_seconds': actualSeconds,
        'completed': completed ? 1 : 0,
      };

  factory FocusSessionModel.fromDbMap(Map<String, dynamic> map) {
    return FocusSessionModel(
      id: map['id'] as int?,
      presetId: map['preset_id'] as int?,
      label: map['label'] as String? ?? 'Focus',
      category: map['category'] as String? ?? 'Focus',
      colorValue: map['color_value'] as int? ?? 0xFF007AFF,
      startedAtMs: map['started_at_ms'] as int,
      endedAtMs: map['ended_at_ms'] as int,
      plannedSeconds: map['planned_seconds'] as int,
      actualSeconds: map['actual_seconds'] as int,
      completed: (map['completed'] as int? ?? 1) == 1,
    );
  }
}
