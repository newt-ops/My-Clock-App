import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'glass_card.dart';

class AppleGlassHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;

  const AppleGlassHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _AppleGlassHeaderDelegate(
        title: title,
        subtitle: subtitle,
        leading: leading,
        trailing: trailing,
        topPadding: topPadding,
      ),
    );
  }
}

class _AppleGlassHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final double topPadding;

  _AppleGlassHeaderDelegate({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    required this.topPadding,
  });

  @override
  double get minExtent => topPadding + 56;

  @override
  double get maxExtent => topPadding + (subtitle != null ? 132 : 108);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final range = (maxExtent - minExtent).clamp(1.0, 200.0);
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final collapsed = t > 0.55;
    final showBarChrome = t > 0.03;

    final useBlur = GlassConfigScope.blurEnabled(context) && showBarChrome;
    final tintAlpha = showBarChrome
        ? (useBlur ? lerpDouble(0.0, 0.78, t)! : lerpDouble(0.0, 0.94, t)!)
        : 0.0;
    final tint = (isDark ? Colors.black : const Color(0xFFF2F2F7))
        .withValues(alpha: tintAlpha);
    final borderOpacity = showBarChrome
        ? lerpDouble(0.0, isDark ? 0.14 : 0.10, t)!
        : 0.0;

    final largeTitleOpacity = (1.0 - t * 2.2).clamp(0.0, 1.0);

    final content = Container(
      padding: EdgeInsets.only(top: topPadding),
      decoration: BoxDecoration(
        color: tint,
        border: showBarChrome
            ? Border(
                bottom: BorderSide(
                  color: (isDark ? Colors.white : Colors.black)
                      .withValues(alpha: borderOpacity),
                  width: 0.6,
                ),
              )
            : null,
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Top toolbar row: guaranteed clear of the expanded large title below it
          Positioned(
            left: 16,
            right: 16,
            top: 4,
            height: 48,
            child: Row(
              children: [
                if (leading != null) leading! else const SizedBox(width: 40),
                Expanded(
                  child: Center(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 160),
                      opacity: collapsed ? 1.0 : 0.0,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                    ),
                  ),
                ),
                if (trailing != null) trailing! else const SizedBox(width: 40),
              ],
            ),
          ),
          // Expanded iOS Large Title strictly below the toolbar row
          if (largeTitleOpacity > 0.01)
            Positioned(
              left: 20,
              right: 20,
              top: 58,
              child: IgnorePointer(
                child: Opacity(
                  opacity: largeTitleOpacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 34,
                          height: 1.12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.9,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            height: 1.25,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (!useBlur) return content;
    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: content,
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _AppleGlassHeaderDelegate oldDelegate) {
    return oldDelegate.title != title ||
        oldDelegate.subtitle != subtitle ||
        oldDelegate.topPadding != topPadding ||
        oldDelegate.leading != leading ||
        oldDelegate.trailing != trailing;
  }
}

class AppleSectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const AppleSectionHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: AppColors.textSecondary(context),
            ),
          ),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}
