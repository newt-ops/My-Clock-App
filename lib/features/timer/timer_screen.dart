import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/apple_ui.dart';
import 'circular_timer_painter.dart';
import 'preset_editor_sheet.dart';
import 'timer_preset_model.dart';
import 'timer_provider.dart';

class TimerScreen extends ConsumerStatefulWidget {
  const TimerScreen({super.key});

  @override
  ConsumerState<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends ConsumerState<TimerScreen> {
  String _selectedCategory = 'All';
  bool _reordering = false;

  Future<void> _openPresetEditor(
    List<TimerPresetModel> allPresets, [
    TimerPresetModel? existing,
  ]) async {
    final cats = allPresets.map((p) => p.category).toSet().toList();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => PresetEditorSheet(
        existing: existing,
        existingCategories: cats,
        onSave: (preset) async {
          final notifier = ref.read(timerPresetsProvider.notifier);
          if (existing == null) {
            await notifier.addPreset(preset);
          } else {
            await notifier.updatePreset(preset);
          }
          if (mounted) {
            AppleToast.show(
              context,
              message: existing == null
                  ? 'Preset "${preset.label}" added'
                  : 'Preset "${preset.label}" updated',
              subtitle: '${preset.category} • ${preset.formattedDuration}',
              type: AppleToastType.success,
            );
          }
        },
        onDelete: existing?.id != null
            ? () async {
                await ref
                    .read(timerPresetsProvider.notifier)
                    .deletePreset(existing!.id!);
                if (mounted) {
                  AppleToast.show(
                    context,
                    message: 'Preset deleted',
                    type: AppleToastType.info,
                  );
                }
              }
            : null,
      ),
    );
  }

