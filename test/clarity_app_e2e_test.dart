import 'dart:io';

import 'package:clarity/main.dart';
import 'package:clarity/services/clarity_store.dart';
import 'package:clarity/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clarity_store_test.dart';

void main() {
  late String seedJson;

  setUpAll(() {
    seedJson = File('assets/seed/clarity_seed.json').readAsStringSync();
  });

  Future<void> advance(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<({ClarityStore store, FakeNotificationBackend notif})> buildTestApp(
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final notifBackend = FakeNotificationBackend();
    final store = ClarityStore(
      prefs: prefs,
      notifications: ClarityNotificationService(backend: notifBackend),
      nowProvider: () => DateTime(2026, 11, 29, 10, 0),
    );
    await store.init(seedJsonOverride: seedJson);

    await tester.pumpWidget(ClarityApp(store: store));
    await advance(tester);
    return (store: store, notif: notifBackend);
  }

  testWidgets(
      'Full End-to-End Flow: Today -> Pomodoro -> EOD Review -> Learn Lesson 2 -> Plan & Notifications',
      (WidgetTester tester) async {
    final env = await buildTestApp(tester);
    final store = env.store;
    final notif = env.notif;

    // 1. TODAY TAB: Big One Thing, Streak Flame, XP/Gasha tier
    expect(find.text('Today'), findsWidgets);
    expect(
        find.text('Start Deep Study Lesson 2 (files and folders)'), findsWidgets);
    expect(find.text('20 XP · Gasha'), findsWidgets);

    // Check off One Thing & verify sync
    await tester.tap(find.byKey(const Key('one_thing_checkbox')));
    await advance(tester);
    expect(store.oneThing.completed, true);

    // Reopen One Thing so we can focus on it
    await tester.tap(find.byKey(const Key('one_thing_checkbox')));
    await advance(tester);
    expect(store.oneThing.completed, false);

    // 2. POMODORO FOCUS MODE: Start & Finish block -> transitions to Break Reminder
    await tester.tap(find.byKey(const Key('btn_focus_one_thing')));
    await advance(tester);
    expect(find.byKey(const Key('pomodoro_time_text')), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pomodoro_start_pause_btn')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('pomodoro_finish_btn')));
    await advance(tester);
    expect(store.todayPomodoros, 1);
    expect(store.todayFocusMinutes, 25);
    expect(find.textContaining('Focus block complete!'), findsWidgets);

    // Dismiss Pomodoro sheet
    await tester.tapAt(const Offset(10, 10));
    await advance(tester);

    // 3. LOCAL NOTIFICATIONS SHEET: Test Now & Fire in 5s
    await tester.tap(find.byKey(const Key('btn_open_reminders')).first);
    await advance(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('btn_test_notif_now')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('btn_test_notif_now')));
    await advance(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('btn_test_notif_5s')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('btn_test_notif_5s')));
    await advance(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('btn_save_reminders')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('btn_save_reminders')));
    await advance(tester);

    expect(notif.shownNow, isNotEmpty);
    expect(
        notif.scheduled.containsKey(ClarityNotificationService.idTestScheduled),
        true);

    // 4. END-OF-DAY REVIEW: Log check-in
    await tester.scrollUntilVisible(
      find.byKey(const Key('btn_open_eod_review')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('btn_open_eod_review')));
    await advance(tester);
    await tester.tap(find.byKey(const Key('btn_open_eod_review')));
    await advance(tester);

    await tester.enterText(
      find.byKey(const Key('eod_what_did_input')),
      'Finished Lesson 2 and focused 25m',
    );
    await tester.enterText(
      find.byKey(const Key('eod_how_feel_input')),
      'Steady and clear',
    );
    await tester.tap(find.byKey(const Key('eod_save_btn')));
    await advance(tester);
    expect(store.checkins.first.whatIDid, 'Finished Lesson 2 and focused 25m');

    // 5. LEARN TAB: Winding map + Complete Lesson 2 + Quick Check -> +20 XP
    await tester.tap(find.byKey(const Key('tab_Learn')));
    await advance(tester);

    expect(find.byKey(const Key('lesson_node_1')), findsOneWidget);
    expect(find.byKey(const Key('lesson_node_2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_continue_active_lesson')));
    await advance(tester);

    expect(find.text('Files, folders, and where code lives'), findsWidgets);

    final lessonScrollable = find.descendant(
      of: find.byKey(const Key('lesson_detail_list')),
      matching: find.byType(Scrollable),
    ).first;

    // Scroll to Quick Check and answer all 3 correctly (correct indices: 1, 0, 1)
    for (final keyStr in ['qc_0_opt_1', 'qc_1_opt_0', 'qc_2_opt_1']) {
      final finder = find.byKey(Key(keyStr));
      await tester.scrollUntilVisible(finder, 250, scrollable: lessonScrollable);
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await tester.pump();
    }

    final completeBtn = find.byKey(const Key('btn_complete_lesson_check'));
    await tester.scrollUntilVisible(completeBtn, 250, scrollable: lessonScrollable);
    await tester.ensureVisible(completeBtn);
    await tester.pump();
    await tester.tap(completeBtn);
    await advance(tester);

    expect(find.text('+20 XP Earned!'), findsOneWidget);
    await tester.tap(find.text('Back to Path'));
    await advance(tester);

    expect(store.progress.xpCurrent, 40);
    expect(store.progress.streakCurrent, 2);

    // 6. PLAN TAB: 7 Clarity Lanes, Schedule, and Summary
    await tester.tap(find.byKey(const Key('tab_Plan')));
    await advance(tester);

    expect(find.byKey(const Key('lane_card_faith')), findsOneWidget);
    expect(find.byKey(const Key('lane_card_body')), findsOneWidget);

    await tester.tap(find.text('Schedule'));
    await advance(tester);
    expect(find.byKey(const Key('btn_schedule_open_pomodoro')), findsOneWidget);

    await tester.tap(find.text('Summary'));
    await advance(tester);
    expect(find.textContaining("NEXT WEEK'S FOCUS"), findsOneWidget);
  });

  testWidgets('Lane detail, Body Habit Grid, One Thing Picker & Add Block render cleanly at 390px',
      (WidgetTester tester) async {
    final env = await buildTestApp(tester);
    final store = env.store;

    // One Thing Picker sheet
    await tester.tap(find.byKey(const Key('btn_change_one_thing')));
    await advance(tester);
    expect(find.text('Pick One Thing Today'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await advance(tester);

    // Body Lane Detail + Habit Grid
    await tester.tap(find.byKey(const Key('tab_Plan')));
    await advance(tester);
    await tester.tap(find.byKey(const Key('lane_card_body')));
    await advance(tester);

    expect(find.text('Weekly Habits'), findsOneWidget);
    expect(find.text('5 Small Meals'), findsOneWidget);
    final todayMealKey = Key('habit_meals_${store.todayStr}');
    await tester.ensureVisible(find.byKey(todayMealKey));
    await tester.tap(find.byKey(todayMealKey));
    await advance(tester);
    expect(store.isHabitDone('meals', store.todayStr), true);

    // Back to Plan -> Schedule -> Add Block sheet
    await tester.pageBack();
    await advance(tester);
    await tester.tap(find.text('Schedule'));
    await advance(tester);
    await tester.tap(find.byKey(const Key('btn_add_day_block')));
    await advance(tester);
    expect(find.text('Add Time Block'), findsOneWidget);
  });
}
