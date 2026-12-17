import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/database_service.dart';
import '../../core/services/native_alarm_bridge.dart';
import '../analytics/alarm_log_model.dart';
import 'alarm_model.dart';

class AlarmsNotifier extends AsyncNotifier<List<AlarmModel>> {
  @override
  Future<List<AlarmModel>> build() async {
    final alarms = await DatabaseService.instance.getAlarms();
    await NativeAlarmBridge.instance.syncAlarms(alarms);
    return alarms;
  }

  Future<void> _saveAndSync(List<AlarmModel> alarms) async {
    alarms.sort((a, b) {
      final h = a.hour.compareTo(b.hour);
      if (h != 0) return h;
      return a.minute.compareTo(b.minute);
    });
    state = AsyncData(alarms);
    await NativeAlarmBridge.instance.syncAlarms(alarms);
  }

  Future<void> addAlarm(AlarmModel alarm) async {
    final inserted = await DatabaseService.instance.insertAlarm(alarm);
    final current = [...(state.value ?? <AlarmModel>[]), inserted];
    await _saveAndSync(current);
  }

  Future<void> updateAlarm(AlarmModel alarm) async {
    await DatabaseService.instance.updateAlarm(alarm);
    final current = (state.value ?? <AlarmModel>[])
        .map((a) => a.id == alarm.id ? alarm : a)
        .toList();
    await _saveAndSync(current);
  }

  Future<void> toggleAlarm(int id, bool enabled) async {
    final current = state.value ?? <AlarmModel>[];
    final target = current.firstWhere((a) => a.id == id);
    await updateAlarm(target.copyWith(isEnabled: enabled));
  }

  Future<void> deleteAlarm(int id) async {
    await DatabaseService.instance.deleteAlarm(id);
    final current =
        (state.value ?? <AlarmModel>[]).where((a) => a.id != id).toList();
    await _saveAndSync(current);
  }

  Future<void> handleAlarmDismissed({
    required RingingAlarmData ringing,
    required int attempts,
  }) async {
    if (ringing.id < 0) return;

    await DatabaseService.instance.insertAlarmLog(
      AlarmLogModel(
        alarmId: ringing.id,
        label: ringing.label,
        scheduledAtMs: ringing.scheduledAtMs,
        dismissedAtMs: DateTime.now().millisecondsSinceEpoch,
        attempts: attempts,
        phraseLength: ringing.phrase.trim().length,
      ),
    );

    if (ringing.isOneShot) {
      final current = state.value ?? await DatabaseService.instance.getAlarms();
      final idx = current.indexWhere((a) => a.id == ringing.id);
      if (idx != -1 && current[idx].isEnabled) {
        final disabled = current[idx].copyWith(isEnabled: false);
        await DatabaseService.instance.updateAlarm(disabled);
        final updated = [...current]..[idx] = disabled;
        await _saveAndSync(updated);
      }
    }

    await NativeAlarmBridge.instance.stopRingingAlarm(ringing.id);
  }

  Future<void> resyncAll() async {
    final alarms = await DatabaseService.instance.getAlarms();
    await _saveAndSync(alarms);
  }
}

final alarmsProvider =
    AsyncNotifierProvider<AlarmsNotifier, List<AlarmModel>>(
  AlarmsNotifier.new,
);
