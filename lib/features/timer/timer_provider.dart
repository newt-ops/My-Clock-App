import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/database_service.dart';
import '../../core/services/native_alarm_bridge.dart';
import '../analytics/analytics_provider.dart';
import 'focus_session_model.dart';
import 'timer_preset_model.dart';

class TimerPresetsNotifier extends AsyncNotifier<List<TimerPresetModel>> {
  @override
  Future<List<TimerPresetModel>> build() async {
    return DatabaseService.instance.getTimerPresets();
  }

  Future<void> addPreset(TimerPresetModel preset) async {
    final current = state.value ?? <TimerPresetModel>[];
    final ordered = preset.copyWith(sortOrder: current.length);
    final inserted = await DatabaseService.instance.insertTimerPreset(ordered);
    state = AsyncData([...current, inserted]);
  }

  Future<void> updatePreset(TimerPresetModel preset) async {
    await DatabaseService.instance.updateTimerPreset(preset);
    final current = state.value ?? <TimerPresetModel>[];
    state = AsyncData(
      current.map((p) => p.id == preset.id ? preset : p).toList(),
    );
  }

  Future<void> deletePreset(int id) async {
    await DatabaseService.instance.deleteTimerPreset(id);
    final current = (state.value ?? <TimerPresetModel>[])
        .where((p) => p.id != id)
        .toList();
    state = AsyncData(current);
    await DatabaseService.instance.updatePresetOrders(current);
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    final current = [...(state.value ?? <TimerPresetModel>[])];
    if (oldIndex < newIndex) newIndex -= 1;
    final item = current.removeAt(oldIndex);
    current.insert(newIndex, item);
    final reindexed = [
      for (var i = 0; i < current.length; i++) current[i].copyWith(sortOrder: i),
    ];
    state = AsyncData(reindexed);
    await DatabaseService.instance.updatePresetOrders(reindexed);
  }
}

final timerPresetsProvider =
    AsyncNotifierProvider<TimerPresetsNotifier, List<TimerPresetModel>>(
  TimerPresetsNotifier.new,
);

enum TimerStatus { running, paused, completed }

class ActiveTimerState {
  final int? presetId;
  final String label;
  final String category;
  final int colorValue;
  final int totalSeconds;
  final int sessionStartedAtMs;
  final int endAtMs;
  final int pausedRemainingMs;
  final TimerStatus status;

  const ActiveTimerState({
    required this.presetId,
    required this.label,
    required this.category,
    required this.colorValue,
    required this.totalSeconds,
    required this.sessionStartedAtMs,
    required this.endAtMs,
    required this.pausedRemainingMs,
    required this.status,
  });

  int get remainingMs {
    if (status == TimerStatus.completed) return 0;
    if (status == TimerStatus.paused) return pausedRemainingMs.clamp(0, totalSeconds * 1000);
    final diff = endAtMs - DateTime.now().millisecondsSinceEpoch;
    return diff.clamp(0, totalSeconds * 1000);
  }

  int get remainingSeconds => (remainingMs / 1000).ceil();

  double get progress {
    if (totalSeconds <= 0) return 0;
    return (remainingMs / (totalSeconds * 1000)).clamp(0.0, 1.0);
  }

  ActiveTimerState copyWith({
    int? endAtMs,
    int? pausedRemainingMs,
    TimerStatus? status,
  }) {
    return ActiveTimerState(
      presetId: presetId,
      label: label,
      category: category,
      colorValue: colorValue,
      totalSeconds: totalSeconds,
      sessionStartedAtMs: sessionStartedAtMs,
      endAtMs: endAtMs ?? this.endAtMs,
      pausedRemainingMs: pausedRemainingMs ?? this.pausedRemainingMs,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'presetId': presetId,
        'label': label,
        'category': category,
        'colorValue': colorValue,
        'totalSeconds': totalSeconds,
        'sessionStartedAtMs': sessionStartedAtMs,
        'endAtMs': endAtMs,
        'pausedRemainingMs': pausedRemainingMs,
        'status': status.name,
      };

  factory ActiveTimerState.fromJson(Map<String, dynamic> json) {
    return ActiveTimerState(
      presetId: (json['presetId'] as num?)?.toInt(),
      label: json['label'] as String? ?? 'Focus',
      category: json['category'] as String? ?? 'Focus',
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF007AFF,
      totalSeconds: (json['totalSeconds'] as num).toInt(),
      sessionStartedAtMs: (json['sessionStartedAtMs'] as num).toInt(),
      endAtMs: (json['endAtMs'] as num).toInt(),
      pausedRemainingMs: (json['pausedRemainingMs'] as num?)?.toInt() ?? 0,
      status: TimerStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => TimerStatus.running,
      ),
    );
  }
}

class ActiveTimerNotifier extends Notifier<ActiveTimerState?> {
  static const String _settingsKey = 'active_timer_json';
  Timer? _ticker;
  bool _finishing = false;

  @override
  ActiveTimerState? build() {
    ref.onDispose(() => _ticker?.cancel());
    _restorePersistedTimer();
    return null;
  }

  Future<void> _restorePersistedTimer() async {
    final settings = await DatabaseService.instance.getAllSettings();
    final raw = settings[_settingsKey];
    if (raw == null || raw.isEmpty) return;
    try {
      final restored =
          ActiveTimerState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (restored.status == TimerStatus.running && restored.remainingMs <= 0) {
        await _completeSession(restored, playChime: false);
      } else {
        state = restored;
        if (restored.status == TimerStatus.running) {
          _startTicker();
        }
      }
    } catch (_) {
      await DatabaseService.instance.setSetting(_settingsKey, '');
    }
  }

