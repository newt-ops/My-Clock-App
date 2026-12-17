import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/native_alarm_bridge.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/apple_widgets.dart';
import 'alarm_model.dart';

class AlarmEditorSheet extends StatefulWidget {
  final AlarmModel? existing;
  final String defaultPhrase;
  final Future<void> Function(AlarmModel alarm) onSave;
  final Future<void> Function()? onDelete;

  const AlarmEditorSheet({
    super.key,
    this.existing,
    required this.defaultPhrase,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<AlarmEditorSheet> createState() => _AlarmEditorSheetState();
}

class _AlarmEditorSheetState extends State<AlarmEditorSheet> {
  static const List<String> _phrasePresets = [
    'I am awake and ready',
    'Rise and stay focused',
    'No snooze today',
    'Time to get up now',
  ];

  late DateTime _selectedTime;
  late TextEditingController _labelController;
  late TextEditingController _phraseController;
  late Set<int> _repeatDays;
  late String _toneId;
  late bool _vibrate;
  late bool _fadeIn;
  String? _previewingToneId;
  bool _saving = false;

  bool get _phraseValid => _phraseController.text.trim().length >= 8;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final existing = widget.existing;
    _selectedTime = DateTime(
      now.year,
      now.month,
      now.day,
      existing?.hour ?? now.hour,
      existing?.minute ?? ((now.minute + 5) % 60),
    );
    _labelController = TextEditingController(text: existing?.label ?? 'Morning');
    _phraseController = TextEditingController(
      text: existing?.phrase ?? widget.defaultPhrase,
    );
    _repeatDays = {...(existing?.repeatDays ?? const <int>[])};
    _toneId = existing?.toneId ?? 'radar';
    _vibrate = existing?.vibrate ?? true;
    _fadeIn = existing?.fadeIn ?? true;
  }

  @override
  void dispose() {
    NativeAlarmBridge.instance.stopPreviewTone();
    _labelController.dispose();
    _phraseController.dispose();
    super.dispose();
  }

  Future<void> _togglePreview(String toneId) async {
    HapticFeedback.selectionClick();
    if (_previewingToneId == toneId) {
      await NativeAlarmBridge.instance.stopPreviewTone();
      if (mounted) setState(() => _previewingToneId = null);
    } else {
      await NativeAlarmBridge.instance.previewTone(toneId);
      if (mounted) setState(() => _previewingToneId = toneId);
    }
  }

  Future<void> _save() async {
    if (!_phraseValid || _saving) return;
    setState(() => _saving = true);
    await NativeAlarmBridge.instance.stopPreviewTone();

    final sortedDays = _repeatDays.toList()..sort();
    final alarm = AlarmModel(
      id: widget.existing?.id,
      hour: _selectedTime.hour,
      minute: _selectedTime.minute,
      label: _labelController.text.trim().isEmpty
          ? 'Alarm'
          : _labelController.text.trim(),
      phrase: _phraseController.text.trim(),
      isEnabled: true,
      repeatDays: sortedDays,
      toneId: _toneId,
      vibrate: _vibrate,
      fadeIn: _fadeIn,
      createdAtMs:
          widget.existing?.createdAtMs ?? DateTime.now().millisecondsSinceEpoch,
    );
    await widget.onSave(alarm);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final phraseLen = _phraseController.text.trim().length;

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.9,
      child: AppleFrostedSheetContainer(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // Drag handle
              Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                decoration: BoxDecoration(
                  color: AppColors.textSecondary(context).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              // Top bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  children: [
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: AppColors.primary(context),
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      widget.existing == null ? 'Add Alarm' : 'Edit Alarm',
                      style: TextStyle(
                        color: AppColors.textPrimary(context),
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: _phraseValid && !_saving ? _save : null,
                      child: Text(
                        _saving ? 'Saving' : 'Save',
                        style: TextStyle(
                          color: _phraseValid
                              ? AppColors.activeOrange
                              : AppColors.textSecondary(context),
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    // Time picker wheel
                    AppleCard(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: SizedBox(
                        height: 176,
                        child: CupertinoDatePicker(
                          mode: CupertinoDatePickerMode.time,
                          use24hFormat: true,
                          initialDateTime: _selectedTime,
                          onDateTimeChanged: (dt) {
                            _selectedTime = dt;
                          },
                        ),
                      ),
                    ),
                    const AppleSectionHeader(title: 'Wake-Up Phrase (Required)'),
                    AppleCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CupertinoTextField(
                            controller: _phraseController,
                            placeholder: 'e.g. I am awake and ready',
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2C2C2E)
                                  : const Color(0xFFF2F2F7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            style: TextStyle(
                              color: AppColors.textPrimary(context),
                              fontSize: 16,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _phraseValid
                                      ? 'Shown as a fading hint when ringing.'
                                      : 'Enter at least 8 characters to prevent half-asleep taps.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _phraseValid
                                        ? AppColors.textSecondary(context)
                                        : AppColors.appleRed,
                                  ),
                                ),
                              ),
                              Text(
                                '$phraseLen/8 min',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _phraseValid
                                      ? AppColors.appleGreen
                                      : AppColors.appleRed,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _phrasePresets.map((preset) {
                              final selected =
                                  _phraseController.text.trim() == preset;
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _phraseController.text = preset);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.activeOrange
                                            .withValues(alpha: 0.2)
                                        : (isDark
                                            ? const Color(0xFF2C2C2E)
                                            : const Color(0xFFF2F2F7)),
                                    borderRadius: BorderRadius.circular(99),
                                    border: selected
                                        ? Border.all(
                                            color: AppColors.activeOrange,
                                            width: 1,
                                          )
                                        : null,
                                  ),
                                  child: Text(
                                    preset,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: selected
                                          ? AppColors.activeOrange
                                          : AppColors.textSecondary(context),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const AppleSectionHeader(title: 'Repeat & Label'),
                    AppleCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Label',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: CupertinoTextField(
                                  controller: _labelController,
                                  textAlign: TextAlign.end,
                                  placeholder: 'Alarm label',
                                  decoration: const BoxDecoration(
                                    color: Colors.transparent,
                                  ),
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Divider(
                              height: 1,
                              color: AppColors.separator(context)
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(7, (idx) {
                              final day = idx + 1; // 1=Mon..7=Sun
                              const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                              final selected = _repeatDays.contains(day);
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    if (selected) {
                                      _repeatDays.remove(day);
                                    } else {
                                      _repeatDays.add(day);
                                    }
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 38,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: selected
                                        ? AppColors.activeOrange
                                        : (isDark
                                            ? const Color(0xFF2C2C2E)
                                            : const Color(0xFFE5E5EA)),
                                  ),
                                  child: Text(
                                    letters[idx],
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.black
                                          : AppColors.textSecondary(context),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _QuickRepeatChip(
                                label: 'Weekdays',
                                active: _repeatDays.length == 5 &&
                                    !_repeatDays.contains(6) &&
                                    !_repeatDays.contains(7),
                                onTap: () => setState(
                                  () => _repeatDays = {1, 2, 3, 4, 5},
                                ),
                              ),
                              const SizedBox(width: 8),
                              _QuickRepeatChip(
                                label: 'Every Day',
                                active: _repeatDays.length == 7,
                                onTap: () => setState(
                                  () => _repeatDays = {1, 2, 3, 4, 5, 6, 7},
                                ),
                              ),
                              const SizedBox(width: 8),
                              _QuickRepeatChip(
                                label: 'Once',
                                active: _repeatDays.isEmpty,
                                onTap: () => setState(() => _repeatDays.clear()),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const AppleSectionHeader(title: 'Sound & Behavior'),
                    AppleCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          ...AlarmToneOption.all.map((tone) {
                            final selected = _toneId == tone.id;
                            final previewing = _previewingToneId == tone.id;
                            return Column(
                              children: [
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _toneId = tone.id);
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          selected
                                              ? CupertinoIcons
                                                  .checkmark_circle_fill
                                              : CupertinoIcons.circle,
                                          size: 20,
                                          color: selected
                                              ? AppColors.activeOrange
                                              : AppColors.textSecondary(context),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                tone.label,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textPrimary(
                                                    context,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                tone.subtitle,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      AppColors.textSecondary(
                                                    context,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        CupertinoButton(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(34, 34),
                                          onPressed: () =>
                                              _togglePreview(tone.id),
                                          child: Icon(
                                            previewing
                                                ? CupertinoIcons.stop_circle_fill
                                                : CupertinoIcons
                                                    .play_circle_fill,
                                            size: 26,
                                            color: previewing
                                                ? AppColors.appleRed
                                                : AppColors.primary(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Divider(
                                  height: 1,
                                  color: AppColors.separator(context)
                                      .withValues(alpha: 0.35),
                                ),
                              ],
                            );
                          }),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Gradual Fade-In',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textPrimary(context),
                                        ),
                                      ),
                                      Text(
                                        'Slowly ramps volume over 25 seconds',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color:
                                              AppColors.textSecondary(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                CupertinoSwitch(
                                  value: _fadeIn,
                                  activeTrackColor: AppColors.appleGreen,
                                  onChanged: (v) => setState(() => _fadeIn = v),
                                ),
                              ],
                            ),
                          ),
                          Divider(
                            height: 1,
                            color: AppColors.separator(context)
                                .withValues(alpha: 0.35),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Text(
                                  'Vibrate',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                                const Spacer(),
                                CupertinoSwitch(
                                  value: _vibrate,
                                  activeTrackColor: AppColors.appleGreen,
                                  onChanged: (v) =>
                                      setState(() => _vibrate = v),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.onDelete != null) ...[
                      const SizedBox(height: 18),
                      AppleCard(
                        padding: EdgeInsets.zero,
                        onTap: () async {
                          final confirmed = await AppleDialog.confirmDelete(
                            context,
                            title: 'Delete Alarm?',
                            message:
                                'This alarm and its wake-up phrase will be removed.',
                          );
                          if (!confirmed) return;
                          await widget.onDelete!();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 15),
                          child: Center(
                            child: Text(
                              'Delete Alarm',
                              style: TextStyle(
                                color: AppColors.appleRed,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _QuickRepeatChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _QuickRepeatChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppColors.activeOrange.withValues(alpha: 0.2)
              : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7)),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active
                ? AppColors.activeOrange
                : AppColors.textSecondary(context),
          ),
        ),
      ),
    );
  }
}
