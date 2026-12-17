import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/services/database_service.dart';
import '../settings/settings_provider.dart';
import '../timer/focus_session_model.dart';
import 'alarm_log_model.dart';

enum AnalyticsRange { day, week, month }

class ChartBucket {
  final String label;
  final double minutes;

  const ChartBucket({required this.label, required this.minutes});
}

class CategoryBreakdownItem {
  final String category;
  final int colorValue;
  final double minutes;
  final int sessionCount;

  const CategoryBreakdownItem({
    required this.category,
    required this.colorValue,
    required this.minutes,
    required this.sessionCount,
  });
}

class AnalyticsSnapshot {
  final int todayMinutes;
  final int dailyGoalMinutes;
  final int currentStreakDays;
  final int totalSessionsCount;
  final double totalHoursAllTime;
  final List<ChartBucket> dayBuckets;
  final List<ChartBucket> weekBuckets;
  final List<ChartBucket> monthBuckets;
  final List<CategoryBreakdownItem> categoryBreakdown;
  final List<FocusSessionModel> recentSessions;
  final List<AlarmLogModel> alarmLogs;
  final double avgWakeAttempts;
  final String? avgWakeTimeFormatted;

  const AnalyticsSnapshot({
    required this.todayMinutes,
    required this.dailyGoalMinutes,
    required this.currentStreakDays,
    required this.totalSessionsCount,
    required this.totalHoursAllTime,
    required this.dayBuckets,
    required this.weekBuckets,
    required this.monthBuckets,
    required this.categoryBreakdown,
    required this.recentSessions,
    required this.alarmLogs,
    required this.avgWakeAttempts,
    required this.avgWakeTimeFormatted,
  });

  double get todayGoalProgress => dailyGoalMinutes <= 0
      ? 0
      : (todayMinutes / dailyGoalMinutes).clamp(0.0, 1.0);
}

final analyticsProvider = FutureProvider<AnalyticsSnapshot>((ref) async {
  final settings = await ref.watch(settingsProvider.future);
  final sessions = await DatabaseService.instance.getFocusSessions();
  final alarmLogs = await DatabaseService.instance.getAlarmLogs();

  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final todayStartMs = todayStart.millisecondsSinceEpoch;

  var todaySeconds = 0;
  var totalSeconds = 0;
  final Map<DateTime, int> secondsByDay = {};
  final Map<String, ({int color, int seconds, int count})> byCategory = {};

  for (final s in sessions) {
    totalSeconds += s.actualSeconds;
    final dt = DateTime.fromMillisecondsSinceEpoch(s.startedAtMs);
    final dayKey = DateTime(dt.year, dt.month, dt.day);
    secondsByDay[dayKey] = (secondsByDay[dayKey] ?? 0) + s.actualSeconds;
    if (s.startedAtMs >= todayStartMs) {
      todaySeconds += s.actualSeconds;
    }

    final existing = byCategory[s.category];
    byCategory[s.category] = (
      color: existing?.color ?? s.colorValue,
      seconds: (existing?.seconds ?? 0) + s.actualSeconds,
      count: (existing?.count ?? 0) + 1,
    );
  }

  // Streak: consecutive days (including today or ending yesterday) with >= 10 focus min
  var streak = 0;
  var checkDay = todayStart;
  if ((secondsByDay[checkDay] ?? 0) < 10 * 60) {
    checkDay = checkDay.subtract(const Duration(days: 1));
  }
  while ((secondsByDay[checkDay] ?? 0) >= 10 * 60) {
    streak++;
    checkDay = checkDay.subtract(const Duration(days: 1));
  }

  // Day buckets: 6 four-hour blocks today
  final dayTotals = List<int>.filled(6, 0);
  for (final s in sessions) {
    if (s.startedAtMs < todayStartMs) continue;
    final dt = DateTime.fromMillisecondsSinceEpoch(s.startedAtMs);
    final idx = (dt.hour ~/ 4).clamp(0, 5);
    dayTotals[idx] += s.actualSeconds;
  }
  const dayLabels = ['12a', '4a', '8a', '12p', '4p', '8p'];
  final dayBuckets = List.generate(
    6,
    (i) => ChartBucket(label: dayLabels[i], minutes: dayTotals[i] / 60.0),
  );

  // Week buckets: rolling last 7 days
  final weekBuckets = <ChartBucket>[];
  for (var offset = 6; offset >= 0; offset--) {
    final day = todayStart.subtract(Duration(days: offset));
    final secs = secondsByDay[day] ?? 0;
    weekBuckets.add(
      ChartBucket(
        label: DateFormat('E').format(day).substring(0, 2),
        minutes: secs / 60.0,
      ),
    );
  }

  // Month buckets: 4 weekly blocks covering last 28 days
  final monthBuckets = <ChartBucket>[];
  for (var wk = 3; wk >= 0; wk--) {
    var secs = 0;
    for (var d = 0; d < 7; d++) {
      final day = todayStart.subtract(Duration(days: wk * 7 + d));
      secs += secondsByDay[day] ?? 0;
    }
    monthBuckets.add(
      ChartBucket(
        label: wk == 0 ? 'This Wk' : '-${wk}w',
        minutes: secs / 60.0,
      ),
    );
  }

  final categoryBreakdown = byCategory.entries
      .map(
        (e) => CategoryBreakdownItem(
          category: e.key,
          colorValue: e.value.color,
          minutes: e.value.seconds / 60.0,
          sessionCount: e.value.count,
        ),
      )
      .toList()
    ..sort((a, b) => b.minutes.compareTo(a.minutes));

  // Wake-up consistency metrics
  double avgAttempts = 0;
  String? avgWakeStr;
  if (alarmLogs.isNotEmpty) {
    final totalAttempts =
        alarmLogs.fold<int>(0, (sum, l) => sum + l.attempts);
    avgAttempts = totalAttempts / alarmLogs.length;

    final avgMinutesSinceMidnight = alarmLogs.fold<int>(0, (sum, l) {
          final dt = DateTime.fromMillisecondsSinceEpoch(l.dismissedAtMs);
          return sum + dt.hour * 60 + dt.minute;
        }) ~/
        alarmLogs.length;
    final h = (avgMinutesSinceMidnight ~/ 60) % 24;
    final m = avgMinutesSinceMidnight % 60;
    final h12 = (h % 12) == 0 ? 12 : (h % 12);
    final period = h < 12 ? 'AM' : 'PM';
    avgWakeStr = '$h12:${m.toString().padLeft(2, '0')} $period';
  }

  return AnalyticsSnapshot(
    todayMinutes: todaySeconds ~/ 60,
    dailyGoalMinutes: settings.dailyGoalMinutes,
    currentStreakDays: streak,
    totalSessionsCount: sessions.length,
    totalHoursAllTime: totalSeconds / 3600.0,
    dayBuckets: dayBuckets,
    weekBuckets: weekBuckets,
    monthBuckets: monthBuckets,
    categoryBreakdown: categoryBreakdown,
    recentSessions: sessions.take(8).toList(),
    alarmLogs: alarmLogs.take(6).toList(),
    avgWakeAttempts: avgAttempts,
    avgWakeTimeFormatted: avgWakeStr,
  );
});
