import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/apple_widgets.dart';
import 'timer_preset_model.dart';

class PresetEditorSheet extends StatefulWidget {
  final TimerPresetModel? existing;
  final List<String> existingCategories;
  final Future<void> Function(TimerPresetModel preset) onSave;
  final Future<void> Function()? onDelete;

  const PresetEditorSheet({
    super.key,
    this.existing,
    required this.existingCategories,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<PresetEditorSheet> createState() => _PresetEditorSheetState();
}

class _PresetEditorSheetState extends State<PresetEditorSheet> {
  late TextEditingController _labelController;
  late TextEditingController _customCategoryController;
  late Duration _duration;
  late String _selectedCategory;
  late int _selectedColorValue;
  bool _isCustomCategory = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _labelController = TextEditingController(text: existing?.label ?? '');
    _duration = Duration(seconds: existing?.durationSeconds ?? 25 * 60);
    _selectedCategory = existing?.category ?? 'Study';
    _customCategoryController = TextEditingController();
    _selectedColorValue =
        existing?.colorValue ?? PresetCategoryDefaults.palette.first.toARGB32();
  }

  @override
  void dispose() {
    _labelController.dispose();
    _customCategoryController.dispose();
    super.dispose();
  }

  bool get _canSave {
    final hasDuration = _duration.inSeconds >= 10;
    final hasLabel = _labelController.text.trim().isNotEmpty;
    final catOk = !_isCustomCategory ||
        _customCategoryController.text.trim().isNotEmpty;
    return hasDuration && hasLabel && catOk;
  }

  Future<void> _save() async {
    if (!_canSave || _saving) return;
    setState(() => _saving = true);
    final category = _isCustomCategory
        ? _customCategoryController.text.trim()
        : _selectedCategory;
    final preset = TimerPresetModel(
      id: widget.existing?.id,
      label: _labelController.text.trim(),
      durationSeconds: _duration.inSeconds,
      category: category,
      colorValue: _selectedColorValue,
      sortOrder: widget.existing?.sortOrder ?? 0,
    );
    await widget.onSave(preset);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final categories = {
      ...PresetCategoryDefaults.builtIn,
      ...widget.existingCategories,
    }.toList();

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.86,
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
                        style: TextStyle(color: AppColors.primary(context)),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      widget.existing == null ? 'New Preset' : 'Edit Preset',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const Spacer(),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: _canSave && !_saving ? _save : null,
                      child: Text(
                        'Save',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _canSave
                              ? AppColors.primary(context)
                              : AppColors.textSecondary(context),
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
                    AppleCard(
                      borderRadius: 26,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: SizedBox(
                        height: 204,
                        child: CupertinoTheme(
                          data: CupertinoTheme.of(context).copyWith(
                            textTheme: CupertinoTheme.of(context)
                                .textTheme
                                .copyWith(
                                  dateTimePickerTextStyle: TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                          ),
                          child: CupertinoTimerPicker(
                            mode: CupertinoTimerPickerMode.hms,
                            itemExtent: 42,
                            initialTimerDuration: _duration,
                            onTimerDurationChanged: (d) {
                              HapticFeedback.selectionClick();
                              setState(() => _duration = d);
                            },
                          ),
                        ),
                      ),
                    ),
                    const AppleSectionHeader(title: 'Details'),
                    AppleCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CupertinoTextField(
                            controller: _labelController,
                            placeholder: 'Preset name (e.g. Calculus Review)',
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
                          const SizedBox(height: 14),
                          Text(
                            'Category',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ...categories.map((cat) {
                                final active =
                                    !_isCustomCategory && _selectedCategory == cat;
                                return _CategoryChip(
                                  label: cat,
                                  active: active,
                                  color: Color(_selectedColorValue),
                                  onTap: () => setState(() {
                                    _isCustomCategory = false;
                                    _selectedCategory = cat;
                                  }),
                                );
                              }),
                              _CategoryChip(
                                label: '+ Custom',
                                active: _isCustomCategory,
                                color: Color(_selectedColorValue),
                                onTap: () =>
                                    setState(() => _isCustomCategory = true),
                              ),
                            ],
                          ),
                          if (_isCustomCategory) ...[
                            const SizedBox(height: 10),
                            CupertinoTextField(
                              controller: _customCategoryController,
                              placeholder: 'Custom category name',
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
                              onChanged: (_) => setState(() {}),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text(
                            'Color Tag',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: PresetCategoryDefaults.palette.map((c) {
                              final selected = c.toARGB32() == _selectedColorValue;
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(
                                    () => _selectedColorValue = c.toARGB32(),
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: c,
                                    shape: BoxShape.circle,
                                    border: selected
                                        ? Border.all(
                                            color:
                                                AppColors.textPrimary(context),
                                            width: 2.5,
                                          )
                                        : null,
                                  ),
                                  child: selected
                                      ? const Icon(
                                          CupertinoIcons.checkmark,
                                          size: 16,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                              );
                            }).toList(),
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
                            title: 'Delete Preset?',
                            message:
                                'Remove "${widget.existing?.label ?? 'this preset'}" from your presets?',
                          );
                          if (!confirmed) return;
                          await widget.onDelete!();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 15),
                          child: Center(
                            child: Text(
                              'Delete Preset',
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

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.active,
    required this.color,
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.2)
              : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7)),
          borderRadius: BorderRadius.circular(99),
          border: active ? Border.all(color: color, width: 1.2) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: active ? color : AppColors.textSecondary(context),
          ),
        ),
      ),
    );
  }
}
