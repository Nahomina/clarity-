import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/clarity_models.dart';

class ScheduledReminderRecord {
  final int id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String? recurrence;

  const ScheduledReminderRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    this.recurrence,
  });
}

abstract class ClarityNotificationBackend {
  Future<void> initialize();
  Future<bool> requestPermissions();
  Future<void> cancel(int id);
  Future<void> cancelAll();
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  });
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  });
  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required String body,
    required int weekday, // 1=Mon .. 7=Sun
    required int hour,
    required int minute,
  });
  Future<void> scheduleOnceInSeconds({
    required int id,
    required String title,
    required String body,
    required int seconds,
  });
  Future<int> pendingCount();
}

class FlutterLocalNotificationBackend implements ClarityNotificationBackend {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const NotificationDetails _details = NotificationDetails(
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
    macOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
    android: AndroidNotificationDetails(
      'clarity_reminders',
      'Clarity Reminders',
      channelDescription: 'Daily focus, weigh-in, workout, study & Pomodoro reminders',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fallback to UTC if device timezone lookup fails (e.g. headless test).
      tz.setLocalLocation(tz.UTC);
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  @override
  Future<bool> requestPermissions() async {
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return (await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          )) ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return (await android?.requestNotificationsPermission()) ?? true;
    }
    return true;
  }

