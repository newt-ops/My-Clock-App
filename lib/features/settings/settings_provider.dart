import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/database_service.dart';
import '../../core/services/native_alarm_bridge.dart';

class AppSettingsState {
  final ThemeMode themeMode;
  final int dailyGoalMinutes;
  final String defaultPhrase;
  final bool enableBlur;
  final NativePermissionStatus permissions;

  const AppSettingsState({
    this.themeMode = ThemeMode.system,
    this.dailyGoalMinutes = 120,
    this.defaultPhrase = 'I am awake and ready',
    this.enableBlur = true,
    this.permissions = const NativePermissionStatus(
      hasNotifications: true,
      canScheduleExactAlarms: true,
      canDrawOverlays: true,
      canUseFullScreenIntent: true,
      ignoringBatteryOptimizations: false,
    ),
  });

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    int? dailyGoalMinutes,
    String? defaultPhrase,
    bool? enableBlur,
    NativePermissionStatus? permissions,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      defaultPhrase: defaultPhrase ?? this.defaultPhrase,
      enableBlur: enableBlur ?? this.enableBlur,
      permissions: permissions ?? this.permissions,
    );
  }
}

class SettingsNotifier extends AsyncNotifier<AppSettingsState> {
  @override
  Future<AppSettingsState> build() async {
    final raw = await DatabaseService.instance.getAllSettings();
    final perms = await NativeAlarmBridge.instance.getPermissionStatus();
    return AppSettingsState(
      themeMode: _parseThemeMode(raw['theme_mode']),
      dailyGoalMinutes: int.tryParse(raw['daily_goal_minutes'] ?? '') ?? 120,
      defaultPhrase: raw['default_phrase'] ?? 'I am awake and ready',
      enableBlur: (raw['enable_blur'] ?? 'true') != 'false',
      permissions: perms,
    );
  }

  ThemeMode _parseThemeMode(String? val) {
    switch (val) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final current = state.value ?? const AppSettingsState();
    state = AsyncData(current.copyWith(themeMode: mode));
    final serialized = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await DatabaseService.instance.setSetting('theme_mode', serialized);
  }

  Future<void> setDailyGoalMinutes(int minutes) async {
    final current = state.value ?? const AppSettingsState();
    state = AsyncData(current.copyWith(dailyGoalMinutes: minutes));
    await DatabaseService.instance
        .setSetting('daily_goal_minutes', minutes.toString());
  }

  Future<void> setDefaultPhrase(String phrase) async {
    final trimmed = phrase.trim();
    if (trimmed.length < 8) return;
    final current = state.value ?? const AppSettingsState();
    state = AsyncData(current.copyWith(defaultPhrase: trimmed));
    await DatabaseService.instance.setSetting('default_phrase', trimmed);
  }

  Future<void> setEnableBlur(bool enabled) async {
    final current = state.value ?? const AppSettingsState();
    state = AsyncData(current.copyWith(enableBlur: enabled));
    await DatabaseService.instance
        .setSetting('enable_blur', enabled.toString());
  }

  Future<void> refreshPermissions() async {
    final current = state.value ?? const AppSettingsState();
    final perms = await NativeAlarmBridge.instance.getPermissionStatus();
    state = AsyncData(current.copyWith(permissions: perms));
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettingsState>(
  SettingsNotifier.new,
);
