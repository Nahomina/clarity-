import 'dart:io';

import 'package:clarity/models/clarity_models.dart';
import 'package:clarity/services/clarity_store.dart';
import 'package:clarity/services/notification_service.dart';
import 'package:clarity/services/pomodoro_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeNotificationBackend implements ClarityNotificationBackend {
  bool initialized = false;
  bool permissionGranted = true;
  final Map<int, ({String title, String body, String type, int? weekday, int? hour, int? minute, int? seconds})>
      scheduled = {};
  final List<({int id, String title, String body})> shownNow = [];

  @override
  Future<void> initialize() async => initialized = true;

  @override
  Future<bool> requestPermissions() async => permissionGranted;

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);

  @override
  Future<void> cancelAll() async => scheduled.clear();

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    shownNow.add((id: id, title: title, body: body));
  }

  @override
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    scheduled[id] = (
      title: title,
      body: body,
      type: 'daily',
      weekday: null,
      hour: hour,
      minute: minute,
      seconds: null,
    );
  }

  @override
  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required String body,
    required int weekday,
    required int hour,
    required int minute,
  }) async {
    scheduled[id] = (
      title: title,
      body: body,
      type: 'weekly',
      weekday: weekday,
      hour: hour,
      minute: minute,
      seconds: null,
    );
  }

  @override
  Future<void> scheduleOnceInSeconds({
    required int id,
    required String title,
    required String body,
    required int seconds,
  }) async {
    scheduled[id] = (
      title: title,
      body: body,
      type: 'once',
      weekday: null,
      hour: null,
      minute: null,
      seconds: seconds,
    );
  }

  @override
  Future<int> pendingCount() async => scheduled.length;
}