  Future<void> _persist(ActiveTimerState? timer) async {
    await DatabaseService.instance.setSetting(
      _settingsKey,
      timer == null ? '' : jsonEncode(timer.toJson()),
    );
  }

  Future<void> startTimer({
    int? presetId,
    required String label,
    required String category,
    required int colorValue,
    required int durationSeconds,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final endAtMs = nowMs + durationSeconds * 1000;
    final next = ActiveTimerState(
      presetId: presetId,
      label: label,
      category: category,
      colorValue: colorValue,
      totalSeconds: durationSeconds,
      sessionStartedAtMs: nowMs,
      endAtMs: endAtMs,
      pausedRemainingMs: durationSeconds * 1000,
      status: TimerStatus.running,
    );
    state = next;
    await _persist(next);
    _startTicker();
    await NativeAlarmBridge.instance.startTimerNotification(
      timerId: presetId ?? 1,
      label: label,
      endAtMillis: endAtMs,
    );
  }

  Future<void> pause() async {
    final current = state;
    if (current == null || current.status != TimerStatus.running) return;
    _ticker?.cancel();
    final rem = current.remainingMs;
    final updated = current.copyWith(
      pausedRemainingMs: rem,
      status: TimerStatus.paused,
    );
    state = updated;
    await _persist(updated);
    await NativeAlarmBridge.instance.stopTimerNotification(
      timerId: current.presetId ?? 1,
    );
  }

  Future<void> resume() async {
    final current = state;
    if (current == null || current.status != TimerStatus.paused) return;
    final endAtMs =
        DateTime.now().millisecondsSinceEpoch + current.pausedRemainingMs;
    final updated = current.copyWith(
      endAtMs: endAtMs,
      status: TimerStatus.running,
    );
    state = updated;
    await _persist(updated);
    _startTicker();
    await NativeAlarmBridge.instance.startTimerNotification(
      timerId: current.presetId ?? 1,
      label: current.label,
      endAtMillis: endAtMs,
    );
  }

  Future<void> endEarly() async {
    final current = state;
    if (current == null) return;
    _ticker?.cancel();
    await NativeAlarmBridge.instance.stopTimerNotification(
      timerId: current.presetId ?? 1,
    );

    if (current.status != TimerStatus.completed) {
      final elapsedSeconds =
          current.totalSeconds - (current.remainingMs ~/ 1000);
      if (elapsedSeconds >= 60) {
        await DatabaseService.instance.insertFocusSession(
          FocusSessionModel(
            presetId: current.presetId,
            label: current.label,
            category: current.category,
            colorValue: current.colorValue,
            startedAtMs: current.sessionStartedAtMs,
            endedAtMs: DateTime.now().millisecondsSinceEpoch,
            plannedSeconds: current.totalSeconds,
            actualSeconds: elapsedSeconds,
            completed: false,
          ),
        );
        ref.invalidate(analyticsProvider);
      }
    }

    state = null;
    await _persist(null);
  }

  Future<void> dismissCompleted() async {
    state = null;
    await _persist(null);
  }

  Future<void> reconcileOnResume() async {
    final current = state;
    if (current == null || current.status != TimerStatus.running) return;
    if (current.remainingMs <= 0) {
      await _completeSession(current, playChime: false);
    } else {
      state = current.copyWith();
    }
  }

  Future<void> handleNativeTimerFinished() async {
    final current = state;
    if (current == null || current.status == TimerStatus.completed) return;
    await _completeSession(current, playChime: false);
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 80), (_) {
      final current = state;
      if (current == null || current.status != TimerStatus.running) {
        _ticker?.cancel();
        return;
      }
      if (current.remainingMs <= 0) {
        _ticker?.cancel();
        _completeSession(current, playChime: true);
      } else {
        // Emit refreshed snapshot for smooth 60fps ring/countdown updates
        state = current.copyWith();
      }
    });
  }

  Future<void> _completeSession(
    ActiveTimerState current, {
    required bool playChime,
  }) async {
    if (_finishing) return;
    _finishing = true;
    try {
      _ticker?.cancel();
      await NativeAlarmBridge.instance.stopTimerNotification(
        timerId: current.presetId ?? 1,
      );
      if (playChime) {
        await NativeAlarmBridge.instance.playTimerCompleteChime(
          label: current.label,
        );
      }
      await DatabaseService.instance.insertFocusSession(
        FocusSessionModel(
          presetId: current.presetId,
          label: current.label,
          category: current.category,
          colorValue: current.colorValue,
          startedAtMs: current.sessionStartedAtMs,
          endedAtMs: current.endAtMs,
          plannedSeconds: current.totalSeconds,
          actualSeconds: current.totalSeconds,
          completed: true,
        ),
      );
      ref.invalidate(analyticsProvider);
      final done = current.copyWith(
        pausedRemainingMs: 0,
        status: TimerStatus.completed,
      );
      state = done;
      await _persist(done);
    } finally {
      _finishing = false;
    }
  }
}

final activeTimerProvider =
    NotifierProvider<ActiveTimerNotifier, ActiveTimerState?>(
  ActiveTimerNotifier.new,
);
