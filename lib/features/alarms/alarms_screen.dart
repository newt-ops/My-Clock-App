import 'dart:async';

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
  final void Function(RingingAlarmData alarm) onTestChallenge;

  const AlarmsScreen({
    super.key,
    required this.onOpenSettings,
    required this.onTestChallenge,
  });

  @override
  ConsumerState<AlarmsScreen> createState() => _AlarmsScreenState();
}

class _AlarmsScreenState extends ConsumerState<AlarmsScreen> {
  Timer? _countdownTicker;

  @override
  void initState() {
    super.initState();
    _countdownTicker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTicker?.cancel();
    super.dispose();
  }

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
              message: existing == null
                  ? 'Alarm set for ${alarm.formattedTime}'
                  : 'Alarm updated (${alarm.formattedTime})',
              subtitle: alarm.repeatSummary,
              type: AppleToastType.success,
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

  (AlarmModel, String)? _findNextAlarm(List<AlarmModel> alarms) {
    final bridge = NativeAlarmBridge.instance;
    AlarmModel? bestAlarm;
    DateTime? bestTime;
    String bestText = '';

    for (final alarm in alarms) {
      if (!alarm.isEnabled) continue;
      final next = bridge.computeNextOccurrence(alarm);
      if (next == null) continue;
      if (bestTime == null || next.isBefore(bestTime)) {
        bestTime = next;
        bestAlarm = alarm;
        bestText = bridge.formatTimeUntil(next);
      }
    }
    if (bestAlarm == null) return null;
    return (bestAlarm, bestText);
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
            subtitle: 'Anti-snooze wake-up alarms',
            leading: GlassPillButton(
              onTap: widget.onOpenSettings,
              padding: const EdgeInsets.all(10),
              child: Icon(
                CupertinoIcons.gear_alt,
                color: AppColors.primary(context),
                size: 20,
              ),
            ),
            trailing: GlassPillButton(
              onTap: () => _openEditor(),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              tintColor: isDark
                  ? AppColors.activeOrange.withValues(alpha: 0.22)
                  : AppColors.lightAmberSurface,
              borderColor: isDark
                  ? AppColors.activeOrange.withValues(alpha: 0.36)
                  : AppColors.activeOrange.withValues(alpha: 0.32),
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
                final nextInfo = _findNextAlarm(alarms);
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
                            } else {
                              await NativeAlarmBridge.instance
                                  .requestExactAlarmsPermission();
                            }
                            await ref
                                .read(settingsProvider.notifier)
                                .refreshPermissions();
                          },
                          onOpenSettings: widget.onOpenSettings,
                        ),
                      ),
                    if (nextInfo != null) ...[
                      StaggeredEntrance(
                        index: 1,
                        child: GlassCard(
                          enableBlur: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          margin: const EdgeInsets.only(bottom: 14),
                          tintColor: isDark
                              ? AppColors.activeOrange.withValues(alpha: 0.16)
                              : AppColors.lightAmberSurface,
                          borderColor: isDark
                              ? AppColors.activeOrange.withValues(alpha: 0.40)
                              : AppColors.activeOrange.withValues(alpha: 0.35),
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.bell_fill,
                                color: newBtnAccent,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Next alarm ${nextInfo.$2}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary(context),
                                      ),
                                    ),
                                    Text(
                                      '${nextInfo.$1.formattedTime} • ${nextInfo.$1.label}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (alarms.isEmpty)
                      StaggeredEntrance(
                        index: 1,
                        child: _EmptyAlarmsView(
                          onAdd: () => _openEditor(),
                          onTestChallenge: () {
                            widget.onTestChallenge(
                              RingingAlarmData(
                                id: -999,
                                hour: TimeOfDay.now().hour,
                                minute: TimeOfDay.now().minute,
                                label: 'Challenge Preview',
                                phrase: settingsAsync.value?.defaultPhrase ??
                                    'I am awake and ready',
                                toneId: 'chimes',
                                vibrate: false,
                                fadeIn: false,
                                isOneShot: true,
                                scheduledAtMs:
                                    DateTime.now().millisecondsSinceEpoch,
                              ),
                            );
                          },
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
                                    'Remove the ${alarm.formattedTime} (${alarm.label}) alarm?',
                              ),
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 22),
                                decoration: BoxDecoration(
                                  color: AppColors.appleRed,
                                  borderRadius: BorderRadius.circular(22),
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
                                onToggle: (val) {
                                  HapticFeedback.lightImpact();
                                  if (alarm.id != null) {
                                    ref
                                        .read(alarmsProvider.notifier)
                                        .toggleAlarm(alarm.id!, val);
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
    final textPrimary = AppColors.textPrimary(context);
    final textSecondary = AppColors.textSecondary(context);

    return GlassCard(
      enableBlur: false,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alarm.formattedTime,
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -1.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: active ? textPrimary : textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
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
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary(context).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.keyboard,
                        size: 12,
                        color: AppColors.primary(context),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '"${alarm.phrase}"',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          CupertinoSwitch(
            value: active,
            activeTrackColor: AppColors.appleGreen,
            onChanged: onToggle,
          ),
        ],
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
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alarm Permissions Needed',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  !perms.hasNotifications
                      ? 'Allow notifications so alarms can ring over your lock screen.'
                      : 'Allow exact alarms in Android Settings for on-time wake-ups.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GlassPillButton(
            onTap: onGrantTap,
            tintColor: AppColors.appleRed.withValues(alpha: 0.25),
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
  final VoidCallback onTestChallenge;

  const _EmptyAlarmsView({
    required this.onAdd,
    required this.onTestChallenge,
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
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.activeOrange.withValues(alpha: 0.18)
                    : AppColors.lightAmberSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.alarm,
                color: isDark ? AppColors.activeOrange : AppColors.lightAmberIcon,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Wake Up Without Snooze',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Set an alarm with a custom wake-up phrase. When it rings, you must type the fading phrase to stop it.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.42,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                color: AppColors.activeOrange,
                borderRadius: BorderRadius.circular(16),
                padding: const EdgeInsets.symmetric(vertical: 15),
                onPressed: onAdd,
                child: const Text(
                  'Create First Alarm',
                  style: TextStyle(
                    color: Color(0xFF111113),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            CupertinoButton(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              onPressed: onTestChallenge,
              child: Text(
                'Preview Typing Challenge',
                style: TextStyle(
                  color: AppColors.primary(context),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
