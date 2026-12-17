import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_clock/core/services/native_alarm_bridge.dart';
import 'package:my_clock/core/theme/app_theme.dart';
import 'package:my_clock/features/alarms/alarm_editor_sheet.dart';
import 'package:my_clock/features/alarms/alarm_model.dart';
import 'package:my_clock/features/alarms/alarm_provider.dart';
import 'package:my_clock/features/alarms/alarm_ringing_screen.dart';
import 'package:my_clock/features/alarms/alarms_screen.dart';
import 'package:my_clock/features/alarms/typing_challenge_modal.dart';
import 'package:my_clock/features/settings/settings_provider.dart';
import 'package:my_clock/features/settings/settings_sheet.dart';
import 'package:my_clock/features/timer/timer_preset_model.dart';
import 'package:my_clock/shared/widgets/apple_ui.dart';

void main() {
  group('AlarmModel', () {
    test('formats time and repeat summaries accurately', () {
      const weekdaysAlarm = AlarmModel(
        id: 1,
        hour: 6,
        minute: 5,
        label: 'Morning',
        phrase: 'I am awake and ready',
        isEnabled: true,
        repeatDays: [1, 2, 3, 4, 5],
        toneId: 'radar',
        vibrate: true,
        fadeIn: true,
        createdAtMs: 1000,
      );

      expect(weekdaysAlarm.formattedTime, '6:05');
      expect(weekdaysAlarm.period, 'AM');
      expect(weekdaysAlarm.formattedTimeWithPeriod, '6:05 AM');
      expect(weekdaysAlarm.repeatSummary, 'Weekdays');

      final onceAlarm = weekdaysAlarm.copyWith(repeatDays: []);
      expect(onceAlarm.repeatSummary, 'Once');
    });
  });

  group('TimerPresetModel', () {
    test('formats durations cleanly', () {
      const p1 = TimerPresetModel(
        label: 'Pomodoro',
        durationSeconds: 1500,
        category: 'Study',
        colorValue: 0xFF007AFF,
        sortOrder: 0,
      );
      const p2 = TimerPresetModel(
        label: 'Deep Work',
        durationSeconds: 5400,
        category: 'Work',
        colorValue: 0xFFFF9F0A,
        sortOrder: 1,
      );
      expect(p1.formattedDuration, '25 min');
      expect(p2.formattedDuration, '1h 30m');
    });
  });

  group('TypingChallengeModal', () {
    testWidgets(
        'renders 1 PIN box per word, keeps words visible, and validates case-insensitively',
        (tester) async {
      var solvedAttempts = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: CupertinoButton(
                  onPressed: () {
                    showGeneralDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      barrierColor: Colors.transparent,
                      pageBuilder: (_, _, _) => TypingChallengeModal(
                        phrase: 'Wake Up Now',
                        onSolved: (attempts) async {
                          solvedAttempts = attempts;
                        },
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pump(const Duration(milliseconds: 300));

      // 1 field per word & target words stay visible
      final fields = find.byType(CupertinoTextField);
      expect(fields, findsNWidgets(3));
      expect(find.text('Wake'), findsOneWidget);
      expect(find.text('Up'), findsOneWidget);
      expect(find.text('Now'), findsOneWidget);

      // Entering mismatched word keeps Stop Alarm disabled / counts failed try
      await tester.enterText(fields.at(0), 'wrong');
      await tester.pump();
      expect(find.text('Wake'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump(const Duration(milliseconds: 500));

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 500));
      expect(solvedAttempts, 0);

      // Entering all 3 words (case-insensitive) keeps hints visible and solves
      await tester.enterText(fields.at(0), 'wake');
      await tester.pump();
      expect(find.text('Wake'), findsAtLeastNWidgets(1));
      await tester.enterText(fields.at(1), 'up');
      await tester.pump();
      await tester.enterText(fields.at(2), 'now');
      await tester.pump();
      await tester.ensureVisible(find.text('Stop Alarm'));
      await tester.tap(find.text('Stop Alarm'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(solvedAttempts, greaterThanOrEqualTo(1));
    });
  });

  group('Reusable Apple UI components', () {
    testWidgets('FloatingTabBar switches tabs on tap and renders glass card',
        (tester) async {
      var selectedTab = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const GlassCard(
                  child: Text('Glass Content'),
                ),
                const SizedBox(height: 12),
                FloatingTabBar(
                  currentIndex: selectedTab,
                  items: const [
                    TabItem(
                      icon: CupertinoIcons.alarm,
                      label: 'Alarms',
                    ),
                    TabItem(
                      icon: CupertinoIcons.timer,
                      label: 'Timer',
                    ),
                    TabItem(
                      icon: CupertinoIcons.chart_bar,
                      label: 'Analytics',
                    ),
                  ],
                  onChanged: (idx) => selectedTab = idx,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Glass Content'), findsOneWidget);
      await tester.tap(find.text('Timer'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(selectedTab, 1);

      // Verify hold-to-scrub moves to Analytics (index 2)
      final barBox = tester.getRect(find.byType(FloatingTabBar));
      final gesture = await tester.startGesture(
        Offset(barBox.left + barBox.width * 0.5, barBox.center.dy),
      );
      await tester.pump(const Duration(milliseconds: 260));
      await gesture.moveTo(
        Offset(barBox.left + barBox.width * 0.85, barBox.center.dy),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 350));
      expect(selectedTab, 2);
    });
  });

  group('AlarmsScreen layout & theme adaptation', () {
    Future<void> pumpAlarmsForSize(
      WidgetTester tester, {
      required Size size,
      required double topPadding,
      required Brightness brightness,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmsProvider.overrideWith(_FakeAlarmsNotifier.new),
            settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          ],
          child: MediaQuery(
            data: MediaQueryData(
              size: size,
              padding: EdgeInsets.only(top: topPadding, bottom: 24),
              platformBrightness: brightness,
            ),
            child: MaterialApp(
              theme: AppTheme.materialTheme(brightness),
              home: Scaffold(
                body: AlarmsScreen(
                  onOpenSettings: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets(
      'header has no status-bar clipping or button overlap on narrow light screen',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await pumpAlarmsForSize(
          tester,
          size: const Size(360, 780),
          topPadding: 32,
          brightness: Brightness.light,
        );

        final titleRect = tester.getRect(find.text('Alarms').first);
        final gearRect = tester.getRect(find.byIcon(CupertinoIcons.gear_alt));
        final themeRect =
            tester.getRect(find.byIcon(CupertinoIcons.sun_max_fill));
        final newRect = tester.getRect(find.text('New'));

        expect(titleRect.top, greaterThanOrEqualTo(32));
        expect(gearRect.overlaps(titleRect), isFalse);
        expect(themeRect.overlaps(titleRect), isFalse);
        expect(themeRect.overlaps(gearRect), isFalse);
        expect(newRect.overlaps(titleRect), isFalse);
        expect(find.text('No Alarms'), findsOneWidget);
        expect(find.text('Add Alarm'), findsOneWidget);
      },
    );

    testWidgets(
      'header and empty card render cleanly on tall dark screen',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await pumpAlarmsForSize(
          tester,
          size: const Size(412, 915),
          topPadding: 48,
          brightness: Brightness.dark,
        );

        final titleRect = tester.getRect(find.text('Alarms').first);
        final gearRect = tester.getRect(find.byIcon(CupertinoIcons.gear_alt));

        expect(titleRect.top, greaterThanOrEqualTo(48));
        expect(gearRect.overlaps(titleRect), isFalse);
        expect(find.text('No Alarms'), findsOneWidget);
        expect(find.text('Add Alarm'), findsOneWidget);
      },
    );
  });

  group('AppleToast & AppleDialog', () {
    testWidgets('AppleToast renders and dismisses cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: CupertinoButton(
                  onPressed: () {
                    AppleToast.show(
                      context,
                      message: 'Alarm saved',
                      subtitle: '07:00 • Weekdays',
                      type: AppleToastType.success,
                      duration: const Duration(milliseconds: 800),
                    );
                  },
                  child: const Text('Show Toast'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Toast'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 360));

      expect(find.text('Alarm saved'), findsOneWidget);
      expect(find.text('07:00 • Weekdays'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Alarm saved'), findsNothing);
    });

    testWidgets('AppleDialog.confirmDelete returns false on Cancel and true on Delete',
        (tester) async {
      bool? lastResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: CupertinoButton(
                  onPressed: () async {
                    lastResult = await AppleDialog.confirmDelete(
                      context,
                      title: 'Delete Alarm?',
                      message: 'This action cannot be undone.',
                    );
                  },
                  child: const Text('Ask Delete'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Ask Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Delete Alarm?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(lastResult, isFalse);

      await tester.tap(find.text('Ask Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(lastResult, isTrue);
    });
  });

  group('AlarmRingingScreen iOS layout', () {
    testWidgets('renders iOS black ringing screen with Stop pill and opens challenge',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AlarmRingingScreen(
              alarm: const RingingAlarmData(
                id: -999,
                hour: 6,
                minute: 55,
                label: 'Alarm',
                phrase: 'I am awake now',
                toneId: 'radar',
                vibrate: false,
                fadeIn: false,
                isOneShot: true,
                scheduledAtMs: 0,
              ),
              onDismissed: () {},
            ),
          ),
        ),
      );

      expect(find.text('Alarm'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
      expect(find.text('Snooze'), findsNothing);

      await tester.tap(find.text('Stop'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Type Phrase'), findsOneWidget);
      expect(find.text('I'), findsOneWidget);
      expect(find.text('am'), findsOneWidget);
      expect(find.text('awake'), findsOneWidget);
      expect(find.text('now'), findsOneWidget);
    });
  });

  group('AlarmEditorSheet minimalist layout', () {
    testWidgets('renders clean grouped controls and enforces 8-char phrase',
        (tester) async {
      AlarmModel? savedAlarm;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AlarmEditorSheet(
              defaultPhrase: 'I am awake and ready',
              onSave: (alarm) async {
                savedAlarm = alarm;
              },
            ),
          ),
        ),
      );

      expect(find.text('Add Alarm'), findsOneWidget);
      expect(find.text('Sound'), findsOneWidget);
      expect(find.text('Radar'), findsOneWidget);
      expect(find.text('Fade-In'), findsOneWidget);
      expect(find.text('Vibrate'), findsOneWidget);

      // Too short phrase prevents saving
      await tester.enterText(
        find.widgetWithText(CupertinoTextField, 'I am awake and ready'),
        'short',
      );
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(savedAlarm, isNull);

      // Cycle sample phrase via icon restores valid 8+ char phrase
      await tester.ensureVisible(find.byIcon(CupertinoIcons.sparkles));
      await tester.tap(find.byIcon(CupertinoIcons.sparkles));
      await tester.pump();
      expect(find.text('Rise and stay focused'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(savedAlarm, isNotNull);
    });
  });

  group('Minimalist Settings & Alarm countdown', () {
    test('formatAlarmCountdown produces Samsung-style remaining time string', () {
      final now = DateTime.now();
      final twoHoursAhead = now.add(const Duration(hours: 2, minutes: 15));
      final alarm = AlarmModel(
        id: 1,
        hour: twoHoursAhead.hour,
        minute: twoHoursAhead.minute,
        label: 'Focus',
        phrase: 'I am awake and ready',
        isEnabled: true,
        repeatDays: const [],
        toneId: 'radar',
        vibrate: true,
        fadeIn: true,
        createdAtMs: 0,
      );

      final text = NativeAlarmBridge.instance.formatAlarmCountdown(alarm);
      expect(text, startsWith('Alarm in '));
      expect(text, anyOf(contains('hour'), contains('minute')));
    });

    testWidgets('SettingsSheet renders minimalist rows without verbose subtitles',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SettingsSheet(onTestChallenge: (_) {}),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Glass Blur'), findsOneWidget);
      expect(find.text('Focus Goal'), findsOneWidget);
      expect(find.text('Default Phrase'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Test Challenge'), findsOneWidget);
      expect(find.text('Ready'), findsNothing);
    });
  });
}

class _FakeAlarmsNotifier extends AlarmsNotifier {
  @override
  Future<List<AlarmModel>> build() async => const [];
}

class _FakeSettingsNotifier extends SettingsNotifier {
  @override
  Future<AppSettingsState> build() async => const AppSettingsState(
        permissions: NativePermissionStatus(
          hasNotifications: true,
          canScheduleExactAlarms: true,
          canDrawOverlays: true,
          canUseFullScreenIntent: true,
          ignoringBatteryOptimizations: true,
        ),
      );
}
