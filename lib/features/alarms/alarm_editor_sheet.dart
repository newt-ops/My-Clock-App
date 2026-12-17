import 'dart:async';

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
  static const List<String> _samplePhrases = [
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
  int _sampleIdx = 0;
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
    _labelController = TextEditingController(text: existing?.label ?? '');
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

  void _cycleSamplePhrase() {
    HapticFeedback.selectionClick();
    _sampleIdx = (_sampleIdx + 1) % _samplePhrases.length;
    setState(() {
      _phraseController.text = _samplePhrases[_sampleIdx];
    });
  }

  Future<void> _openTonePicker() async {
    HapticFeedback.selectionClick();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => _TonePickerSheet(
        selectedToneId: _toneId,
        onSelected: (id) => setState(() => _toneId = id),
      ),
    );
    await NativeAlarmBridge.instance.stopPreviewTone();
  }

  Future<void> _save() async {
    if (!_phraseValid || _saving) return;
    setState(() => _saving = true);
    unawaited(NativeAlarmBridge.instance.stopPreviewTone());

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = AppColors.separator(context).withValues(alpha: 0.35);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.84,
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
                        'Save',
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
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                  children: [
                    // Bold & comfortable 12-hour AM/PM time picker canvas
                    AppleCard(
                      borderRadius: 28,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: SizedBox(
                        height: 224,
                        child: CupertinoTheme(
                          data: CupertinoTheme.of(context).copyWith(
                            textTheme: CupertinoTheme.of(context)
                                .textTheme
                                .copyWith(
                                  dateTimePickerTextStyle: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.5,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                          ),
                          child: CupertinoDatePicker(
                            mode: CupertinoDatePickerMode.time,
                            use24hFormat: false,
                            itemExtent: 44,
                            selectionOverlayBuilder: (
                              context, {
                              required columnCount,
                              required selectedIndex,
                            }) {
                              return CupertinoPickerDefaultSelectionOverlay(
                                background: isDark
                                    ? Colors.white.withValues(alpha: 0.10)
                                    : Colors.black.withValues(alpha: 0.06),
                              );
                            },
                            initialDateTime: _selectedTime,
                            onDateTimeChanged: (dt) {
                              HapticFeedback.selectionClick();
                              _selectedTime = dt;
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Unified iOS grouped settings card
                    AppleCard(
                      borderRadius: 24,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Column(
                        children: [
                          // Weekday circles
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(7, (idx) {
                              final day = idx + 1;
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
                                  width: 36,
                                  height: 36,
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
                                      fontSize: 13.5,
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
                          Divider(height: 22, color: dividerColor),
                          // Label row
                          Row(
                            children: [
                              Text(
                                'Label',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: CupertinoTextField(
                                  controller: _labelController,
                                  textAlign: TextAlign.end,
                                  placeholder: 'Alarm',
                                  decoration: const BoxDecoration(
                                    color: Colors.transparent,
                                  ),
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Divider(height: 20, color: dividerColor),
                          // Wake-up phrase field (with cycle-phrase icon button)
                          Row(
                            children: [
                              Expanded(
                                child: CupertinoTextField(
                                  controller: _phraseController,
                                  placeholder: 'Wake-up phrase (8+ chars)',
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF2C2C2E)
                                        : const Color(0xFFF2F2F7),
                                    borderRadius: BorderRadius.circular(12),
                                    border: _phraseValid
                                        ? null
                                        : Border.all(
                                            color: AppColors.appleRed,
                                            width: 1.2,
                                          ),
                                  ),
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    color: AppColors.textPrimary(context),
                                  ),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Semantics(
                                label: 'Next sample phrase',
                                button: true,
                                child: CupertinoButton(
                                  padding: const EdgeInsets.all(9),
                                  minimumSize: const Size(38, 38),
                                  color: isDark
                                      ? const Color(0xFF2C2C2E)
                                      : const Color(0xFFF2F2F7),
                                  borderRadius: BorderRadius.circular(12),
                                  onPressed: _cycleSamplePhrase,
                                  child: Icon(
                                    CupertinoIcons.sparkles,
                                    size: 18,
                                    color: AppColors.activeOrange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Divider(height: 22, color: dividerColor),
                          // Sound selector row
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _openTonePicker,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Text(
                                    'Sound',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary(context),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    AlarmToneOption.labelFor(_toneId),
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: AppColors.textSecondary(context),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    CupertinoIcons.chevron_right,
                                    size: 16,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Divider(height: 20, color: dividerColor),
                          // Fade-in switch
                          Row(
                            children: [
                              Text(
                                'Fade-In',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              const Spacer(),
                              CupertinoSwitch(
                                value: _fadeIn,
                                activeTrackColor: AppColors.activeOrange,
                                onChanged: (v) => setState(() => _fadeIn = v),
                              ),
                            ],
                          ),
                          Divider(height: 18, color: dividerColor),
                          // Vibrate switch
                          Row(
                            children: [
                              Text(
                                'Vibrate',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              const Spacer(),
                              CupertinoSwitch(
                                value: _vibrate,
                                activeTrackColor: AppColors.activeOrange,
                                onChanged: (v) => setState(() => _vibrate = v),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (widget.onDelete != null) ...[
                      const SizedBox(height: 16),
                      AppleCard(
                        borderRadius: 20,
                        padding: EdgeInsets.zero,
                        onTap: () async {
                          final confirmed = await AppleDialog.confirmDelete(
                            context,
                            title: 'Delete Alarm?',
                            message:
                                'This alarm will be permanently removed.',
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

class _TonePickerSheet extends StatefulWidget {
  final String selectedToneId;
  final ValueChanged<String> onSelected;

  const _TonePickerSheet({
    required this.selectedToneId,
    required this.onSelected,
  });

  @override
  State<_TonePickerSheet> createState() => _TonePickerSheetState();
}

class _TonePickerSheetState extends State<_TonePickerSheet> {
  late String _currentId;
  String? _previewingId;

  @override
  void initState() {
    super.initState();
    _currentId = widget.selectedToneId;
  }

  @override
  void dispose() {
    NativeAlarmBridge.instance.stopPreviewTone();
    super.dispose();
  }

  Future<void> _togglePreview(String id) async {
    HapticFeedback.selectionClick();
    if (_previewingId == id) {
      await NativeAlarmBridge.instance.stopPreviewTone();
      if (mounted) setState(() => _previewingId = null);
    } else {
      await NativeAlarmBridge.instance.previewTone(id);
      if (mounted) setState(() => _previewingId = id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dividerColor = AppColors.separator(context).withValues(alpha: 0.35);

    return SizedBox(
      height: 410,
      child: AppleFrostedSheetContainer(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.textSecondary(context).withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Row(
                  children: [
                    const SizedBox(width: 52),
                    const Spacer(),
                    Text(
                      'Sound',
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
                          color: AppColors.activeOrange,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AppleCard(
                  borderRadius: 22,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  child: Column(
                    children: List.generate(AlarmToneOption.all.length, (i) {
                      final tone = AlarmToneOption.all[i];
                      final selected = _currentId == tone.id;
                      final previewing = _previewingId == tone.id;
                      return Column(
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _currentId = tone.id);
                              widget.onSelected(tone.id);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  Icon(
                                    selected
                                        ? CupertinoIcons.checkmark
                                        : null,
                                    size: 18,
                                    color: AppColors.activeOrange,
                                  ),
                                  if (!selected) const SizedBox(width: 18),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      tone.label,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: AppColors.textPrimary(context),
                                      ),
                                    ),
                                  ),
                                  Semantics(
                                    label: previewing
                                        ? 'Stop ${tone.label}'
                                        : 'Preview ${tone.label}',
                                    button: true,
                                    child: CupertinoButton(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(34, 34),
                                      onPressed: () => _togglePreview(tone.id),
                                      child: Icon(
                                        previewing
                                            ? CupertinoIcons.stop_circle_fill
                                            : CupertinoIcons.play_circle_fill,
                                        size: 24,
                                        color: previewing
                                            ? AppColors.appleRed
                                            : AppColors.primary(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (i < AlarmToneOption.all.length - 1)
                            Divider(height: 1, color: dividerColor),
                        ],
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
