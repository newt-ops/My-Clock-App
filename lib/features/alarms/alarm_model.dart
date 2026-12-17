import 'dart:convert';

class AlarmToneOption {
  final String id;
  final String label;
  final String subtitle;

  const AlarmToneOption({
    required this.id,
    required this.label,
    required this.subtitle,
  });

  static const List<AlarmToneOption> all = [
    AlarmToneOption(
      id: 'radar',
      label: 'Radar',
      subtitle: 'Crisp classic wake pulse',
    ),
    AlarmToneOption(
      id: 'chimes',
      label: 'Chimes',
      subtitle: 'Warm harmonic bells',
    ),
    AlarmToneOption(
      id: 'sunrise',
      label: 'Sunrise',
      subtitle: 'Gentle ascending chord',
    ),
    AlarmToneOption(
      id: 'beacon',
      label: 'Beacon',
      subtitle: 'Clear bright double-chime',
    ),
    AlarmToneOption(
      id: 'system',
      label: 'Device Default',
      subtitle: 'Your Android alarm ringtone',
    ),
  ];

  static String labelFor(String id) {
    return all
        .firstWhere(
          (t) => t.id == id,
          orElse: () => all.first,
        )
        .label;
  }
}

class AlarmModel {
  final int? id;
  final int hour;
  final int minute;
  final String label;
  final String phrase;
  final bool isEnabled;
  final List<int> repeatDays; // ISO weekday 1=Mon .. 7=Sun
  final String toneId;
  final bool vibrate;
  final bool fadeIn;
  final int createdAtMs;

  const AlarmModel({
    this.id,
    required this.hour,
    required this.minute,
    required this.label,
    required this.phrase,
    required this.isEnabled,
    required this.repeatDays,
    required this.toneId,
    required this.vibrate,
    required this.fadeIn,
    required this.createdAtMs,
  });

  AlarmModel copyWith({
    int? id,
    int? hour,
    int? minute,
    String? label,
    String? phrase,
    bool? isEnabled,
    List<int>? repeatDays,
    String? toneId,
    bool? vibrate,
    bool? fadeIn,
    int? createdAtMs,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      phrase: phrase ?? this.phrase,
      isEnabled: isEnabled ?? this.isEnabled,
      repeatDays: repeatDays ?? this.repeatDays,
      toneId: toneId ?? this.toneId,
      vibrate: vibrate ?? this.vibrate,
      fadeIn: fadeIn ?? this.fadeIn,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }

  Map<String, dynamic> toDbMap() {
    final sortedDays = [...repeatDays]..sort();
    return {
      if (id != null) 'id': id,
      'hour': hour,
      'minute': minute,
      'label': label,
      'phrase': phrase,
      'is_enabled': isEnabled ? 1 : 0,
      'repeat_days': jsonEncode(sortedDays),
      'tone_id': toneId,
      'vibrate': vibrate ? 1 : 0,
      'fade_in': fadeIn ? 1 : 0,
      'created_at_ms': createdAtMs,
    };
  }

  factory AlarmModel.fromDbMap(Map<String, dynamic> map) {
    final rawDays = map['repeat_days'] as String? ?? '[]';
    final List<dynamic> decoded = jsonDecode(rawDays) as List<dynamic>;
    return AlarmModel(
      id: map['id'] as int?,
      hour: map['hour'] as int,
      minute: map['minute'] as int,
      label: map['label'] as String? ?? 'Alarm',
      phrase: map['phrase'] as String? ?? 'I am awake',
      isEnabled: (map['is_enabled'] as int? ?? 1) == 1,
      repeatDays: decoded.map((e) => (e as num).toInt()).toList()..sort(),
      toneId: map['tone_id'] as String? ?? 'radar',
      vibrate: (map['vibrate'] as int? ?? 1) == 1,
      fadeIn: (map['fade_in'] as int? ?? 1) == 1,
      createdAtMs: map['created_at_ms'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toNativeJson() => {
        'id': id ?? 0,
        'hour': hour,
        'minute': minute,
        'label': label,
        'phrase': phrase,
        'isEnabled': isEnabled,
        'repeatDays': repeatDays,
        'toneId': toneId,
        'vibrate': vibrate,
        'fadeIn': fadeIn,
      };

  String get formattedTime {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get repeatSummary {
    if (repeatDays.isEmpty) return 'Once';
    final sorted = [...repeatDays]..sort();
    if (sorted.length == 7) return 'Every day';
    if (sorted.length == 5 &&
        sorted.contains(1) &&
        sorted.contains(2) &&
        sorted.contains(3) &&
        sorted.contains(4) &&
        sorted.contains(5)) {
      return 'Weekdays';
    }
    if (sorted.length == 2 && sorted.contains(6) && sorted.contains(7)) {
      return 'Weekends';
    }
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    return sorted.map((d) => names[d] ?? '').join(', ');
  }
}
