import 'dart:async';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import 'apple_animations.dart';
import 'glass_card.dart';

enum AppleToastType { info, success, warning, danger }

enum AppleToastPosition { top, bottom }

class AppleToast {
  AppleToast._();

  static OverlayEntry? _currentEntry;

  static void dismiss() {
    _currentEntry?.remove();
    _currentEntry = null;
  }

  static void show(
    BuildContext context, {
    required String message,
    String? subtitle,
    AppleToastType type = AppleToastType.info,
    AppleToastPosition position = AppleToastPosition.bottom,
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
    bool haptic = true,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismiss();

    if (haptic) {
      switch (type) {
        case AppleToastType.success:
          HapticFeedback.lightImpact();
        case AppleToastType.warning:
        case AppleToastType.danger:
          HapticFeedback.mediumImpact();
        case AppleToastType.info:
          HapticFeedback.selectionClick();
      }
    }

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _AppleToastOverlay(
        message: message,
        subtitle: subtitle,
        type: type,
        position: position,
        duration: duration,
        actionLabel: actionLabel,
        onAction: onAction,
        onDismissed: () {
          if (_currentEntry == entry) {
            entry.remove();
            _currentEntry = null;
          }
        },
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);
  }
}

class _AppleToastOverlay extends StatefulWidget {
  final String message;
  final String? subtitle;
  final AppleToastType type;
  final AppleToastPosition position;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismissed;

  const _AppleToastOverlay({
    required this.message,
    this.subtitle,
    required this.type,
    required this.position,
    required this.duration,
    this.actionLabel,
    this.onAction,
    required this.onDismissed,
  });

  @override
  State<_AppleToastOverlay> createState() => _AppleToastOverlayState();
}

class _AppleToastOverlayState extends State<_AppleToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  Timer? _autoTimer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    final beginOffset = widget.position == AppleToastPosition.top
        ? const Offset(0, -0.35)
        : const Offset(0, 0.35);
    _slide = Tween<Offset>(
      begin: beginOffset,
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _controller.forward();
    _autoTimer = Timer(widget.duration, _close);
  }

  Future<void> _close() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _autoTimer?.cancel();
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  (IconData, Color, Color) _styleForType(bool isDark) {
    return switch (widget.type) {
      AppleToastType.success => (
          CupertinoIcons.checkmark_circle_fill,
          AppColors.appleGreen,
          isDark
              ? AppColors.appleGreen.withValues(alpha: 0.18)
              : const Color(0xFFE9FBF0),
        ),
      AppleToastType.warning => (
          CupertinoIcons.exclamationmark_triangle_fill,
          isDark ? AppColors.activeOrange : AppColors.lightAmberIcon,
          isDark
              ? AppColors.activeOrange.withValues(alpha: 0.18)
              : AppColors.lightAmberSurface,
        ),
      AppleToastType.danger => (
          CupertinoIcons.xmark_octagon_fill,
          AppColors.appleRed,
          isDark
              ? AppColors.appleRed.withValues(alpha: 0.20)
              : const Color(0xFFFFECEB),
        ),
      AppleToastType.info => (
          CupertinoIcons.info_circle_fill,
          isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
          isDark
              ? AppColors.darkPrimary.withValues(alpha: 0.18)
              : const Color(0xFFEAF3FF),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur = GlassConfigScope.blurEnabled(context);
    final (icon, accent, iconBg) = _styleForType(isDark);
    final padding = MediaQuery.paddingOf(context);
    final isTop = widget.position == AppleToastPosition.top;

    final surfaceColor = isDark
        ? const Color(0xFF1C1C1E).withValues(alpha: useBlur ? 0.86 : 0.96)
        : Colors.white.withValues(alpha: useBlur ? 0.92 : 0.98);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.08);

    Widget pill = DecoratedBox(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accent, size: 18),
            ),
            const SizedBox(width: 11),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary(context),
                      decoration: TextDecoration.none,
                    ),
                  ),
                  if (widget.subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      widget.subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary(context),
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (widget.actionLabel != null && widget.onAction != null) ...[
              const SizedBox(width: 10),
              SpringTapScale(
                onTap: () {
                  widget.onAction?.call();
                  _close();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    widget.actionLabel!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: accent,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (useBlur) {
      pill = RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: pill,
          ),
        ),
      );
    }

    return Positioned(
      top: isTop ? padding.top + 10 : null,
      bottom: isTop ? null : padding.bottom + 94,
      left: 16,
      right: 16,
      child: Material(
        type: MaterialType.transparency,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: FadeTransition(
              opacity: _opacity,
              child: SlideTransition(
                position: _slide,
                child: Dismissible(
                  key: const ValueKey('apple_toast_dismissible'),
                  direction:
                      isTop ? DismissDirection.up : DismissDirection.down,
                  onDismissed: (_) {
                    _autoTimer?.cancel();
                    widget.onDismissed();
                  },
                  child: GestureDetector(
                    onTap: _close,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.42 : 0.12,
                            ),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: pill,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
