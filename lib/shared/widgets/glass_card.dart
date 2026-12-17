import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'apple_animations.dart';

/// Global blur preference inherited by glass components so low-end devices
/// or accessibility settings can disable GPU blurs cleanly.
class GlassConfigScope extends InheritedWidget {
  final bool enableBlur;

  const GlassConfigScope({
    super.key,
    required this.enableBlur,
    required super.child,
  });

  static bool blurEnabled(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<GlassConfigScope>();
    final animationsDisabled =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return (scope?.enableBlur ?? true) && !animationsDisabled;
  }

  @override
  bool updateShouldNotify(GlassConfigScope oldWidget) =>
      oldWidget.enableBlur != enableBlur;
}

/// Theme-aware iOS glass panel.
/// Set [enableBlur] to false inside scrolling lists so scroll frames stay 60/120fps.
class GlassCard extends StatelessWidget {
  final Widget child;
  final double blur;
  final bool enableBlur;
  final double tintOpacity;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? tintColor;
  final Color? borderColor;

  const GlassCard({
    super.key,
    required this.child,
    this.blur = 18,
    this.enableBlur = true,
    this.tintOpacity = 0.88,
    this.borderRadius = const BorderRadius.all(Radius.circular(22)),
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.tintColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur =
        enableBlur && blur > 0 && GlassConfigScope.blurEnabled(context);

    final effectiveTint = tintColor ??
        (isDark
            ? const Color(0xFF1C1C1E).withValues(alpha: useBlur ? 0.72 : 0.90)
            : Colors.white.withValues(alpha: useBlur ? tintOpacity : 0.96));

    final sheenTop = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.55);
    final sheenBottom = isDark
        ? Colors.white.withValues(alpha: 0.01)
        : Colors.white.withValues(alpha: 0.12);

    final effectiveBorder = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.06));

    Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: effectiveTint,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [sheenTop, sheenBottom],
        ),
        border: Border.all(color: effectiveBorder, width: 1),
      ),
      child: Stack(
        children: [
          Padding(padding: padding, child: child),
          if (isDark)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 14,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: borderRadius.topLeft,
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (useBlur) {
      panel = RepaintBoundary(
        child: ClipRRect(
          borderRadius: borderRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: panel,
          ),
        ),
      );
    }

    Widget content = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: isDark ? 20 : 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: panel,
    );

    if (onTap != null) {
      content = SpringTapScale(
        onTap: onTap,
        enableHaptic: true,
        child: content,
      );
    }
    return content;
  }
}

class GlassPillButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? tintColor;
  final Color? borderColor;
  final double blur;

  const GlassPillButton({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.tintColor,
    this.borderColor,
    this.blur = 14,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur = blur > 0 && GlassConfigScope.blurEnabled(context);

    final fill = tintColor ??
        (isDark
            ? Colors.white.withValues(alpha: useBlur ? 0.12 : 0.16)
            : Colors.white.withValues(alpha: useBlur ? 0.82 : 0.96));
    final stroke = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.18)
            : Colors.black.withValues(alpha: 0.08));

    final inner = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: stroke, width: 1),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Padding(padding: padding, child: child),
    );

    final pill = useBlur
        ? RepaintBoundary(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: inner,
              ),
            ),
          )
        : inner;

    if (onTap == null) return pill;
    return SpringTapScale(
      onTap: onTap,
      pressedScale: 0.94,
      enableHaptic: true,
      child: pill,
    );
  }
}

/// Clean theme-aware ambient background:
/// - Dark Mode: pure OLED dark base with a soft centered warm glow (no vertical edge bands).
/// - Light Mode: crisp iOS grouped light surface (#F2F2F7) with a very soft top luminance (no dark/muddy blobs).
class AppleAmbientBackground extends StatelessWidget {
  final Widget child;
  final Color? accent;

  const AppleAmbientBackground({
    super.key,
    required this.child,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBg = AppColors.background(context);
    final highlight = accent ?? AppColors.activeOrange;

    if (!isDark) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: baseBg,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFF7F7FA),
              baseBg,
              baseBg,
            ],
            stops: const [0.0, 0.38, 1.0],
          ),
        ),
        child: child,
      );
    }

    // Dark Mode: blend opaque colors (no alpha-over-transparent banding) centered smoothly
    final softTopGlow = Color.lerp(baseBg, highlight, 0.11)!;
    final midTone = Color.lerp(baseBg, highlight, 0.04)!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: baseBg,
        gradient: RadialGradient(
          center: const Alignment(0.0, -0.55),
          radius: 1.05,
          colors: [
            softTopGlow,
            midTone,
            baseBg,
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
      ),
      child: child,
    );
  }
}

class AppleFrostedSheetContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;

  const AppleFrostedSheetContainer({
    super.key,
    required this.child,
    this.borderRadius = 28,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur = GlassConfigScope.blurEnabled(context);

    final inner = Container(
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7))
            .withValues(alpha: useBlur ? 0.92 : 0.98),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(borderRadius),
        ),
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.16)
                : Colors.black.withValues(alpha: 0.08),
            width: 0.9,
          ),
        ),
      ),
      child: child,
    );

    return Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle(
        style: TextStyle(
          color: AppColors.textPrimary(context),
          fontSize: 16,
          decoration: TextDecoration.none,
        ),
        child: useBlur
            ? RepaintBoundary(
                child: ClipRRect(
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(borderRadius)),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: inner,
                  ),
                ),
              )
            : ClipRRect(
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(borderRadius)),
                child: inner,
              ),
      ),
    );
  }
}
