import 'package:flutter/material.dart';

import '../../shared/widgets/apple_animations.dart';
import '../theme/app_theme.dart';

export '../../shared/widgets/apple_ui.dart';

/// Solid/elevated rounded Apple card for use inside already-blurred sheets/modals
/// (avoids stacked BackdropFilters per glass performance rules).
class AppleCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Border? border;

  const AppleCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = 20,
    this.onTap,
    this.backgroundColor,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bg = backgroundColor ?? AppColors.card(context);

    final decoration = BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(borderRadius),
      border: border ??
          (isDark
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.8,
                )
              : null),
      boxShadow: isDark
          ? null
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.045),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
    );

    final card = Container(
      margin: margin,
      decoration: decoration,
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) return card;
    return SpringTapScale(onTap: onTap, child: card);
  }
}
