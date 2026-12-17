import 'package:flutter/material.dart';

import 'glass_card.dart';

class ShimmerSweep extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const ShimmerSweep({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1450),
  });

  @override
  State<ShimmerSweep> createState() => _ShimmerSweepState();
}

class _ShimmerSweepState extends State<ShimmerSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.07);
    final highlight = isDark
        ? Colors.white.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: 0.75);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final slide = -1.0 + _controller.value * 3.0;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 0.6, -0.2),
              end: Alignment(slide + 0.6, 0.2),
              colors: [base, highlight, base],
              stops: const [0.15, 0.5, 0.85],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.black.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

class ShimmerCircle extends StatelessWidget {
  final double size;

  const ShimmerCircle({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.black.withValues(alpha: 0.08),
      ),
    );
  }
}

class AlarmListSkeleton extends StatelessWidget {
  const AlarmListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSweep(
      child: Column(
        children: List.generate(3, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
              enableBlur: false,
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        ShimmerBox(width: 118, height: 38, borderRadius: 12),
                        SizedBox(height: 10),
                        ShimmerBox(width: 165, height: 14),
                        SizedBox(height: 10),
                        ShimmerBox(width: 130, height: 22, borderRadius: 99),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const ShimmerBox(width: 52, height: 32, borderRadius: 99),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class TimerPresetsSkeleton extends StatelessWidget {
  const TimerPresetsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSweep(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassCard(
            enableBlur: false,
            padding: EdgeInsets.all(16),
            margin: EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                ShimmerBox(width: 40, height: 40, borderRadius: 12),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 150, height: 16),
                      SizedBox(height: 6),
                      ShimmerBox(width: 210, height: 13),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ...List.generate(3, (_) {
            return const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: GlassCard(
                enableBlur: false,
                padding: EdgeInsets.fromLTRB(14, 14, 12, 14),
                child: Row(
                  children: [
                    ShimmerBox(width: 8, height: 36, borderRadius: 99),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerBox(width: 130, height: 16),
                          SizedBox(height: 6),
                          ShimmerBox(width: 72, height: 13),
                        ],
                      ),
                    ),
                    ShimmerCircle(size: 40),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class AnalyticsSkeleton extends StatelessWidget {
  const AnalyticsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSweep(
      child: Column(
        children: [
          Row(
            children: const [
              Expanded(
                child: GlassCard(
                  enableBlur: false,
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      ShimmerCircle(size: 64),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ShimmerBox(width: 48, height: 12),
                            SizedBox(height: 8),
                            ShimmerBox(width: 68, height: 24),
                            SizedBox(height: 6),
                            ShimmerBox(width: 72, height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: GlassCard(
                  enableBlur: false,
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 68, height: 14),
                      SizedBox(height: 10),
                      ShimmerBox(width: 84, height: 26),
                      SizedBox(height: 8),
                      ShimmerBox(width: 100, height: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const GlassCard(
            enableBlur: false,
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                ShimmerBox(height: 34, borderRadius: 12),
                SizedBox(height: 18),
                ShimmerBox(height: 168, borderRadius: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
