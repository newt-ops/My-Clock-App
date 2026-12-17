import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/apple_ui.dart';
import '../settings/settings_provider.dart';
import '../timer/circular_timer_painter.dart';
import 'analytics_provider.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenSettings;

  const AnalyticsScreen({super.key, required this.onOpenSettings});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsRange _range = AnalyticsRange.week;

  @override
  Widget build(BuildContext context) {
    final analyticsAsync = ref.watch(analyticsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPad = MediaQuery.paddingOf(context).bottom + 104;

    return AppleAmbientBackground(
      accent: AppColors.primary(context),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          AppleGlassHeader(
            title: 'Analytics',
            subtitle: 'Focus habits & wake consistency',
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
              onTap: () {
                ref.read(settingsProvider.notifier).setThemeMode(
                      isDark ? ThemeMode.light : ThemeMode.dark,
                    );
              },
              padding: const EdgeInsets.all(10),
              child: Icon(
                isDark
                    ? CupertinoIcons.moon_fill
                    : CupertinoIcons.sun_max_fill,
                color:
                    isDark ? AppColors.activeOrange : AppColors.lightAmberIcon,
                size: 20,
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad),
            sliver: analyticsAsync.when(
              loading: () => const SliverToBoxAdapter(
                child: AnalyticsSkeleton(),
              ),
              error: (err, _) => SliverFillRemaining(
                child: Center(child: Text('Error loading analytics: $err')),
              ),
              data: (data) {
                final buckets = switch (_range) {
                  AnalyticsRange.day => data.dayBuckets,
                  AnalyticsRange.week => data.weekBuckets,
                  AnalyticsRange.month => data.monthBuckets,
                };

                return SliverList(
                  delegate: SliverChildListDelegate([
                    StaggeredEntrance(
                      index: 0,
                      child: Row(
                        children: [
                          Expanded(
                            child: GlassCard(
                              enableBlur: false,
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 68,
                                    height: 68,
                                    child: CustomPaint(
                                      painter: CircularTimerPainter(
                                        progress: data.todayGoalProgress,
                                        accentColor: AppColors.appleGreen,
                                        trackColor: AppColors.elevated(context),
                                        strokeWidth: 8,
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${(data.todayGoalProgress * 100).round()}%',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                AppColors.textPrimary(context),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Today',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary(
                                              context,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${data.todayMinutes}m',
                                          style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                AppColors.textPrimary(context),
                                          ),
                                        ),
                                        Text(
                                          'of ${data.dailyGoalMinutes}m goal',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary(
                                              context,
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: GlassCard(
                              enableBlur: false,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        CupertinoIcons.flame_fill,
                                        color: AppColors.activeOrange,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Streak',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              AppColors.textSecondary(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${data.currentStreakDays} ${data.currentStreakDays == 1 ? 'day' : 'days'}',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary(context),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${data.totalHoursAllTime.toStringAsFixed(1)}h total • ${data.totalSessionsCount} runs',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const AppleSectionHeader(title: 'Focus Time'),
                    StaggeredEntrance(
                      index: 1,
                      child: GlassCard(
                        enableBlur: false,
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        child: Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: CupertinoSlidingSegmentedControl<
                                  AnalyticsRange>(
                                groupValue: _range,
                                children: const {
                                  AnalyticsRange.day: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 6),
                                    child: Text('Day'),
                                  ),
                                  AnalyticsRange.week: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 6),
                                    child: Text('Week'),
                                  ),
                                  AnalyticsRange.month: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 6),
                                    child: Text('Month'),
                                  ),
                                },
                                onValueChanged: (v) {
                                  if (v != null) setState(() => _range = v);
                                },
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 185,
                              child: _FocusBarChart(buckets: buckets),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const AppleSectionHeader(title: 'Category Breakdown'),
                    StaggeredEntrance(
                      index: 2,
                      child: GlassCard(
                        enableBlur: false,
                        padding: const EdgeInsets.all(16),
                        child: data.categoryBreakdown.isEmpty
                            ? Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 18),
                                child: Center(
                                  child: Text(
                                    'Complete a focus timer (1+ min) to see your breakdown.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textSecondary(context),
                                    ),
                                  ),
                                ),
                              )
                            : _CategoryDonutCard(items: data.categoryBreakdown),
                      ),
                    ),

                    const AppleSectionHeader(title: 'Wake-Up Consistency'),
                    StaggeredEntrance(
                      index: 3,
                      child: GlassCard(
                        enableBlur: false,
                        padding: const EdgeInsets.all(16),
                        child: data.alarmLogs.isEmpty
                            ? Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.activeOrange
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      CupertinoIcons.sunrise_fill,
                                      color: AppColors.activeOrange,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Dismissed alarms and typing challenge attempts will appear here.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textSecondary(context),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _StatPill(
                                          label: 'Avg Wake Time',
                                          value: data.avgWakeTimeFormatted ??
                                              '--:--',
                                          accent: AppColors.activeOrange,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _StatPill(
                                          label: 'Avg Attempts',
                                          value: data.avgWakeAttempts
                                              .toStringAsFixed(1),
                                          accent: AppColors.primary(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ...data.alarmLogs.take(4).map((log) {
                                    final dt =
                                        DateTime.fromMillisecondsSinceEpoch(
                                      log.dismissedAtMs,
                                    );
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            CupertinoIcons.checkmark_seal_fill,
                                            size: 16,
                                            color: AppColors.appleGreen,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              log.label,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w500,
                                                color: AppColors.textPrimary(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${DateFormat('MMM d, h:mm a').format(dt)} • ${log.attempts} ${log.attempts == 1 ? 'try' : 'tries'}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.textSecondary(
                                                context,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ),
                      ),
                    ),

                    if (data.recentSessions.isNotEmpty) ...[
                      const AppleSectionHeader(title: 'Recent Focus Sessions'),
                      StaggeredEntrance(
                        index: 4,
                        child: GlassCard(
                          enableBlur: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Column(
                            children: data.recentSessions.map((session) {
                              final dt = DateTime.fromMillisecondsSinceEpoch(
                                session.startedAtMs,
                              );
                              final mins =
                                  math.max(1, session.actualSeconds ~/ 60);
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: Color(session.colorValue),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            session.label,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimary(
                                                context,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${session.category} • ${DateFormat('MMM d, h:mm a').format(dt)}${session.completed ? '' : ' • Partial'}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.textSecondary(
                                                context,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${mins}m',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary(context),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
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

class _FocusBarChart extends StatelessWidget {
  final List<ChartBucket> buckets;

  const _FocusBarChart({required this.buckets});

  @override
  Widget build(BuildContext context) {
    final maxMinutes = buckets.fold<double>(
      30,
      (m, b) => b.minutes > m ? b.minutes : m,
    );
    final primary = AppColors.primary(context);
    final labelColor = AppColors.textSecondary(context);

    return BarChart(
      BarChartData(
        maxY: (maxMinutes * 1.15).ceilToDouble(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: math.max(10, (maxMinutes / 3).roundToDouble()),
          getDrawingHorizontalLine: (_) => FlLine(
            color: AppColors.separator(context).withValues(alpha: 0.25),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (val, _) => Text(
                '${val.toInt()}m',
                style: TextStyle(fontSize: 10.5, color: labelColor),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              getTitlesWidget: (val, _) {
                final i = val.toInt();
                if (i < 0 || i >= buckets.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    buckets[i].label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: labelColor,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(buckets.length, (i) {
          final mins = buckets[i].minutes;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: mins,
                width: buckets.length <= 4 ? 26 : 18,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(7),
                ),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    primary.withValues(alpha: 0.72),
                    primary,
                  ],
                ),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: (maxMinutes * 1.15).ceilToDouble(),
                  color: AppColors.elevated(context).withValues(alpha: 0.45),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _CategoryDonutCard extends StatelessWidget {
  final List<CategoryBreakdownItem> items;

  const _CategoryDonutCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final total = items.fold<double>(0, (sum, i) => sum + i.minutes);
    return Row(
      children: [
        SizedBox(
          width: 120,
          height: 120,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 34,
              sectionsSpace: 3,
              startDegreeOffset: -90,
              sections: items.map((item) {
                return PieChartSectionData(
                  value: math.max(item.minutes, 0.5),
                  color: Color(item.colorValue),
                  radius: 22,
                  showTitle: false,
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            children: items.map((item) {
              final pct =
                  total <= 0 ? 0 : ((item.minutes / total) * 100).round();
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: Color(item.colorValue),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.category,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                    ),
                    Text(
                      '${item.minutes.round()}m ($pct%)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _StatPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