void main() {
  late String seedJson;

  setUpAll(() {
    seedJson = File('assets/seed/clarity_seed.json').readAsStringSync();
  });

  Future<({ClarityStore store, FakeNotificationBackend notif})> createStore({
    DateTime? now,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final backend = FakeNotificationBackend();
    final store = ClarityStore(
      prefs: prefs,
      notifications: ClarityNotificationService(backend: backend),
      nowProvider: () => now ?? DateTime(2026, 11, 29, 10, 0), // Sunday
    );
    await store.init(seedJsonOverride: seedJson);
    return (store: store, notif: backend);
  }

  test('Imports exact PC Clarity seed snapshot', () async {
    final env = await createStore();
    final store = env.store;

    expect(store.lanes.length, 7);
    expect(store.lanes.map((l) => l.id).toList(), [
      'faith',
      'body',
      'focus',
      'skill',
      'money',
      'one_global_app',
      'canada_prep',
    ]);
    expect(store.oneThing.text, 'Start Deep Study Lesson 2 (files and folders)');
    expect(store.oneThing.completed, false);
    expect(store.progress.keplerCurrent, 41);
    expect(store.progress.keplerTarget, 300);
    expect(store.progress.admobCurrent, 0.09);
    expect(store.progress.weightCurrent, 52.0);
    expect(store.progress.xpCurrent, 20);
    expect(store.progress.xpTier, 'Gasha');
    expect(store.progress.streakCurrent, 1);
    expect(store.checkins.length, 1);
    expect(store.checkins.first.whatIDid, 'i updated my app geez wordle');

    expect(store.chapters.length, 11);
    expect(store.allLessons.length, 51);
    expect(store.allLessons[0].completed, true);
    expect(store.allLessons[1].status, 'next');
    expect(store.allLessons[1].completed, false);
    expect(store.lessonAnswers['lesson_1']?['q1'], contains('program'));
  });

  test('XP tier progression follows Gasha -> Maekelay -> Kebid -> Shimagile', () {
    expect(XpTierInfo.forXp(0).name, 'Gasha');
    expect(XpTierInfo.forXp(399).name, 'Gasha');
    expect(XpTierInfo.forXp(400).name, 'Maekelay');
    expect(XpTierInfo.forXp(999).name, 'Maekelay');
    expect(XpTierInfo.forXp(1000).name, 'Kebid');
    expect(XpTierInfo.forXp(2499).name, 'Kebid');
    expect(XpTierInfo.forXp(2500).name, 'Shimagile');
  });

  test('Completing Lesson 2 awards +20 XP, increments streak, unlocks Lesson 3, syncs Skill lane', () async {
    final env = await createStore();
    final store = env.store;

    final earned = await store.completeLesson(2, passedQuickCheck: true);
    expect(earned, 20);
    expect(store.progress.xpCurrent, 40);
    expect(store.progress.streakCurrent, 2);
    expect(store.allLessons[1].completed, true);
    expect(store.allLessons[2].status, 'next');
    expect(store.oneThing.completed, true);
    final skill = store.laneById('skill')!;
    expect(
      skill.items.firstWhere((i) => i.id == 'skill-next-2').status,
      ItemStatus.done,
    );

    // Replaying Lesson 2 does not double-award XP
    final replayEarned = await store.completeLesson(2, passedQuickCheck: true);
    expect(replayEarned, 0);
    expect(store.progress.xpCurrent, 40);
  });

  test('Completing recurring weigh-in and workout spawns next scheduled items', () async {
    final env = await createStore(now: DateTime(2026, 11, 29, 9, 0)); // Sunday
    final store = env.store;

    await store.toggleLaneItem('body', 'body-next-4'); // weigh_in
    final bodyAfterWeigh = store.laneById('body')!;
    final nextWeigh = bodyAfterWeigh.nextItems.where((i) => i.recurring == 'weigh_in').toList();
    expect(nextWeigh.length, 1);
    expect(nextWeigh.first.details, contains('2026-11-30')); // Next Monday

    await store.toggleLaneItem('body', 'body-next-2'); // workout
    final bodyAfterWorkout = store.laneById('body')!;
    final nextWorkout = bodyAfterWorkout.nextItems.where((i) => i.recurring == 'workout').toList();
    expect(nextWorkout.length, 1);
    expect(nextWorkout.first.details, contains('2026-11-30')); // Monday workout
  });

  test('Habit toggling and Pomodoro session recording work and persist', () async {
    final env = await createStore();
    final store = env.store;
    final pomo = PomodoroController(store: store);

    await store.toggleHabit('meals', '2026-11-29');
    await store.toggleHabit('meals', '2026-11-28');
    await store.toggleHabit('meals', '2026-11-27');
    expect(store.habitStreak('meals'), 3);

    pomo.setFocusMinutes(25);
    await pomo.completeCurrentPhaseNow();
    expect(store.todayPomodoros, 1);
    expect(store.todayFocusMinutes, 25);
    expect(pomo.phase, PomodoroPhase.shortBreak);
    expect(pomo.lastCompletedAlert, contains('break'));
    pomo.dispose();
  });

  test('Local notification scheduling sets 09:00 One Thing, Mon 08:00 Weigh-in, MWF 17:00 Workouts, and Study Reminder', () async {
    final env = await createStore();
    final store = env.store;
    final notif = env.notif;

    await store.syncReminders();

    expect(notif.scheduled[ClarityNotificationService.idDailyOneThing]?.hour, 9);
    expect(notif.scheduled[ClarityNotificationService.idDailyOneThing]?.minute, 0);

    final weigh = notif.scheduled[ClarityNotificationService.idWeeklyWeighIn]!;
    expect(weigh.weekday, DateTime.monday);
    expect(weigh.hour, 8);
    expect(weigh.minute, 0);

    // Mon(1), Wed(3), Fri(5) => IDs 111, 113, 115
    expect(notif.scheduled[111]?.hour, 17);
    expect(notif.scheduled[113]?.hour, 17);
    expect(notif.scheduled[115]?.hour, 17);
    expect(notif.scheduled.containsKey(112), false);

    expect(notif.scheduled[ClarityNotificationService.idStudyReminder]?.hour, 20);

    await store.notifications.sendTestNow();
    expect(notif.shownNow.length, 1);

    await store.notifications.scheduleTestInFiveSeconds();
    expect(notif.scheduled[ClarityNotificationService.idTestScheduled]?.seconds, 5);

    // Verify pure-Dart next occurrence helpers
    final now = DateTime(2026, 11, 29, 12, 0); // Sunday noon
    expect(computeNextDailyOccurrence(now, 9, 0), DateTime(2026, 11, 30, 9, 0));
    expect(computeNextWeeklyOccurrence(now, DateTime.monday, 8, 0), DateTime(2026, 11, 30, 8, 0));
  });

  test('Weekly Review & Summary compute factual metrics and prioritize review priorities', () async {
    final env = await createStore();
    final store = env.store;

    expect(store.nextWeekFocus().source, contains('Furthest Behind'));
    await store.addWeeklyReview(
      whatWorked: 'Updated Ge\'ez Wordle',
      whatDidnt: 'Late nights',
      nextWeekPriorities: '1. Lesson 2. 2. Kepler Shorts. 3. Proposal 2.',
    );
    expect(store.nextWeekFocus().source, 'Weekly Review Priorities');
    expect(store.nextWeekFocus().headline, contains('Lesson 2'));
    expect(store.autoSummaryParagraph(), contains('Gasha tier'));
  });
}
