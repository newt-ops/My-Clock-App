import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/services/native_alarm_bridge.dart';
import 'core/theme/app_theme.dart';
import 'features/alarms/alarm_provider.dart';
import 'features/alarms/alarm_ringing_screen.dart';
import 'features/alarms/alarms_screen.dart';
import 'features/analytics/analytics_screen.dart';
import 'features/settings/settings_provider.dart';
import 'features/settings/settings_sheet.dart';
import 'features/timer/timer_provider.dart';
import 'features/timer/timer_screen.dart';
import 'shared/widgets/apple_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NativeAlarmBridge.instance.initTimezone();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  final initialRingingAlarm =
      await NativeAlarmBridge.instance.getActiveRingingAlarm();
  runApp(
    ProviderScope(
      child: MyClockApp(initialRingingAlarm: initialRingingAlarm),
    ),
  );
}

class MyClockApp extends ConsumerWidget {
  final RingingAlarmData? initialRingingAlarm;

  const MyClockApp({super.key, this.initialRingingAlarm});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final themeMode = settingsAsync.value?.themeMode ?? ThemeMode.system;
    final enableBlur = settingsAsync.value?.enableBlur ?? true;

    return MaterialApp(
      title: 'My Clock',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _AppleScrollBehavior(),
      themeMode: themeMode,
      theme: AppTheme.materialTheme(Brightness.light),
      darkTheme: AppTheme.materialTheme(Brightness.dark),
      builder: (context, child) {
        final platformBrightness = MediaQuery.platformBrightnessOf(context);
        final effectiveBrightness = switch (themeMode) {
          ThemeMode.light => Brightness.light,
          ThemeMode.dark => Brightness.dark,
          ThemeMode.system => platformBrightness,
        };
        final isDark = effectiveBrightness == Brightness.dark;
        final cupertino = AppTheme.cupertinoTheme(effectiveBrightness);

        final overlayStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: effectiveBrightness,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: GlassConfigScope(
            enableBlur: enableBlur,
            child: CupertinoTheme(
              data: cupertino,
              child: Material(
                type: MaterialType.transparency,
                child: DefaultTextStyle(
                  style: cupertino.textTheme.textStyle.copyWith(
                    decoration: TextDecoration.none,
                  ),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        );
      },
      home: HomeShell(initialRingingAlarm: initialRingingAlarm),
    );
  }
}

class HomeShell extends ConsumerStatefulWidget {
  final RingingAlarmData? initialRingingAlarm;

  const HomeShell({super.key, this.initialRingingAlarm});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell>
    with WidgetsBindingObserver {
  StreamSubscription<Map<String, dynamic>>? _eventSub;
  RingingAlarmData? _ringingAlarm;
  bool _permissionPrompted = false;

  @override
  void initState() {
    super.initState();
    _ringingAlarm = widget.initialRingingAlarm;
    WidgetsBinding.instance.addObserver(this);
    _setupNativeListeners();
    _checkActiveAlarmOnStart();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _requestNotificationsAfterFirstFrame();
      });
    });
  }

  void _setupNativeListeners() {
    _eventSub = NativeAlarmBridge.instance.eventsStream.listen((event) {
      final type = event['type'] as String?;
      if (type == 'alarm_ringing') {
        final rawAlarm = event['alarm'];
        if (rawAlarm is Map && mounted) {
          setState(() {
            _ringingAlarm = RingingAlarmData.fromMap(rawAlarm);
          });
        }
      } else if (type == 'alarm_stopped') {
        if (mounted && _ringingAlarm != null && _ringingAlarm!.id > 0) {
          setState(() => _ringingAlarm = null);
        }
      } else if (type == 'timer_finished') {
        ref.read(activeTimerProvider.notifier).handleNativeTimerFinished();
      }
    });
  }

  Future<void> _checkActiveAlarmOnStart() async {
    final active = await NativeAlarmBridge.instance.getActiveRingingAlarm();
    if (active != null && mounted && _ringingAlarm?.id != active.id) {
      setState(() => _ringingAlarm = active);
    }
  }

  Future<void> _requestNotificationsAfterFirstFrame() async {
    if (_permissionPrompted) return;
    _permissionPrompted = true;
    final perms = await NativeAlarmBridge.instance.getPermissionStatus();
    if (!perms.hasNotifications) {
      await NativeAlarmBridge.instance.requestNotificationPermission();
      if (mounted) {
        await ref.read(settingsProvider.notifier).refreshPermissions();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _handleAppResumed();
    }
  }

  Future<void> _handleAppResumed() async {
    await NativeAlarmBridge.instance.refreshLocalTimezone();
    await ref.read(alarmsProvider.notifier).resyncAll();
    await ref.read(activeTimerProvider.notifier).reconcileOnResume();
    await ref.read(settingsProvider.notifier).refreshPermissions();

    final active = await NativeAlarmBridge.instance.getActiveRingingAlarm();
    if (mounted && active != null) {
      setState(() => _ringingAlarm = active);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _eventSub?.cancel();
    super.dispose();
  }

  void _openSettings() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => SettingsSheet(
        onTestChallenge: (previewAlarm) {
          setState(() => _ringingAlarm = previewAlarm);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enableBlur = ref.watch(settingsProvider).value?.enableBlur ?? true;

    return Stack(
      children: [
        FloatingTabScaffold(
          enableBlur: enableBlur,
          items: const [
            TabItem(
              icon: CupertinoIcons.alarm,
              activeIcon: CupertinoIcons.alarm_fill,
              label: 'Alarms',
            ),
            TabItem(
              icon: CupertinoIcons.timer,
              activeIcon: CupertinoIcons.timer_fill,
              label: 'Timer',
            ),
            TabItem(
              icon: CupertinoIcons.chart_bar,
              activeIcon: CupertinoIcons.chart_bar_fill,
              label: 'Analytics',
            ),
          ],
          pages: [
            AlarmsScreen(
              onOpenSettings: _openSettings,
            ),
            const TimerScreen(),
            AnalyticsScreen(onOpenSettings: _openSettings),
          ],
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
              child: child,
            ),
          ),
          child: _ringingAlarm != null
              ? AlarmRingingScreen(
                  key: ValueKey('ringing_${_ringingAlarm!.id}'),
                  alarm: _ringingAlarm!,
                  onDismissed: () {
                    setState(() => _ringingAlarm = null);
                  },
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _AppleScrollBehavior extends ScrollBehavior {
  const _AppleScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;
}
