import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../features/alarms/alarm_model.dart';

class RingingAlarmData {
  final int id;
  final int hour;
  final int minute;
  final String label;
  final String phrase;
  final String toneId;
  final bool vibrate;
  final bool fadeIn;
  final bool isOneShot;
  final int scheduledAtMs;

  const RingingAlarmData({
    required this.id,
    required this.hour,
    required this.minute,
    required this.label,
    required this.phrase,
    required this.toneId,
    required this.vibrate,
    required this.fadeIn,
    required this.isOneShot,
    required this.scheduledAtMs,
  });

  factory RingingAlarmData.fromMap(Map<dynamic, dynamic> map) {
    final repeatDays = (map['repeatDays'] as List<dynamic>?) ?? const [];
    return RingingAlarmData(
      id: (map['id'] as num?)?.toInt() ?? 0,
      hour: (map['hour'] as num?)?.toInt() ?? 7,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
      label: map['label'] as String? ?? 'Alarm',
      phrase: map['phrase'] as String? ?? 'I am awake',
      toneId: map['toneId'] as String? ?? 'radar',
      vibrate: map['vibrate'] as bool? ?? true,
      fadeIn: map['fadeIn'] as bool? ?? true,
      isOneShot: repeatDays.isEmpty,
      scheduledAtMs:
          (map['scheduledAtMillis'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }
}

class NativePermissionStatus {
  final bool hasNotifications;
  final bool canScheduleExactAlarms;
  final bool ignoringBatteryOptimizations;

  const NativePermissionStatus({
    required this.hasNotifications,
    required this.canScheduleExactAlarms,
    required this.ignoringBatteryOptimizations,
  });

  bool get allCriticalGranted => hasNotifications && canScheduleExactAlarms;
}

class NativeAlarmBridge {
  NativeAlarmBridge._();
  static final NativeAlarmBridge instance = NativeAlarmBridge._();

  static const MethodChannel _method = MethodChannel(
    'com.aymen.myclock.app/alarm_engine',
  );
  static const EventChannel _events = EventChannel(
    'com.aymen.myclock.app/alarm_events',
  );

  bool _tzInitialized = false;

  Future<void> initTimezone() async {
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      _tzInitialized = true;
    }
    await refreshLocalTimezone();
  }

  Future<void> refreshLocalTimezone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fall back to UTC/default if device timezone identifier is unrecognized
    }
  }

  tz.TZDateTime? computeNextOccurrence(AlarmModel alarm) {
    if (!alarm.isEnabled) return null;
    final now = tz.TZDateTime.now(tz.local);
    for (var offset = 0; offset <= 7; offset++) {
      final day = now.add(Duration(days: offset));
      final candidate = tz.TZDateTime(
        tz.local,
        day.year,
        day.month,
        day.day,
        alarm.hour,
        alarm.minute,
      );
      if (!candidate.isAfter(now)) continue;
      if (alarm.repeatDays.isEmpty) return candidate;
      if (alarm.repeatDays.contains(candidate.weekday)) return candidate;
    }
    return null;
  }

  String formatTimeUntil(tz.TZDateTime target) {
    final diff = target.difference(tz.TZDateTime.now(tz.local));
    if (diff.inMinutes < 1) return 'in less than a minute';
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final mins = diff.inMinutes % 60;
    final parts = <String>[];
    if (days > 0) parts.add('${days}d');
    if (hours > 0) parts.add('${hours}h');
    if (mins > 0 && days == 0) parts.add('${mins}m');
    return 'in ${parts.join(' ')}';
  }

  Stream<Map<String, dynamic>> get eventsStream {
    return _events.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return Map<String, dynamic>.from(event);
      }
      return <String, dynamic>{};
    });
  }

  Future<void> syncAlarms(List<AlarmModel> alarms) async {
    final payload = jsonEncode(alarms.map((a) => a.toNativeJson()).toList());
    await _method.invokeMethod('syncAlarms', {'alarmsJson': payload});
  }

  Future<RingingAlarmData?> getActiveRingingAlarm() async {
    final raw = await _method.invokeMethod<dynamic>('getActiveRingingAlarm');
    if (raw is Map) {
      return RingingAlarmData.fromMap(raw);
    }
    return null;
  }

  Future<void> stopRingingAlarm(int alarmId) async {
    await _method.invokeMethod('stopRingingAlarm', {'alarmId': alarmId});
  }

  Future<void> previewTone(String toneId) async {
    await _method.invokeMethod('previewTone', {'toneId': toneId});
  }

  Future<void> stopPreviewTone() async {
    await _method.invokeMethod('stopPreviewTone');
  }

  Future<NativePermissionStatus> getPermissionStatus() async {
    final notif =
        await _method.invokeMethod<bool>('hasNotificationPermission') ?? true;
    final exact =
        await _method.invokeMethod<bool>('canScheduleExactAlarms') ?? true;
    final battery =
        await _method.invokeMethod<bool>('isIgnoringBatteryOptimizations') ??
        false;
    return NativePermissionStatus(
      hasNotifications: notif,
      canScheduleExactAlarms: exact,
      ignoringBatteryOptimizations: battery,
    );
  }

  Future<bool> requestNotificationPermission() async {
    return await _method.invokeMethod<bool>('requestNotificationPermission') ??
        false;
  }

  Future<void> openNotificationSettings() async {
    await _method.invokeMethod('openNotificationSettings');
  }

  Future<void> requestExactAlarmsPermission() async {
    await _method.invokeMethod('requestExactAlarmsPermission');
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    await _method.invokeMethod('requestIgnoreBatteryOptimizations');
  }

  Future<void> openAppSettings() async {
    await _method.invokeMethod('openAppSettings');
  }

  Future<void> startTimerNotification({
    required int timerId,
    required String label,
    required int endAtMillis,
  }) async {
    await _method.invokeMethod('startTimerNotification', {
      'timerId': timerId,
      'label': label,
      'endAtMillis': endAtMillis,
    });
  }

  Future<void> stopTimerNotification({required int timerId}) async {
    await _method.invokeMethod('stopTimerNotification', {'timerId': timerId});
  }

  Future<void> playTimerCompleteChime({required String label}) async {
    await _method.invokeMethod('playTimerCompleteChime', {'label': label});
  }
}