  @override
  Future<void> cancel(int id) async {
    await initialize();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    await initialize();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  @override
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    await initialize();
    final target = nextInstanceOfTime(
      tz.TZDateTime.now(tz.local),
      hour: hour,
      minute: minute,
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: target,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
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
    await initialize();
    final target = nextInstanceOfWeekdayTime(
      tz.TZDateTime.now(tz.local),
      weekday: weekday,
      hour: hour,
      minute: minute,
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: target,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  @override
  Future<void> scheduleOnceInSeconds({
    required int id,
    required String title,
    required String body,
    required int seconds,
  }) async {
    await initialize();
    final target = tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: target,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<int> pendingCount() async {
    await initialize();
    final pending = await _plugin.pendingNotificationRequests();
    return pending.length;
  }

  static tz.TZDateTime nextInstanceOfTime(
    tz.TZDateTime now, {
    required int hour,
    required int minute,
  }) {
    var scheduled =
        tz.TZDateTime(now.location, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static tz.TZDateTime nextInstanceOfWeekdayTime(
    tz.TZDateTime now, {
    required int weekday,
    required int hour,
    required int minute,
  }) {
    var scheduled = nextInstanceOfTime(now, hour: hour, minute: minute);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

/// Pure Dart next-occurrence calculator (also used in tests without timezone platform channels).
DateTime computeNextDailyOccurrence(DateTime now, int hour, int minute) {
  var next = DateTime(now.year, now.month, now.day, hour, minute);
  if (!next.isAfter(now)) {
    next = next.add(const Duration(days: 1));
  }
  return next;
}

DateTime computeNextWeeklyOccurrence(
  DateTime now,
  int weekday,
  int hour,
  int minute,
) {
  var next = computeNextDailyOccurrence(now, hour, minute);
  while (next.weekday != weekday) {
    next = next.add(const Duration(days: 1));
  }
  return next;
}

class ClarityNotificationService {
  static const int idDailyOneThing = 101;
  static const int idWeeklyWeighIn = 102;
  static const int idStudyReminder = 104;
  static const int idWorkoutBase = 110; // 110 + weekday(1..7)
  static const int idPomodoroEnd = 201;
  static const int idTestImmediate = 900;
  static const int idTestScheduled = 901;

  final ClarityNotificationBackend backend;

  ClarityNotificationService({ClarityNotificationBackend? backend})
      : backend = backend ?? FlutterLocalNotificationBackend();

  static int weekdayFromName(String name) {
    switch (name.toLowerCase()) {
      case 'monday':
        return DateTime.monday;
      case 'tuesday':
        return DateTime.tuesday;
      case 'wednesday':
        return DateTime.wednesday;
      case 'thursday':
        return DateTime.thursday;
      case 'friday':
        return DateTime.friday;
      case 'saturday':
        return DateTime.saturday;
      case 'sunday':
        return DateTime.sunday;
      default:
        return DateTime.monday;
    }
  }

  static (int, int) parseHourMinute(String hhmm, {int defaultHour = 9, int defaultMinute = 0}) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return (defaultHour, defaultMinute);
    final h = int.tryParse(parts[0]) ?? defaultHour;
    final m = int.tryParse(parts[1]) ?? defaultMinute;
    return (h.clamp(0, 23), m.clamp(0, 59));
  }

  Future<bool> requestPermissions() => backend.requestPermissions();

  Future<void> syncAllReminders({
    required ReminderSettings settings,
    required String oneThingText,
    required String nextLessonTitle,
  }) async {
    await backend.initialize();

    // Clear all recurring reminder IDs before re-scheduling cleanly.
    await backend.cancel(idDailyOneThing);
    await backend.cancel(idWeeklyWeighIn);
    await backend.cancel(idStudyReminder);
    for (int d = 1; d <= 7; d++) {
      await backend.cancel(idWorkoutBase + d);
    }

    if (settings.dailyOneThingEnabled) {
      final (h, m) = parseHourMinute(settings.dailyOneThingTime, defaultHour: 9);
      await backend.scheduleDaily(
        id: idDailyOneThing,
        title: 'Clarity — One Thing Today',
        body: oneThingText.isNotEmpty
            ? oneThingText
            : 'Pick one tangible step and finish before midnight.',
        hour: h,
        minute: m,
      );
    }

    if (settings.weeklyWeighInEnabled) {
      final (h, m) = parseHourMinute(settings.weeklyWeighInTime, defaultHour: 8);
      await backend.scheduleWeekly(
        id: idWeeklyWeighIn,
        title: 'Clarity — Morning Weigh-In',
        body: 'Track weekly progress toward 56 kg (~0.5 kg/week).',
        weekday: weekdayFromName(settings.weeklyWeighInDay),
        hour: h,
        minute: m,
      );
    }

    if (settings.workoutEnabled) {
      final (h, m) = parseHourMinute(settings.workoutTime, defaultHour: 17);
      for (final dayName in settings.workoutDays) {
        final wd = weekdayFromName(dayName);
        await backend.scheduleWeekly(
          id: idWorkoutBase + wd,
          title: 'Clarity — Bodyweight Workout',
          body: 'Pushups, squats, core. Consistency over intensity — never push through illness.',
          weekday: wd,
          hour: h,
          minute: m,
        );
      }
    }

    if (settings.studyReminderEnabled) {
      final (h, m) = parseHourMinute(settings.studyReminderTime, defaultHour: 20);
      await backend.scheduleDaily(
        id: idStudyReminder,
        title: 'Clarity — Keep Study Streak Alive',
        body: '10 min lesson + quick check: $nextLessonTitle',
        hour: h,
        minute: m,
      );
    }
  }

  Future<void> schedulePomodoroReminder({
    required int secondsFromNow,
    required bool isBreakPhase,
  }) async {
    await backend.cancel(idPomodoroEnd);
    if (secondsFromNow <= 0) return;
    await backend.scheduleOnceInSeconds(
      id: idPomodoroEnd,
      title: isBreakPhase ? 'Break Complete' : 'Focus Block Done — Break Time',
      body: isBreakPhase
          ? 'Ready for your next focus block.'
          : 'Step away for 5 min: stretch, water, rest your eyes.',
      seconds: secondsFromNow,
    );
  }

  Future<void> cancelPomodoroReminder() => backend.cancel(idPomodoroEnd);

  Future<void> sendTestNow() => backend.showNow(
        id: idTestImmediate,
        title: 'Clarity — Local Notification Active',
        body: 'Your iPhone local reminders are working with zero server.',
      );

  Future<void> scheduleTestInFiveSeconds() => backend.scheduleOnceInSeconds(
        id: idTestScheduled,
        title: 'Clarity — 5-Second Verification',
        body: 'Local background notification fired cleanly on this iPhone.',
        seconds: 5,
      );

  Future<int> pendingCount() => backend.pendingCount();
}