  Future<void> _openQuickCustomTimer(List<TimerPresetModel> allPresets) async {
    final cats = {
      ...PresetCategoryDefaults.builtIn,
      ...allPresets.map((p) => p.category),
    }.toList();
    Duration chosen = const Duration(minutes: 20);
    String category = 'Focus';

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SizedBox(
              height: 440,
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
                          decoration: BoxDecoration(
                            color: AppColors.textSecondary(ctx)
                                .withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Quick Custom Timer',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary(ctx),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 190,
                          child: CupertinoTheme(
                            data: CupertinoTheme.of(ctx).copyWith(
                              textTheme: CupertinoTheme.of(ctx)
                                  .textTheme
                                  .copyWith(
                                    dateTimePickerTextStyle: TextStyle(
                                      fontSize: 25,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: AppColors.textPrimary(ctx),
                                    ),
                                  ),
                            ),
                            child: CupertinoTimerPicker(
                              mode: CupertinoTimerPickerMode.hms,
                              itemExtent: 42,
                              initialTimerDuration: chosen,
                              onTimerDurationChanged: (d) {
                                HapticFeedback.selectionClick();
                                setSheetState(() => chosen = d);
                              },
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: cats.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final c = cats[i];
                              final active = c == category;
                              return GestureDetector(
                                onTap: () =>
                                    setSheetState(() => category = c),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.activeOrange
                                            .withValues(alpha: 0.2)
                                        : AppColors.card(ctx),
                                    borderRadius: BorderRadius.circular(99),
                                    border: active
                                        ? Border.all(
                                            color: AppColors.activeOrange,
                                          )
                                        : null,
                                  ),
                                  child: Text(
                                    c,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: active
                                          ? AppColors.activeOrange
                                          : AppColors.textSecondary(ctx),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          width: double.infinity,
                          child: CupertinoButton(
                            color: AppColors.activeOrange,
                            borderRadius: BorderRadius.circular(16),
                            onPressed: chosen.inSeconds >= 10
                                ? () {
                                    HapticFeedback.mediumImpact();
                                    Navigator.of(ctx).pop();
                                    ref
                                        .read(activeTimerProvider.notifier)
                                        .startTimer(
                                          label: 'Custom $category',
                                          category: category,
                                          colorValue:
                                              AppColors.activeOrange.toARGB32(),
                                          durationSeconds: chosen.inSeconds,
                                        );
                                  }
                                : null,
                            child: const Text(
                              'Start Timer',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeTimer = ref.watch(activeTimerProvider);
    final presetsAsync = ref.watch(timerPresetsProvider);
    final accent = activeTimer != null
        ? Color(activeTimer.colorValue)
        : AppColors.primary(context);

    return AppleAmbientBackground(
      accent: accent,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutBack,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: activeTimer != null
            ? _ActiveTimerView(
                key: const ValueKey('active_timer'),
                timer: activeTimer,
                onPause: () => ref.read(activeTimerProvider.notifier).pause(),
                onResume: () => ref.read(activeTimerProvider.notifier).resume(),
                onEnd: () async {
                  final elapsed = activeTimer.totalSeconds -
                      (activeTimer.remainingMs ~/ 1000);
                  if (elapsed >= 10) {
                    final confirmed = await AppleDialog.confirm(
                      context,
                      title: 'End Focus Timer?',
                      message: elapsed >= 60
                          ? '${elapsed ~/ 60} min elapsed will be logged as a partial session.'
                          : 'Less than 1 minute has elapsed, so this session will not be logged.',
                      confirmLabel: 'End Timer',
                      tone: AppleDialogTone.danger,
                      icon: CupertinoIcons.stop_circle_fill,
                    );
                    if (!confirmed) return;
                  }
                  await ref.read(activeTimerProvider.notifier).endEarly();
                },
                onDismissCompleted: () =>
                    ref.read(activeTimerProvider.notifier).dismissCompleted(),
              )
            : _PresetsHomeView(
                key: const ValueKey('presets_home'),
                presetsAsync: presetsAsync,
                selectedCategory: _selectedCategory,
                reordering: _reordering,
                onSelectCategory: (cat) =>
                    setState(() => _selectedCategory = cat),
                onToggleReorder: () {
                  HapticFeedback.selectionClick();
                  setState(() => _reordering = !_reordering);
                },
                onAddPreset: (all) => _openPresetEditor(all),
                onEditPreset: (all, preset) => _openPresetEditor(all, preset),
                onQuickCustom: _openQuickCustomTimer,
                onStartPreset: (preset) {
                  HapticFeedback.mediumImpact();
                  ref.read(activeTimerProvider.notifier).startTimer(
                        presetId: preset.id,
                        label: preset.label,
                        category: preset.category,
                        colorValue: preset.colorValue,
                        durationSeconds: preset.durationSeconds,
                      );
                },
                onDeletePreset: (id) =>
                    ref.read(timerPresetsProvider.notifier).deletePreset(id),
                onReorder: (oldIndex, newIndex) => ref
                    .read(timerPresetsProvider.notifier)
                    .reorder(oldIndex, newIndex),
              ),
      ),
    );
  }
}

class _ActiveTimerView extends StatelessWidget {
  final ActiveTimerState timer;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onEnd;
  final VoidCallback onDismissCompleted;

  const _ActiveTimerView({
    super.key,
    required this.timer,
    required this.onPause,
    required this.onResume,
    required this.onEnd,
    required this.onDismissCompleted,
  });

  String _formatRemaining(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final accent = Color(timer.colorValue);
    final isDone = timer.status == TimerStatus.completed;
    final isPaused = timer.status == TimerStatus.paused;
    final eta = DateTime.fromMillisecondsSinceEpoch(timer.endAtMs);
    final etaStr = DateFormat('h:mm a').format(eta);
    final bottomPad = MediaQuery.of(context).padding.bottom + 98;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 18, 24, bottomPad),
        child: Column(
          children: [
            Row(
              children: [
                GlassPillButton(
                  tintColor: accent.withValues(alpha: 0.18),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        timer.category,
                        style: TextStyle(
                          color: accent,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  timer.label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              width: 274,
              height: 274,
              child: CustomPaint(
                painter: CircularTimerPainter(
                  progress: isDone ? 1.0 : timer.progress,
                  accentColor: isDone ? AppColors.appleGreen : accent,
                  trackColor: AppColors.elevated(context),
                  strokeWidth: 15,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isDone) ...[
                        const Icon(
                          CupertinoIcons.checkmark_circle_fill,
                          color: AppColors.appleGreen,
                          size: 44,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Complete!',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Focus session logged',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ] else ...[
                        Text(
                          _formatRemaining(timer.remainingSeconds),
                          style: TextStyle(
                            fontSize: timer.remainingSeconds >= 3600 ? 46 : 58,
                            fontWeight: FontWeight.w200,
                            letterSpacing: -1.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isPaused
                                  ? CupertinoIcons.pause_fill
                                  : CupertinoIcons.bell_fill,
                              size: 13,
                              color: AppColors.textSecondary(context),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isPaused ? 'Paused' : 'Ends at $etaStr',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(),
            if (isDone)
              SizedBox(
                width: double.infinity,
                child: CupertinoButton(
                  color: AppColors.appleGreen,
                  borderRadius: BorderRadius.circular(20),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  onPressed: onDismissCompleted,
                  child: const Text(
                    'Done',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: GlassCard(
                      enableBlur: false,
                      onTap: onEnd,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      borderRadius: BorderRadius.circular(20),
                      child: Center(
                        child: Text(
                          'End',
                          style: TextStyle(
                            color: AppColors.textPrimary(context),
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: CupertinoButton(
                      color: isPaused
                          ? AppColors.appleGreen
                          : AppColors.activeOrange,
                      borderRadius: BorderRadius.circular(20),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        if (isPaused) {
                          onResume();
                        } else {
                          onPause();
                        }
                      },
                      child: Text(
                        isPaused ? 'Resume' : 'Pause',
                        style: TextStyle(
                          color: isPaused ? Colors.white : Colors.black,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Text(
              'Sessions of 1 min or more count toward your Focus Analytics.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetsHomeView extends StatelessWidget {
  final AsyncValue<List<TimerPresetModel>> presetsAsync;
  final String selectedCategory;
  final bool reordering;
  final ValueChanged<String> onSelectCategory;
  final VoidCallback onToggleReorder;
  final ValueChanged<List<TimerPresetModel>> onAddPreset;
  final void Function(List<TimerPresetModel>, TimerPresetModel) onEditPreset;
  final ValueChanged<List<TimerPresetModel>> onQuickCustom;
  final ValueChanged<TimerPresetModel> onStartPreset;
  final ValueChanged<int> onDeletePreset;
  final void Function(int oldIndex, int newIndex) onReorder;

  const _PresetsHomeView({
    super.key,
    required this.presetsAsync,
    required this.selectedCategory,
    required this.reordering,
    required this.onSelectCategory,
    required this.onToggleReorder,
    required this.onAddPreset,
    required this.onEditPreset,
    required this.onQuickCustom,
    required this.onStartPreset,
    required this.onDeletePreset,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final presets = presetsAsync.value ?? const <TimerPresetModel>[];
    final categories = ['All', ...presets.map((p) => p.category).toSet()];
    final effectiveCategory =
        categories.contains(selectedCategory) ? selectedCategory : 'All';
    final bottomPad = MediaQuery.paddingOf(context).bottom + 104;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        AppleGlassHeader(
          title: 'Timer',
          subtitle: 'Focus presets & circular countdown',
          leading: presets.length > 1
              ? GlassPillButton(
                  onTap: onToggleReorder,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Text(
                    reordering ? 'Done' : 'Organize',
                    style: TextStyle(
                      color: AppColors.primary(context),
                      fontSize: 13.5,
                      fontWeight:
                          reordering ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                )
              : null,
          trailing: GlassPillButton(
            onTap: () => onAddPreset(presets),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            tintColor: AppColors.primary(context).withValues(alpha: 0.16),
            borderColor: AppColors.primary(context).withValues(alpha: 0.25),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.add,
                  color: AppColors.primary(context),
                  size: 17,
                ),
                const SizedBox(width: 4),
                Text(
                  'Preset',
                  style: TextStyle(
                    color: AppColors.primary(context),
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
          sliver: presetsAsync.when(
            loading: () => const SliverToBoxAdapter(
              child: TimerPresetsSkeleton(),
            ),
            error: (err, _) => SliverFillRemaining(
              child: Center(child: Text('Error loading presets: $err')),
            ),
            data: (allPresets) {
              if (reordering) {
                return SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'Drag handles to reorder your presets.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ),
                      Material(
                        color: Colors.transparent,
                        child: ReorderableListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: allPresets.length,
                          onReorder: onReorder,
                          itemBuilder: (context, index) {
                            final preset = allPresets[index];
                            return Padding(
                              key: ValueKey('reorder_${preset.id}'),
                              padding: const EdgeInsets.only(bottom: 10),
                              child: GlassCard(
                                enableBlur: false,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: preset.color,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            preset.label,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimary(
                                                context,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${preset.category} • ${preset.formattedDuration}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary(
                                                context,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      CupertinoIcons.line_horizontal_3,
                                      color: AppColors.textSecondary(context),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              }

              final filtered = effectiveCategory == 'All'
                  ? allPresets
                  : allPresets
                      .where((p) => p.category == effectiveCategory)
                      .toList();

              final grouped = <String, List<TimerPresetModel>>{};
              for (final p in filtered) {
                grouped.putIfAbsent(p.category, () => []).add(p);
              }

              var animIdx = 0;

              return SliverList(
                delegate: SliverChildListDelegate([
                  StaggeredEntrance(
                    index: animIdx++,
                    child: GlassCard(
                      enableBlur: false,
                      onTap: () => onQuickCustom(allPresets),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      margin: const EdgeInsets.only(bottom: 14),
                      tintColor: isDark
                          ? AppColors.activeOrange.withValues(alpha: 0.16)
                          : AppColors.lightAmberSurface,
                      borderColor: isDark
                          ? AppColors.activeOrange.withValues(alpha: 0.38)
                          : AppColors.activeOrange.withValues(alpha: 0.32),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.activeOrange,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              CupertinoIcons.timer,
                              color: Colors.black,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Quick Custom Timer',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                                Text(
                                  'Pick any duration without saving a preset',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            CupertinoIcons.chevron_right,
                            color: AppColors.textSecondary(context),
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final cat = categories[idx];
                        final active = cat == effectiveCategory;
                        return SpringTapScale(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelectCategory(cat);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.primary(context)
                                  : AppColors.card(context)
                                      .withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(99),
                              border: active
                                  ? null
                                  : Border.all(
                                      color: Colors.white.withValues(alpha: 0.2),
                                    ),
                            ),
                            child: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: active
                                    ? Colors.white
                                    : AppColors.textSecondary(context),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  if (allPresets.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: GlassCard(
                        enableBlur: false,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Text(
                              'No Timer Presets Yet',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Organize presets for Study, Work, or Breaks so starting a focus block takes one tap.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 16),
                            CupertinoButton.filled(
                              onPressed: () => onAddPreset(allPresets),
                              child: const Text('Add Preset'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...grouped.entries.map((entry) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppleSectionHeader(title: entry.key),
                          ...entry.value.map(
                            (preset) => StaggeredEntrance(
                              index: animIdx++,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Dismissible(
                                  key: ValueKey('preset_${preset.id}'),
                                  direction: DismissDirection.endToStart,
                                  confirmDismiss: (_) =>
                                      AppleDialog.confirmDelete(
                                    context,
                                    title: 'Delete Preset?',
                                    message:
                                        'Remove "${preset.label}" (${preset.formattedDuration})?',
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
                                    if (preset.id != null) {
                                      onDeletePreset(preset.id!);
                                      AppleToast.show(
                                        context,
                                        message: 'Preset deleted',
                                        type: AppleToastType.info,
                                      );
                                    }
                                  },
                                  child: GlassCard(
                                    enableBlur: false,
                                    onTap: () =>
                                        onEditPreset(allPresets, preset),
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      12,
                                      12,
                                      12,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: preset.color,
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                preset.label,
                                                style: TextStyle(
                                                  fontSize: 16.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textPrimary(
                                                    context,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                preset.formattedDuration,
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w500,
                                                  color:
                                                      AppColors.textSecondary(
                                                    context,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SpringTapScale(
                                          onTap: () => onStartPreset(preset),
                                          pressedScale: 0.9,
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: preset.color
                                                  .withValues(alpha: 0.18),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              CupertinoIcons.play_fill,
                                              color: preset.color,
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                ]),
              );
            },
          ),
        ),
      ],
    );
  }
}
