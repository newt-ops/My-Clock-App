import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import 'apple_animations.dart';
import 'glass_card.dart';

enum AppleDialogTone { standard, warning, danger }

class AppleDialog {
  AppleDialog._();

  static Future<bool> confirmDelete(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Delete',
    String cancelLabel = 'Cancel',
  }) {
    return confirm(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      tone: AppleDialogTone.danger,
      icon: CupertinoIcons.trash_fill,
    );
  }

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    AppleDialogTone tone = AppleDialogTone.standard,
    IconData? icon,
    bool barrierDismissible = true,
  }) async {
    final result = await show<bool>(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      tone: tone,
      icon: icon,
      barrierDismissible: barrierDismissible,
      onConfirm: () => true,
      onCancel: () => false,
    );
    return result ?? false;
  }

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    String? cancelLabel,
    AppleDialogTone tone = AppleDialogTone.standard,
    IconData? icon,
    Widget? body,
    bool barrierDismissible = true,
    required T Function() onConfirm,
    T Function()? onCancel,
  }) {
    if (tone == AppleDialogTone.danger) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }

    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: title,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, _, _) => _AppleDialogView<T>(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        tone: tone,
        icon: icon,
        body: body,
        onConfirm: onConfirm,
        onCancel: onCancel,
      ),
      transitionBuilder: (_, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

class _AppleDialogView<T> extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final String? cancelLabel;
  final AppleDialogTone tone;
  final IconData? icon;
  final Widget? body;
  final T Function() onConfirm;
  final T Function()? onCancel;

  const _AppleDialogView({
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.cancelLabel,
    required this.tone,
    this.icon,
    this.body,
    required this.onConfirm,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final (resolvedIcon, accentColor, iconBg, confirmTextColor) = switch (tone) {
      AppleDialogTone.danger => (
          icon ?? CupertinoIcons.exclamationmark_triangle_fill,
          AppColors.appleRed,
          isDark
              ? AppColors.appleRed.withValues(alpha: 0.20)
              : const Color(0xFFFFECEB),
          Colors.white,
        ),
      AppleDialogTone.warning => (
          icon ?? CupertinoIcons.exclamationmark_circle_fill,
          AppColors.activeOrange,
          isDark
              ? AppColors.activeOrange.withValues(alpha: 0.20)
              : AppColors.lightAmberSurface,
          const Color(0xFF111113),
        ),
      AppleDialogTone.standard => (
          icon ?? CupertinoIcons.info_circle_fill,
          AppColors.primary(context),
          AppColors.primary(context).withValues(alpha: 0.14),
          Colors.white,
        ),
    };

    return Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle(
        style: TextStyle(
          color: AppColors.textPrimary(context),
          fontSize: 16,
          decoration: TextDecoration.none,
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: GlassCard(
                  blur: 20,
                  borderRadius: BorderRadius.circular(28),
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: iconBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          resolvedIcon,
                          color: tone == AppleDialogTone.warning && !isDark
                              ? AppColors.lightAmberIcon
                              : accentColor,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.35,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.42,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                      if (body != null) ...[
                        const SizedBox(height: 14),
                        body!,
                      ],
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          if (cancelLabel != null) ...[
                            Expanded(
                              child: SpringTapScale(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  Navigator.of(context).pop(onCancel?.call());
                                },
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.10)
                                        : Colors.black.withValues(alpha: 0.06),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Center(
                                    child: Text(
                                      cancelLabel!,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary(context),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: SpringTapScale(
                              onTap: () {
                                if (tone == AppleDialogTone.danger) {
                                  HapticFeedback.heavyImpact();
                                } else {
                                  HapticFeedback.mediumImpact();
                                }
                                Navigator.of(context).pop(onConfirm());
                              },
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Center(
                                  child: Text(
                                    confirmLabel,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: confirmTextColor,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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
