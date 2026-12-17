import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/tab_item.dart';

class FloatingTabBar extends StatefulWidget {
  final int currentIndex;
  final List<TabItem> items;
  final ValueChanged<int> onChanged;
  final double height;
  final bool enableBlur;

  const FloatingTabBar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onChanged,
    this.height = 64,
    this.enableBlur = true,
  });

  @override
  State<FloatingTabBar> createState() => _FloatingTabBarState();
}

class _FloatingTabBarState extends State<FloatingTabBar>
    with SingleTickerProviderStateMixin {
  static const _holdDelay = Duration(milliseconds: 220);
  static const _moveSlop = 8.0;

  // Pointer state — plain fields, never setState during move.
  bool _scrubbing = false;
  int _hoverIndex = 0;
  Timer? _holdTimer;
  Offset? _pointerStart;
  bool _moved = false;
  int _lastHapticMs = 0;

  // Isolated rebuild channels.
  late final ValueNotifier<Rect> _indicatorRect;
  late final ValueNotifier<int> _activeIndex;
  late final ValueNotifier<bool> _scrubbingNotifier;
  late final AnimationController _indicatorController;

  Rect _animFrom = Rect.zero;
  Rect _animTo = Rect.zero;

  double _barWidth = 0;
  double _tabWidth = 0;

  @override
  void initState() {
    super.initState();
    _activeIndex = ValueNotifier(widget.currentIndex);
    _indicatorRect = ValueNotifier(Rect.zero);
    _scrubbingNotifier = ValueNotifier(false);
    _indicatorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    )..addListener(() {
        final t = Curves.easeOutBack.transform(_indicatorController.value);
        _indicatorRect.value = Rect.lerp(_animFrom, _animTo, t)!;
      });
  }

  @override
  void didUpdateWidget(covariant FloatingTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex && !_scrubbing) {
      _activeIndex.value = widget.currentIndex;
      _moveIndicatorToRest(widget.currentIndex, animate: true);
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _indicatorController.dispose();
    _indicatorRect.dispose();
    _activeIndex.dispose();
    _scrubbingNotifier.dispose();
    super.dispose();
  }

  Rect _restRect(int index) => Rect.fromLTWH(
        index * _tabWidth + 4,
        4,
        _tabWidth - 8,
        widget.height - 8,
      );

  void _moveIndicatorToRest(int index, {required bool animate}) {
    if (_tabWidth == 0) return;
    final target = _restRect(index);
    if (!animate || _indicatorRect.value.isEmpty) {
      _indicatorController.stop();
      _indicatorRect.value = target;
      return;
    }
    _animFrom = _indicatorRect.value;
    _animTo = target;
    _indicatorController.forward(from: 0);
  }

  int _indexAtX(double localX) {
    if (_tabWidth == 0) return 0;
    return (localX / _tabWidth).floor().clamp(0, widget.items.length - 1);
  }

  void _onPointerDown(PointerDownEvent e) {
    _pointerStart = e.position;
    _moved = false;
    final index = _indexAtX(e.localPosition.dx);
    _holdTimer?.cancel();
    _holdTimer = Timer(_holdDelay, () {
      if (!mounted) return;
      _activateScrub(index, e.localPosition.dx);
    });
  }

  void _activateScrub(int index, double pointerX) {
    if (_tabWidth == 0) return;
    final baseWidth = _tabWidth - 8;
    final x = pointerX.clamp(baseWidth / 2, _barWidth - baseWidth / 2);

    unawaited(HapticFeedback.mediumImpact());
    _scrubbing = true;
    _scrubbingNotifier.value = true;
    _hoverIndex = index;
    _activeIndex.value = index;
    _indicatorController.stop();
    _indicatorRect.value = Rect.fromLTWH(
      (x - baseWidth / 2 - 9).clamp(2.0, _barWidth - (baseWidth + 18) - 2.0),
      4,
      baseWidth + 18,
      widget.height - 8,
    );
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (_pointerStart == null || _tabWidth == 0) return;

    if (_scrubbing) {
      final baseWidth = _tabWidth - 8;
      final stretchedWidth = baseWidth + 18;
      final x = e.localPosition.dx.clamp(
        stretchedWidth / 2 + 2,
        _barWidth - stretchedWidth / 2 - 2,
      );
      final newHover = _indexAtX(e.localPosition.dx);

      if (newHover != _hoverIndex) {
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        if (nowMs - _lastHapticMs >= 60) {
          _lastHapticMs = nowMs;
          unawaited(HapticFeedback.selectionClick());
        }
        _hoverIndex = newHover;
        _activeIndex.value = newHover;
      }

      _indicatorRect.value = Rect.fromLTWH(
        x - stretchedWidth / 2,
        4,
        stretchedWidth,
        widget.height - 8,
      );
    } else {
      final delta = e.position - _pointerStart!;
      if (delta.distance > _moveSlop) {
        _moved = true;
        _holdTimer?.cancel();
      }
    }
  }

  void _onPointerUp(PointerUpEvent e) {
    _holdTimer?.cancel();

    if (_scrubbing) {
      final target = _hoverIndex;
      _scrubbing = false;
      _scrubbingNotifier.value = false;
      _moveIndicatorToRest(target, animate: true);
      if (target != widget.currentIndex) widget.onChanged(target);
    } else if (!_moved) {
      final index = _indexAtX(e.localPosition.dx);
      if (index != widget.currentIndex) {
        unawaited(HapticFeedback.selectionClick());
        _activeIndex.value = index;
        _moveIndicatorToRest(index, animate: true);
        widget.onChanged(index);
      }
    }

    _pointerStart = null;
    _moved = false;
  }

  void _onPointerCancel() {
    _holdTimer?.cancel();
    if (_scrubbing) {
      _scrubbing = false;
      _scrubbingNotifier.value = false;
      _moveIndicatorToRest(_hoverIndex, animate: true);
    }
    _pointerStart = null;
    _moved = false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = widget.items.length;
    final useBlur = widget.enableBlur && !MediaQuery.of(context).disableAnimations;

    return LayoutBuilder(
      builder: (context, constraints) {
        final oldTabWidth = _tabWidth;
        _barWidth = constraints.maxWidth;
        _tabWidth = _barWidth / count;

        if (_tabWidth != oldTabWidth && _tabWidth > 0 && !_scrubbing) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _scrubbing) return;
            _moveIndicatorToRest(_activeIndex.value, animate: false);
          });
        }

        final barRadius = widget.height / 2;

        final stackContent = Stack(
          children: [
            ValueListenableBuilder<Rect>(
              valueListenable: _indicatorRect,
              builder: (context, rect, _) {
                if (rect.isEmpty) return const SizedBox.shrink();
                return Positioned(
                  left: rect.left,
                  top: rect.top,
                  width: rect.width,
                  height: rect.height,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _scrubbingNotifier,
                    builder: (context, scrubbing, child) {
                      return AnimatedScale(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        scale: scrubbing ? 1.07 : 1.0,
                        child: child,
                      );
                    },
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.18)
                            : Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(barRadius),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : Colors.black.withValues(alpha: 0.06),
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.10 : 0.08,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            Row(
              children: List.generate(count, (i) {
                return Expanded(
                  child: _TabButton(
                    item: widget.items[i],
                    index: i,
                    activeIndex: _activeIndex,
                    dark: isDark,
                  ),
                );
              }),
            ),
          ],
        );

        return RepaintBoundary(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: _onPointerUp,
            onPointerCancel: (_) => _onPointerCancel(),
            child: Container(
              height: widget.height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(barRadius),
                color: useBlur
                    ? (isDark
                        ? const Color(0xFF1C1C1E).withValues(alpha: 0.78)
                        : Colors.white.withValues(alpha: 0.76))
                    : (isDark
                        ? const Color(0xFF1C1C1E).withValues(alpha: 0.94)
                        : Colors.white.withValues(alpha: 0.96)),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.black.withValues(alpha: 0.08),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.10),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(barRadius),
                child: useBlur
                    ? BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: stackContent,
                      )
                    : stackContent,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TabButton extends StatelessWidget {
  final TabItem item;
  final int index;
  final ValueNotifier<int> activeIndex;
  final bool dark;

  const _TabButton({
    required this.item,
    required this.index,
    required this.activeIndex,
    required this.dark,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: activeIndex,
      builder: (context, activeIdx, _) {
        final active = activeIdx == index;
        final color = active
            ? (dark ? Colors.white : const Color(0xFF1C1C1E))
            : (dark
                ? Colors.white.withValues(alpha: 0.58)
                : Colors.black.withValues(alpha: 0.52));

        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: AnimatedScale(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              scale: active ? 1.0 : 0.92,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    active ? item.activeIcon : item.icon,
                    color: color,
                    size: 22,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: 10.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
