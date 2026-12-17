import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/native_alarm_bridge.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/apple_widgets.dart';
import 'settings_provider.dart';

class SettingsSheet extends ConsumerStatefulWidget {
  final void Function(RingingAlarmData alarm) onTestChallenge;

  const SettingsSheet({super.key, required this.onTestChallenge});

  @override
  ConsumerState<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<SettingsSheet> {
  late TextEditingController _phraseController;
  bool _phraseInitialized = false;

  @override
  void initState() {
    super.initState();
    _phraseController = TextEditingController();
    ref.read(settingsProvider.notifier).refreshPermissions();
  }

  @override
  void dispose() {
    _phraseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);
    final settings = settingsAsync.value ?? const AppSettingsState();

    if (!_phraseInitialized && settingsAsync.hasValue) {
      _phraseController.text = settings.defaultPhrase;
      _phraseInitialized = true;
    }

    final isDark = AppColors.isDark(context);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.88,
      child: AppleFrostedSheetContainer(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                decoration: BoxDecoration(
                  color: AppColors.textSecondary(context).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: [
                    const SizedBox(width: 52),
                    const Spacer(),
                    Text(
                      'Settings',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const Spacer(),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Done',
                        style: TextStyle(
                          color: AppColors.primary(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    const AppleSectionHeader(title: 'Appearance'),
                    AppleCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: CupertinoSlidingSegmentedControl<ThemeMode>(
                              groupValue: settings.themeMode,
                              children: const {
                                ThemeMode.system: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 7),
                                  child: Text('System'),
                                ),
                                ThemeMode.light: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 7),
                                  child: Text('Light'),
                                ),
                                ThemeMode.dark: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 7),
                                  child: Text('Dark'),
                                ),
                              },
                              onValueChanged: (mode) {
                                if (mode != null) {
                                  ref
                                      .read(settingsProvider.notifier)
                                      .setThemeMode(mode);
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Glass Blur Effects',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary(context),
                                      ),
                                    ),
                                    Text(
                                      'Turn off for smoother frame rates on budget GPUs',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color:
                                            AppColors.textSecondary(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: settings.enableBlur,
                                activeTrackColor: AppColors.appleGreen,
                                onChanged: (v) {
                                  ref
                                      .read(settingsProvider.notifier)
                                      .setEnableBlur(v);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const AppleSectionHeader(title: 'Productivity & Defaults'),
                    AppleCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Daily Focus Goal',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${settings.dailyGoalMinutes} min',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary(context),
                                ),
                              ),
                            ],
                          ),
                          Material(
                            color: Colors.transparent,
                            child: Slider.adaptive(
                              value: settings.dailyGoalMinutes
                                  .toDouble()
                                  .clamp(30, 360),
                              min: 30,
                              max: 360,
                              divisions: 22,
                              activeColor: AppColors.primary(context),
                              onChanged: (v) {
                                ref
                                    .read(settingsProvider.notifier)
                                    .setDailyGoalMinutes(
                                      ((v / 15).round() * 15).toInt(),
                                    );
                              },
                            ),
                          ),
                          Divider(
                            height: 18,
                            color: AppColors.separator(context)
                                .withValues(alpha: 0.35),
                          ),
                          Text(
                            'Default Alarm Phrase (min 8 chars)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 8),
                          CupertinoTextField(
                            controller: _phraseController,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2C2C2E)
                                  : const Color(0xFFF2F2F7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            style: TextStyle(
                              color: AppColors.textPrimary(context),
                              fontSize: 15,
                            ),
                            onSubmitted: (val) {
                              if (val.trim().length >= 8) {
                                ref
                                    .read(settingsProvider.notifier)
                                    .setDefaultPhrase(val);
                                AppleToast.show(
                                  context,
                                  message: 'Default phrase saved',
                                  type: AppleToastType.success,
                                );
                              } else {
                                AppleToast.show(
                                  context,
                                  message: 'Phrase too short',
                                  subtitle: 'Use at least 8 characters',
                                  type: AppleToastType.warning,
                                );
                              }
                            },
                            onChanged: (val) {
                              if (val.trim().length >= 8) {
                                ref
                                    .read(settingsProvider.notifier)
                                    .setDefaultPhrase(val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const AppleSectionHeader(title: 'Android OS Reliability'),
                    AppleCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Column(
                        children: [
                          _PermissionRow(
                            title: 'Notifications',
                            subtitle: 'Required to wake screen over lock screen',
                            granted: settings.permissions.hasNotifications,
                            actionLabel: 'Allow',
                            onTap: () async {
                              final granted = await NativeAlarmBridge.instance
                                  .requestNotificationPermission();
                              if (!granted) {
                                await NativeAlarmBridge.instance
                                    .openNotificationSettings();
                              }
                              await ref
                                  .read(settingsProvider.notifier)
                                  .refreshPermissions();
                            },
                          ),
                          Divider(
                            height: 14,
                            color: AppColors.separator(context)
                                .withValues(alpha: 0.35),
                          ),
                          _PermissionRow(
                            title: 'Exact Alarms',
                            subtitle: 'Fires at the exact minute even in Doze',
                            granted: settings.permissions.canScheduleExactAlarms,
                            actionLabel: 'Enable',
                            onTap: () async {
                              await NativeAlarmBridge.instance
                                  .requestExactAlarmsPermission();
                              await ref
                                  .read(settingsProvider.notifier)
                                  .refreshPermissions();
                            },
                          ),
                          Divider(
                            height: 14,
                            color: AppColors.separator(context)
                                .withValues(alpha: 0.35),
                          ),
                          _PermissionRow(
                            title: 'Battery Unrestricted',
                            subtitle: 'Prevents OEM battery savers killing alarms',
                            granted: settings
                                .permissions.ignoringBatteryOptimizations,
                            actionLabel: 'Optimize',
                            onTap: () async {
                              await NativeAlarmBridge.instance
                                  .requestIgnoreBatteryOptimizations();
                              await ref
                                  .read(settingsProvider.notifier)
                                  .refreshPermissions();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppleCard(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onTestChallenge(
                          RingingAlarmData(
                            id: -999,
                            hour: TimeOfDay.now().hour,
                            minute: TimeOfDay.now().minute,
                            label: 'Challenge Preview',
                            phrase: settings.defaultPhrase,
                            toneId: 'chimes',
                            vibrate: false,
                            fadeIn: false,
                            isOneShot: true,
                            scheduledAtMs:
                                DateTime.now().millisecondsSinceEpoch,
                          ),
                        );
                      },
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      child: Center(
                        child: Text(
                          'Preview Anti-Snooze Typing Challenge',
                          style: TextStyle(
                            color: AppColors.primary(context),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            width: 32,
                            height: 32,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'My Clock v1.0.3',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        'Note: On Android, manually force-stopping an app in system settings cancels scheduled alarms until you reopen it.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool granted;
  final String actionLabel;
  final VoidCallback onTap;

  const _PermissionRow({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          granted
              ? CupertinoIcons.checkmark_circle_fill
              : CupertinoIcons.exclamationmark_circle_fill,
          color: granted ? AppColors.appleGreen : AppColors.activeOrange,
          size: 22,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(context),
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
        if (!granted)
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: AppColors.primary(context).withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(99),
            onPressed: onTap,
            child: Text(
              actionLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary(context),
              ),
            ),
          )
        else
          Text(
            'Ready',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.appleGreen,
            ),
          ),
      ],
    );
  }
}
