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

/// iOS-inspired card:
/// - When [enableBlur] is false (default for scrolling cards), renders a clean,
///   flat OLED/iOS surface (#1C1C1E dark / #FFFFFF light) with a crisp 1px
///   hairline border and zero blur/glow overhead.
/// - When [enableBlur] is true (modals, dialogs, floating overlays), adds a
///   frosted BackdropFilter wrapped in RepaintBoundary.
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
    this.borderRadius = const BorderRadius.all(Radius.circular(26)),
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
        (useBlur
            ? (isDark
                ? const Color(0xFF1C1C1E).withValues(alpha: 0.78)
                : Colors.white.withValues(alpha: tintOpacity))
            : (isDark ? AppColors.darkCard : AppColors.lightCard));

    final effectiveBorder = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.06));

    Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: effectiveTint,
        border: Border.all(color: effectiveBorder, width: 1),
      ),
      child: Padding(padding: padding, child: child),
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
      decoration: useBlur
          ? BoxDecoration(
              borderRadius: borderRadius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            )
          : null,
      child: panel,
    );

    if (onTap != null) {
      content = SpringTapScale(
        onTap: onTap,
        pressedScale: 0.98,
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
    this.blur = 18,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur = blur > 0 && GlassConfigScope.blurEnabled(context);

    final fill = tintColor ??
        (isDark
            ? const Color(0xFF1C1C1E).withValues(alpha: useBlur ? 0.78 : 0.94)
            : Colors.white.withValues(alpha: useBlur ? 0.76 : 0.96));
    final stroke = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.08));

    final inner = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: stroke, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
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
      pressedScale: 0.93,
      enableHaptic: true,
      child: pill,
    );
  }
}

/// Clean flat iOS background (#000000 dark / #F2F2F7 light) — zero radial bands.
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
    return ColoredBox(
      color: AppColors.background(context),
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
    this.borderRadius = 32,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur = GlassConfigScope.blurEnabled(context);

    final inner = Container(
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF1C1C1E) : Colors.white)
            .withValues(alpha: useBlur ? 0.92 : 0.99),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(borderRadius),
        ),
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.06),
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
