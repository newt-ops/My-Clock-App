import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/native_alarm_bridge.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/apple_ui.dart';
import '../settings/settings_provider.dart';
import 'alarm_editor_sheet.dart';
import 'alarm_model.dart';
import 'alarm_provider.dart';

class AlarmsScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenSettings;

  const AlarmsScreen({
    super.key,
    required this.onOpenSettings,
  });

  @override
  ConsumerState<AlarmsScreen> createState() => _AlarmsScreenState();
}

class _AlarmsScreenState extends ConsumerState<AlarmsScreen> {
  Future<void> _openEditor([AlarmModel? existing]) async {
    final defaultPhrase = ref.read(settingsProvider).value?.defaultPhrase ??
        'I am awake and ready';

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => AlarmEditorSheet(
        existing: existing,
        defaultPhrase: defaultPhrase,
        onSave: (alarm) async {
          final notifier = ref.read(alarmsProvider.notifier);
          if (existing == null) {
            await notifier.addAlarm(alarm);
          } else {
            await notifier.updateAlarm(alarm);
          }
          if (mounted) {
            AppleToast.show(
              context,
              message: NativeAlarmBridge.instance.formatAlarmCountdown(alarm),
              type: AppleToastType.success,
              position: AppleToastPosition.bottom,
            );
          }
        },
        onDelete: existing?.id != null
            ? () async {
                await ref
                    .read(alarmsProvider.notifier)
                    .deleteAlarm(existing!.id!);
                if (mounted) {
                  AppleToast.show(
                    context,
                    message: 'Alarm deleted',
                    type: AppleToastType.info,
                  );
                }
              }
            : null,
      ),
    );
  }

  Future<void> _toggleThemeQuick(bool isCurrentlyDark) async {
    final nextMode = isCurrentlyDark ? ThemeMode.light : ThemeMode.dark;
    await ref.read(settingsProvider.notifier).setThemeMode(nextMode);
  }

  @override
  Widget build(BuildContext context) {
    final alarmsAsync = ref.watch(alarmsProvider);
    final settingsAsync = ref.watch(settingsProvider);
    final perms = settingsAsync.value?.permissions;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPad = MediaQuery.paddingOf(context).bottom + 104;
    final newBtnAccent =
        isDark ? AppColors.activeOrange : AppColors.lightAmberIcon;

    return AppleAmbientBackground(
      accent: AppColors.activeOrange,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          AppleGlassHeader(
            title: 'Alarms',
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  label: 'Settings',
                  button: true,
                  child: GlassPillButton(
                    onTap: widget.onOpenSettings,
                    padding: const EdgeInsets.all(10),
                    child: Icon(
                      CupertinoIcons.gear_alt,
                      color: AppColors.primary(context),
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  label: isDark ? 'Switch to light mode' : 'Switch to dark mode',
                  button: true,
                  child: GlassPillButton(
                    onTap: () => _toggleThemeQuick(isDark),
                    padding: const EdgeInsets.all(10),
                    child: Icon(
                      isDark
                          ? CupertinoIcons.moon_fill
                          : CupertinoIcons.sun_max_fill,
                      color: newBtnAccent,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            trailing: GlassPillButton(
              onTap: () => _openEditor(),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              tintColor: isDark
                  ? AppColors.activeOrange.withValues(alpha: 0.14)
                  : AppColors.lightAmberSurface,
              borderColor: AppColors.activeOrange.withValues(alpha: 0.35),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.add,
                    color: newBtnAccent,
                    size: 17,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'New',
                    style: TextStyle(
                      color: newBtnAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad),
            sliver: alarmsAsync.when(
              loading: () => const SliverToBoxAdapter(
                child: AlarmListSkeleton(),
              ),
              error: (err, _) => SliverFillRemaining(
                child: Center(
                  child: Text(
                    'Failed to load alarms: $err',
                    style: TextStyle(color: AppColors.textSecondary(context)),
                  ),
                ),
              ),
              data: (alarms) {
                return SliverList(
                  delegate: SliverChildListDelegate([
                    if (perms != null && !perms.allCriticalGranted)
                      StaggeredEntrance(
                        index: 0,
                        child: _PermissionAlertCard(
                          perms: perms,
                          onGrantTap: () async {
                            if (!perms.hasNotifications) {
                              final granted = await NativeAlarmBridge.instance
                                  .requestNotificationPermission();
                              if (!granted) {
                                await NativeAlarmBridge.instance
                                    .openNotificationSettings();
                              }
                            } else if (!perms.canScheduleExactAlarms) {
                              await NativeAlarmBridge.instance
                                  .requestExactAlarmsPermission();
                            } else if (!perms.canDrawOverlays) {
                              await NativeAlarmBridge.instance
                                  .requestDrawOverlaysPermission();
                            } else {
                              await NativeAlarmBridge.instance
                                  .requestFullScreenIntentPermission();
                            }
                            await ref
                                .read(settingsProvider.notifier)
                                .refreshPermissions();
                          },
                          onOpenSettings: widget.onOpenSettings,
                        ),
                      ),
                    if (alarms.isEmpty)
                      StaggeredEntrance(
                        index: 1,
                        child: _EmptyAlarmsView(
                          onAdd: () => _openEditor(),
                        ),
                      )
                    else
                      ...List.generate(alarms.length, (i) {
                        final alarm = alarms[i];
                        return StaggeredEntrance(
                          index: i + 1,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Dismissible(
                              key: ValueKey('alarm_${alarm.id}'),
                              direction: DismissDirection.endToStart,
                              confirmDismiss: (_) => AppleDialog.confirmDelete(
                                context,
                                title: 'Delete Alarm?',
                                message:
                                    'Remove ${alarm.formattedTimeWithPeriod} (${alarm.label})?',
                              ),
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 22),
                                decoration: BoxDecoration(
                                  color: AppColors.appleRed,
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                child: const Icon(
                                  CupertinoIcons.delete_solid,
                                  color: Colors.white,
                                ),
                              ),
                              onDismissed: (_) {
                                if (alarm.id != null) {
                                  ref
                                      .read(alarmsProvider.notifier)
                                      .deleteAlarm(alarm.id!);
                                  AppleToast.show(
                                    context,
                                    message: 'Alarm deleted',
                                    type: AppleToastType.info,
                                  );
                                }
                              },
                              child: _AlarmRowCard(
                                alarm: alarm,
                                onTap: () => _openEditor(alarm),
                                onToggle: (val) async {
                                  HapticFeedback.lightImpact();
                                  if (alarm.id != null) {
                                    await ref
                                        .read(alarmsProvider.notifier)
                                        .toggleAlarm(alarm.id!, val);
                                    if (val && context.mounted) {
                                      AppleToast.show(
                                        context,
                                        message: NativeAlarmBridge.instance
                                            .formatAlarmCountdown(alarm),
                                        type: AppleToastType.success,
                                        position: AppleToastPosition.bottom,
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                          ),
                        );
                      }),
                  ]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AlarmRowCard extends StatelessWidget {
  final AlarmModel alarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  const _AlarmRowCard({
    required this.alarm,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final active = alarm.isEnabled;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = AppColors.textPrimary(context);
    final textSecondary = AppColors.textSecondary(context);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: active ? 1.0 : 0.65,
      child: GlassCard(
        enableBlur: false,
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        borderColor: active
            ? AppColors.activeOrange.withValues(alpha: 0.36)
            : (isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.06)),
        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        alarm.formattedTime,
                        style: TextStyle(
                          fontSize: 44,
                          height: 1.0,
                          fontWeight: FontWeight.w300,
                          letterSpacing: -1.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: active ? textPrimary : textSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        alarm.period,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: active
                              ? textPrimary.withValues(alpha: 0.78)
                              : textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${alarm.label} • ${alarm.repeatSummary}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: active
                          ? textPrimary.withValues(alpha: 0.85)
                          : textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            CupertinoSwitch(
              value: active,
              activeTrackColor: AppColors.activeOrange,
              onChanged: onToggle,
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionAlertCard extends StatelessWidget {
  final NativePermissionStatus perms;
  final VoidCallback onGrantTap;
  final VoidCallback onOpenSettings;

  const _PermissionAlertCard({
    required this.perms,
    required this.onGrantTap,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      enableBlur: false,
      onTap: onOpenSettings,
      margin: const EdgeInsets.only(bottom: 14),
      tintColor: isDark
          ? AppColors.appleRed.withValues(alpha: 0.18)
          : const Color(0xFFFFECEB),
      borderColor: AppColors.appleRed.withValues(alpha: isDark ? 0.42 : 0.30),
      child: Row(
        children: [
          const Icon(
            CupertinoIcons.exclamationmark_triangle_fill,
            color: AppColors.appleRed,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              !perms.hasNotifications
                  ? 'Notifications required'
                  : (!perms.canScheduleExactAlarms
                      ? 'Exact alarms required'
                      : (!perms.canDrawOverlays
                          ? 'Display over apps required'
                          : 'Full-screen alerts required')),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GlassPillButton(
            onTap: onGrantTap,
            tintColor: AppColors.appleRed.withValues(alpha: 0.22),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: const Text(
              'Allow',
              style: TextStyle(
                color: AppColors.appleRed,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAlarmsView extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyAlarmsView({
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GlassCard(
        enableBlur: false,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.activeOrange.withValues(alpha: 0.16)
                    : AppColors.lightAmberSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.alarm,
                color: isDark ? AppColors.activeOrange : AppColors.lightAmberIcon,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'No Alarms',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                color: AppColors.activeOrange,
                borderRadius: BorderRadius.circular(16),
                padding: const EdgeInsets.symmetric(vertical: 14),
                onPressed: onAdd,
                child: const Text(
                  'Add Alarm',
                  style: TextStyle(
                    color: Color(0xFF111113),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
