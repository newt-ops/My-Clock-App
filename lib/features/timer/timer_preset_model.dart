import 'package:flutter/cupertino.dart';
import '../../core/theme/app_theme.dart';

class PresetCategoryDefaults {
  static const List<String> builtIn = ['Study', 'Work', 'Focus', 'Break'];

  static const List<Color> palette = [
    AppColors.lightPrimary,
    AppColors.activeOrange,
    AppColors.appleGreen,
    AppColors.appleIndigo,
    AppColors.applePink,
    AppColors.appleTeal,
    AppColors.applePurple,
    AppColors.appleRed,
  ];
}

class TimerPresetModel {
  final int? id;
  final String label;
  final int durationSeconds;
  final String category;
  final int colorValue;
  final int sortOrder;

  const TimerPresetModel({
    this.id,
    required this.label,
    required this.durationSeconds,
    required this.category,
    required this.colorValue,
    required this.sortOrder,
  });

  Color get color => Color(colorValue);

  TimerPresetModel copyWith({
    int? id,
    String? label,
    int? durationSeconds,
    String? category,
    int? colorValue,
    int? sortOrder,
  }) {
    return TimerPresetModel(
      id: id ?? this.id,
      label: label ?? this.label,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      category: category ?? this.category,
      colorValue: colorValue ?? this.colorValue,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toDbMap() => {
        if (id != null) 'id': id,
        'label': label,
        'duration_seconds': durationSeconds,
        'category': category,
        'color_value': colorValue,
        'sort_order': sortOrder,
      };

  factory TimerPresetModel.fromDbMap(Map<String, dynamic> map) {
    return TimerPresetModel(
      id: map['id'] as int?,
      label: map['label'] as String,
      durationSeconds: map['duration_seconds'] as int,
      category: map['category'] as String,
      colorValue: map['color_value'] as int,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }

  String get formattedDuration {
    final hours = durationSeconds ~/ 3600;
    final mins = (durationSeconds % 3600) ~/ 60;
    final secs = durationSeconds % 60;
    if (hours > 0) {
      return secs > 0
          ? '${hours}h ${mins}m ${secs}s'
          : (mins > 0 ? '${hours}h ${mins}m' : '${hours}h');
    }
    if (mins > 0) {
      return secs > 0 ? '${mins}m ${secs}s' : '$mins min';
    }
    return '${secs}s';
  }
}
