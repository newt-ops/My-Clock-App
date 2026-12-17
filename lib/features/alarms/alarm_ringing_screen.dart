import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/services/native_alarm_bridge.dart';
import '../../shared/widgets/apple_ui.dart';
import 'alarm_provider.dart';
import 'typing_challenge_modal.dart';

class AlarmRingingScreen extends ConsumerStatefulWidget {
  final RingingAlarmData alarm;
  final VoidCallback onDismissed;

  const AlarmRingingScreen({
    super.key,
    required this.alarm,
    required this.onDismissed,
  });

  @override
  ConsumerState<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends ConsumerState<AlarmRingingScreen> {
  late DateTime _now;
  Timer? _clockTimer;
  bool _modalOpen = false;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _openTypingChallenge() async {
    if (_modalOpen) return;
    _modalOpen = true;
    HapticFeedback.mediumImpact();
    final solved = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      barrierLabel: 'alarm_challenge',
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => TypingChallengeModal(
        phrase: widget.alarm.phrase,
        onSolved: (attempts) async {
          await ref.read(alarmsProvider.notifier).handleAlarmDismissed(
                ringing: widget.alarm,
                attempts: attempts,
              );
        },
      ),
      transitionBuilder: (_, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
        );
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
    _modalOpen = false;
    if (solved == true && mounted) {
      widget.onDismissed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('h:mm').format(_now);
    final periodStr = DateFormat('a').format(_now);
    final alarmTitle =
        widget.alarm.label.isNotEmpty ? widget.alarm.label : 'Alarm';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 26, 26, 30),
            child: Column(
              children: [
                const SizedBox(height: 14),
                // Minimal iOS alarm header (muted grey icon + label)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      CupertinoIcons.alarm_fill,
                      color: Color(0xFF98989F),
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        alarmTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF98989F),
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Iconic bold iOS lock-screen clock time
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        timeStr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 94,
                          height: 1.02,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -2.0,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        periodStr,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const Text(
                  'No snooze • Type wake-up phrase to stop',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF7C7C82),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                // Full-capsule iOS Stop pill
                SpringTapScale(
                  onTap: _openTypingChallenge,
                  pressedScale: 0.97,
                  child: Container(
                    width: double.infinity,
                    height: 78,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFB9B2B),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                        width: 0.8,
                      ),
                    ),
                    child: const Text(
                      'Stop',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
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
  }
}
