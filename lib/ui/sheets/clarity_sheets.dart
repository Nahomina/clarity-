import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/clarity_models.dart';
import '../../services/clarity_store.dart';
import '../../services/pomodoro_controller.dart';
import '../../theme/clarity_theme.dart';
import '../widgets/clarity_widgets.dart';

// 1. One Thing Picker Sheet (Things 3 / Clarity)
Future<void> showOneThingPickerSheet(
  BuildContext context,
  ClarityStore store,
) {
  final customCtrl = TextEditingController();
  return showClaritySheet(
    context,
    builder: (ctx) {
      final candidates = <({LaneItem item, ClarityLane lane})>[];
      for (final lane in store.lanes) {
        for (final item in lane.nextItems) {
          candidates.add((item: item, lane: lane));
        }
      }

      return ClaritySheetWrapper(
        title: 'Pick One Thing Today',
        subtitle: 'One tangible thing at a time. No stacks.',
        child: ListView(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          children: [
            Row(
              children: [
                Expanded(
                  child: CupertinoTextField(
                    controller: customCtrl,
                    placeholder: 'Write a custom One Thing...',
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 11),
                    decoration: BoxDecoration(
                      color: ClarityColors.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: ClarityColors.border),
                    ),
                    style: ClarityTypography.body(),
                  ),
                ),
                const SizedBox(width: 8),
                CupertinoButton(
                  color: ClarityColors.signal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  borderRadius: BorderRadius.circular(10),
                  onPressed: () {
                    final t = customCtrl.text.trim();
                    if (t.isEmpty) return;
                    ClarityHaptics.checkOff();
                    store.setOneThing(text: t);
                    Navigator.of(ctx).pop();
                  },
                  child: const Text(
                    'Set',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'NEXT STEPS ACROSS YOUR 7 LANES',
              style: ClarityTypography.micro(),
            ),
            const SizedBox(height: 8),
            ...candidates.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    ClarityHaptics.checkOff();
                    store.setOneThing(
                      text: c.item.text,
                      itemId: c.item.id,
                      laneId: c.lane.id,
                      laneTitle: c.lane.title,
                      category: c.lane.category,
                    );
                    Navigator.of(ctx).pop();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ClarityColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: store.oneThing.itemId == c.item.id
                            ? ClarityColors.signal
                            : ClarityColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.lane.title.toUpperCase(),
                                style: ClarityTypography.micro(),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                c.item.text,
                                style: ClarityTypography.body(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          CupertinoIcons.arrow_right_circle,
                          color: ClarityColors.signal,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

// 2. Super Productivity Pomodoro Focus Mode Sheet
Future<void> showPomodoroSheet(
  BuildContext context,
  PomodoroController pomodoro, {
  String? taskTitle,
}) {
  if (taskTitle != null && taskTitle.trim().isNotEmpty) {
    pomodoro.setTask(taskTitle);
  }
  return showClaritySheet(
    context,
    builder: (ctx) {
      return ListenableBuilder(
        listenable: pomodoro,
        builder: (ctx, _) {
          final phaseLabel = switch (pomodoro.phase) {
            PomodoroPhase.focus => 'FOCUS BLOCK',
            PomodoroPhase.shortBreak => 'SHORT BREAK — STEP AWAY',
            PomodoroPhase.longBreak => 'LONG BREAK — REST',
          };

          return ClaritySheetWrapper(
            title: 'Focus Mode',
            subtitle: 'Pomodoro timer with automatic break reminder',
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
              child: Column(
                children: [
                  if (pomodoro.lastCompletedAlert != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: ClarityColors.doneBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ClarityColors.borderStrong),
                      ),
                      child: Row(
                        children: [
                          const Icon(CupertinoIcons.bell_fill,
                              size: 18, color: ClarityColors.ink),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              pomodoro.lastCompletedAlert!,
                              style: ClarityTypography.small(
                                color: ClarityColors.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: pomodoro.clearAlert,
                            child: const Icon(CupertinoIcons.xmark,
                                size: 16, color: ClarityColors.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ],

                  Text(phaseLabel, style: ClarityTypography.micro()),
                  const SizedBox(height: 6),
                  Text(
                    pomodoro.taskTitle,
                    textAlign: TextAlign.center,
                    style: ClarityTypography.sectionTitle().copyWith(fontSize: 17),
                  ),
                  const SizedBox(height: 22),

                  // Timer Ring
                  SizedBox(
                    width: 196,
                    height: 196,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 196,
                          height: 196,
                          child: CircularProgressIndicator(
                            value: pomodoro.progress,
                            strokeWidth: 9,
                            backgroundColor: ClarityColors.cardRecessed,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              pomodoro.phase == PomodoroPhase.focus
                                  ? ClarityColors.signal
                                  : ClarityColors.inkSecondary,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              pomodoro.formattedRemaining,
                              key: const Key('pomodoro_time_text'),
                              style: const TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w800,
                                color: ClarityColors.ink,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              pomodoro.isRunning ? 'Running' : 'Ready',
                              style: ClarityTypography.small(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Duration presets when idle in Focus
                  if (!pomodoro.isRunning &&
                      pomodoro.phase == PomodoroPhase.focus) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [15, 25, 45].map((mins) {
                        final selected = pomodoro.focusDurationMinutes == mins;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: GestureDetector(
                            onTap: () {
                              ClarityHaptics.tap();
                              pomodoro.setFocusMinutes(mins);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: selected
                                    ? ClarityColors.signalTint
                                    : ClarityColors.card,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: selected
                                      ? ClarityColors.signal
                                      : ClarityColors.border,
                                ),
                              ),
                              child: Text(
                                '${mins}m',
                                style: ClarityTypography.small(
                                  color: selected
                                      ? ClarityColors.signal
                                      : ClarityColors.inkSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Primary Controls
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 11),
                        color: ClarityColors.cardRecessed,
                        borderRadius: BorderRadius.circular(12),
                        onPressed: () {
                          ClarityHaptics.tap();
                          pomodoro.reset();
                        },
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            color: ClarityColors.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      CupertinoButton(
                        key: const Key('pomodoro_start_pause_btn'),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 11),
                        color: ClarityColors.signal,
                        borderRadius: BorderRadius.circular(12),
                        onPressed: () {
                          ClarityHaptics.checkOff();
                          if (pomodoro.isRunning) {
                            pomodoro.pause();
                          } else {
                            pomodoro.start();
                          }
                        },
                        child: Text(
                          pomodoro.isRunning ? 'Pause' : 'Start Focus',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      CupertinoButton(
                        key: const Key('pomodoro_finish_btn'),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 11),
                        color: ClarityColors.card,
                        borderRadius: BorderRadius.circular(12),
                        onPressed: () async {
                          ClarityHaptics.success();
                          await pomodoro.completeCurrentPhaseNow();
                        },
                        child: Text(
                          pomodoro.phase == PomodoroPhase.focus
                              ? 'Finish'
                              : 'Skip Break',
                          style: const TextStyle(
                            color: ClarityColors.signal,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Phase switcher
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _phaseChip(
                        'Focus',
                        pomodoro.phase == PomodoroPhase.focus,
                        () => pomodoro.switchPhase(PomodoroPhase.focus),
                      ),
                      _phaseChip(
                        '5m Break',
                        pomodoro.phase == PomodoroPhase.shortBreak,
                        () => pomodoro.switchPhase(PomodoroPhase.shortBreak),
                      ),
                      _phaseChip(
                        '15m Break',
                        pomodoro.phase == PomodoroPhase.longBreak,
                        () => pomodoro.switchPhase(PomodoroPhase.longBreak),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _phaseChip(String label, bool active, VoidCallback onTap) {
  return GestureDetector(
    onTap: () {
      ClarityHaptics.tap();
      onTap();
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? ClarityColors.doneBg : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? ClarityColors.borderStrong : ClarityColors.border,
        ),
      ),
      child: Text(
        label,
        style: ClarityTypography.small(
          color: active ? ClarityColors.ink : ClarityColors.inkMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

// 3. Super Productivity End-of-Day Review + PC Daily Check-In Sheet
Future<void> showEndOfDayReviewSheet(
  BuildContext context,
  ClarityStore store,
) {
  final didCtrl = TextEditingController();
  final feelCtrl = TextEditingController();

  return showClaritySheet(
    context,
    builder: (ctx) {
      final habitsDoneToday = HabitDef.defaults
          .where((h) => store.isHabitDone(h.key, store.todayStr))
          .length;

      return ClaritySheetWrapper(
        title: 'End-of-Day Review',
        subtitle: 'Wrap today before midnight. Save your daily log.',
        child: ListView(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          children: [
            ClarityCard(
              color: ClarityColors.cardRecessed,
              child: Row(
                children: [
                  Expanded(child: _eodStat('${store.todayCompletedTasks}', 'Steps')),
                  Expanded(child: _eodStat('${store.todayFocusMinutes}m', 'Focus')),
                  Expanded(child: _eodStat('$habitsDoneToday / 4', 'Habits')),
                  Expanded(child: _eodStat('${store.progress.streakCurrent}d', 'Streak')),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('What I did today', style: ClarityTypography.small(
              color: ClarityColors.ink,
              fontWeight: FontWeight.w700,
            )),
            const SizedBox(height: 6),
            CupertinoTextField(
              key: const Key('eod_what_did_input'),
              controller: didCtrl,
              maxLines: 2,
              placeholder: 'One clear tangible action you took...',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ClarityColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ClarityColors.border),
              ),
              style: ClarityTypography.body(),
            ),
            const SizedBox(height: 12),
            Text('How I feel', style: ClarityTypography.small(
              color: ClarityColors.ink,
              fontWeight: FontWeight.w700,
            )),
            const SizedBox(height: 6),
            CupertinoTextField(
              key: const Key('eod_how_feel_input'),
              controller: feelCtrl,
              maxLines: 2,
              placeholder: 'Energy, stomach, anxiety, focus...',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ClarityColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ClarityColors.border),
              ),
              style: ClarityTypography.body(),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                key: const Key('eod_save_btn'),
                color: ClarityColors.signal,
                borderRadius: BorderRadius.circular(12),
                onPressed: () async {
                  if (didCtrl.text.trim().isEmpty &&
                      feelCtrl.text.trim().isEmpty) {
                    return;
                  }
                  ClarityHaptics.success();
                  await store.addCheckin(
                    whatIDid: didCtrl.text,
                    howIFeel: feelCtrl.text,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text(
                  'Save End-of-Day Log',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (store.checkins.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('RECENT CHECK-INS', style: ClarityTypography.micro()),
              const SizedBox(height: 8),
              ...store.checkins.take(5).map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ClarityCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.date,
                              style: ClarityTypography.micro(
                                  color: ClarityColors.inkMuted),
                            ),
                            const SizedBox(height: 3),
                            Text('Did: ${c.whatIDid}',
                                style: ClarityTypography.body(fontSize: 13.5)),
                            Text('Felt: ${c.howIFeel}',
                                style: ClarityTypography.small(
                                    color: ClarityColors.inkSecondary)),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ],
        ),
      );
    },
  );
}

Widget _eodStat(String value, String label) {
  return Column(
    children: [
      Text(
        value,
        style: ClarityTypography.sectionTitle().copyWith(fontSize: 18),
      ),
      Text(label, style: ClarityTypography.micro()),
    ],
  );
}

// 4. Local iOS Reminders & Settings Sheet
Future<void> showRemindersSettingsSheet(
  BuildContext context,
  ClarityStore store,
) {
  var draft = store.settings;
  String? statusNotice;

  return showClaritySheet(
    context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          Future<void> pickTime(
            String current,
            void Function(String) onPicked,
          ) async {
            final parts = current.split(':');
            final initH = int.tryParse(parts.first) ?? 9;
            final initM = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
            var picked = TimeOfDay(hour: initH, minute: initM);

            await showCupertinoModalPopup<void>(
              context: ctx,
              builder: (pCtx) => Container(
                height: 250,
                color: ClarityColors.paperBg,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        CupertinoButton(
                          child: const Text('Done',
                              style: TextStyle(color: ClarityColors.signal)),
                          onPressed: () {
                            final formatted =
                                '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                            onPicked(formatted);
                            Navigator.of(pCtx).pop();
                          },
                        ),
                      ],
                    ),
                    Expanded(
                      child: CupertinoDatePicker(
                        mode: CupertinoDatePickerMode.time,
                        use24hFormat: true,
                        initialDateTime: DateTime(2026, 1, 1, initH, initM),
                        onDateTimeChanged: (dt) {
                          picked = TimeOfDay(hour: dt.hour, minute: dt.minute);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          const allWeekdays = [
            'Monday',
            'Tuesday',
            'Wednesday',
            'Thursday',
            'Friday',
            'Saturday',
            'Sunday',
          ];

          return ClaritySheetWrapper(
            title: 'Local Reminders',
            subtitle: 'On-phone iOS notifications · Zero server',
            child: ListView(
              padding: const EdgeInsets.all(16),
              shrinkWrap: true,
              children: [
                if (statusNotice != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: ClarityColors.doneBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      statusNotice!,
                      style: ClarityTypography.small(
                        color: ClarityColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                _reminderTile(
                  title: 'Daily "One Thing" Reminder',
                  subtitle: 'Prompts your single priority before the day slips',
                  time: draft.dailyOneThingTime,
                  enabled: draft.dailyOneThingEnabled,
                  onToggle: (v) => setState(
                    () => draft = draft.copyWith(dailyOneThingEnabled: v),
                  ),
                  onTapTime: () => pickTime(
                    draft.dailyOneThingTime,
                    (t) => setState(
                      () => draft = draft.copyWith(dailyOneThingTime: t),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _reminderTile(
                  title: 'Weekly Weigh-In (${draft.weeklyWeighInDay})',
                  subtitle: 'Track progression toward 56 kg',
                  time: draft.weeklyWeighInTime,
                  enabled: draft.weeklyWeighInEnabled,
                  onToggle: (v) => setState(
                    () => draft = draft.copyWith(weeklyWeighInEnabled: v),
                  ),
                  onTapTime: () => pickTime(
                    draft.weeklyWeighInTime,
                    (t) => setState(
                      () => draft = draft.copyWith(weeklyWeighInTime: t),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ClarityCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bodyweight Workouts',
                                  style: ClarityTypography.body(
                                      fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Never push through illness',
                                  style: ClarityTypography.small(),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => pickTime(
                              draft.workoutTime,
                              (t) => setState(
                                () => draft = draft.copyWith(workoutTime: t),
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: ClarityColors.signalTint,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                draft.workoutTime,
                                style: ClarityTypography.small(
                                  color: ClarityColors.signal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          CupertinoSwitch(
                            activeTrackColor: ClarityColors.signal,
                            value: draft.workoutEnabled,
                            onChanged: (v) => setState(
                              () => draft = draft.copyWith(workoutEnabled: v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: allWeekdays.map((day) {
                          final active = draft.workoutDays.contains(day);
                          return GestureDetector(
                            onTap: () {
                              ClarityHaptics.tap();
                              final updated = List<String>.from(draft.workoutDays);
                              if (active) {
                                updated.remove(day);
                              } else {
                                updated.add(day);
                              }
                              setState(() =>
                                  draft = draft.copyWith(workoutDays: updated));
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: active
                                    ? ClarityColors.signal
                                    : ClarityColors.cardRecessed,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                day.substring(0, 3),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: active
                                      ? Colors.white
                                      : ClarityColors.inkSecondary,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _reminderTile(
                  title: 'Daily Study Reminder',
                  subtitle: 'Keep Dart/Flutter streak alive (+10 XP)',
                  time: draft.studyReminderTime,
                  enabled: draft.studyReminderEnabled,
                  onToggle: (v) => setState(
                    () => draft = draft.copyWith(studyReminderEnabled: v),
                  ),
                  onTapTime: () => pickTime(
                    draft.studyReminderTime,
                    (t) => setState(
                      () => draft = draft.copyWith(studyReminderTime: t),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Verification actions
                Row(
                  children: [
                    Expanded(
                      child: CupertinoButton(
                        key: const Key('btn_test_notif_now'),
                        color: ClarityColors.card,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        borderRadius: BorderRadius.circular(10),
                        onPressed: () async {
                          ClarityHaptics.tap();
                          await store.notifications.requestPermissions();
                          await store.notifications.sendTestNow();
                          setState(() => statusNotice =
                              'Immediate test notification sent.');
                        },
                        child: const Text(
                          'Test Now',
                          style: TextStyle(
                            color: ClarityColors.signal,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CupertinoButton(
                        key: const Key('btn_test_notif_5s'),
                        color: ClarityColors.card,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        borderRadius: BorderRadius.circular(10),
                        onPressed: () async {
                          ClarityHaptics.tap();
                          await store.notifications.requestPermissions();
                          await store.notifications.scheduleTestInFiveSeconds();
                          setState(() => statusNotice =
                              'Scheduled! Lock phone or wait 5 seconds to verify.');
                        },
                        child: const Text(
                          'Fire in 5s',
                          style: TextStyle(
                            color: ClarityColors.signal,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: CupertinoButton(
                    key: const Key('btn_save_reminders'),
                    color: ClarityColors.signal,
                    borderRadius: BorderRadius.circular(12),
                    onPressed: () async {
                      ClarityHaptics.success();
                      await store.notifications.requestPermissions();
                      await store.updateSettings(draft);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: const Text(
                      'Save & Schedule on iPhone',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: CupertinoButton(
                    onPressed: () async {
                      await store.resetToSeed();
                      setState(() =>
                          statusNotice = 'Restored imported PC Clarity data.');
                    },
                    child: Text(
                      'Re-import PC Clarity Snapshot',
                      style: ClarityTypography.small(color: ClarityColors.inkMuted),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Widget _reminderTile({
  required String title,
  required String subtitle,
  required String time,
  required bool enabled,
  required ValueChanged<bool> onToggle,
  required VoidCallback onTapTime,
}) {
  return ClarityCard(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: ClarityTypography.body(fontWeight: FontWeight.w600)),
              Text(subtitle, style: ClarityTypography.small()),
            ],
          ),
        ),
        GestureDetector(
          onTap: onTapTime,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: ClarityColors.signalTint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              time,
              style: ClarityTypography.small(
                color: ClarityColors.signal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        CupertinoSwitch(
          activeTrackColor: ClarityColors.signal,
          value: enabled,
          onChanged: onToggle,
        ),
      ],
    ),
  );
}

// 5. Tier & XP Rules Sheet (Gasha / Maekelay / Kebid / Shimagile)
Future<void> showTierDetailsSheet(BuildContext context, ClarityStore store) {
  final xp = store.progress.xpCurrent;
  final currentTier = XpTierInfo.forXp(xp);

  return showClaritySheet(
    context,
    builder: (ctx) => ClaritySheetWrapper(
      title: 'XP & Study Tiers',
      subtitle: '$xp XP · ${currentTier.name} Tier',
      child: ListView(
        padding: const EdgeInsets.all(16),
        shrinkWrap: true,
        children: [
          ...XpTierInfo.tiers.map((t) {
            final unlocked = xp >= t.minXp;
            final isCurrent = t.name == currentTier.name;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ClarityCard(
                color: isCurrent ? ClarityColors.doneBg : ClarityColors.card,
                borderColor:
                    isCurrent ? ClarityColors.ink : ClarityColors.border,
                child: Row(
                  children: [
                    Icon(
                      unlocked
                          ? CupertinoIcons.shield_fill
                          : CupertinoIcons.lock_fill,
                      size: 20,
                      color: unlocked
                          ? ClarityColors.ink
                          : ClarityColors.inkMuted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.name,
                            style: ClarityTypography.sectionTitle(),
                          ),
                          Text(
                            t.nextTierXp != null
                                ? '${t.minXp} – ${t.nextTierXp! - 1} XP'
                                : '${t.minXp}+ XP (Master)',
                            style: ClarityTypography.small(),
                          ),
                        ],
                      ),
                    ),
                    if (isCurrent)
                      Text(
                        'CURRENT',
                        style: ClarityTypography.micro(color: ClarityColors.ink),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 10),
          ClarityCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('XP & Streak Rules', style: ClarityTypography.sectionTitle()),
                const SizedBox(height: 6),
                Text('• Complete a short lesson: +10 XP',
                    style: ClarityTypography.small(color: ClarityColors.ink)),
                Text('• Pass the Quick Check at the end: +10 XP',
                    style: ClarityTypography.small(color: ClarityColors.ink)),
                Text('• 7-day study streak milestone: +20 XP bonus',
                    style: ClarityTypography.small(color: ClarityColors.ink)),
                Text('• Missed day resets streak to 0 — no guilt, just restart.',
                    style: ClarityTypography.small(color: ClarityColors.inkMuted)),
                const SizedBox(height: 8),
                Text('70% AWS Gate: ${store.gateRule}',
                    style: ClarityTypography.small(color: ClarityColors.inkSecondary)),
              ],
            ),
          ),
          if (store.wordBank.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('WORD BANK (${store.wordBank.length})',
                style: ClarityTypography.micro()),
            const SizedBox(height: 8),
            ...store.wordBank.map(
              (w) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ClarityCard(
                  padding: const EdgeInsets.all(12),
                  child: RichText(
                    text: TextSpan(
                      style: ClarityTypography.small(color: ClarityColors.ink),
                      children: [
                        TextSpan(
                          text: '${w.word}: ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: w.definition),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

// 6. Edit Progress Numbers Sheet
Future<void> showProgressNumbersSheet(
  BuildContext context,
  ClarityStore store,
) {
  final p = store.progress;
  final keplerCtrl = TextEditingController(text: '${p.keplerCurrent}');
  final admobCtrl =
      TextEditingController(text: p.admobCurrent.toStringAsFixed(2));
  final weightCtrl =
      TextEditingController(text: p.weightCurrent.toStringAsFixed(1));
  final moneyCtrl = TextEditingController(text: '${p.moneyCurrent}');
  final xpCtrl = TextEditingController(text: '${p.xpCurrent}');
  final streakCtrl = TextEditingController(text: '${p.streakCurrent}');

  return showClaritySheet(
    context,
    builder: (ctx) => ClaritySheetWrapper(
      title: 'Progress Numbers',
      subtitle: 'Update your real numbers',
      child: ListView(
        padding: const EdgeInsets.all(16),
        shrinkWrap: true,
        children: [
          _numField('Kepler Downloads (target ${p.keplerTarget})', keplerCtrl),
          _numField('AdMob Revenue \$ (target \$${p.admobTarget.toStringAsFixed(0)})', admobCtrl, decimal: true),
          _numField('Body Weight kg (target ${p.weightTarget.toStringAsFixed(0)} kg)', weightCtrl, decimal: true),
          _numField('Money Goal \$ (target \$${p.moneyTarget})', moneyCtrl),
          _numField('Study XP', xpCtrl),
          _numField('Study Streak (days)', streakCtrl),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: ClarityColors.signal,
              borderRadius: BorderRadius.circular(12),
              onPressed: () async {
                ClarityHaptics.success();
                await store.updateProgress(
                  p.copyWith(
                    keplerCurrent: int.tryParse(keplerCtrl.text) ?? p.keplerCurrent,
                    admobCurrent:
                        double.tryParse(admobCtrl.text) ?? p.admobCurrent,
                    weightCurrent:
                        double.tryParse(weightCtrl.text) ?? p.weightCurrent,
                    moneyCurrent: int.tryParse(moneyCtrl.text) ?? p.moneyCurrent,
                    xpCurrent: int.tryParse(xpCtrl.text) ?? p.xpCurrent,
                    streakCurrent:
                        int.tryParse(streakCtrl.text) ?? p.streakCurrent,
                  ),
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text(
                'Save Numbers',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _numField(String label, TextEditingController ctrl, {bool decimal = false}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ClarityTypography.small(color: ClarityColors.ink, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        CupertinoTextField(
          controller: ctrl,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: ClarityColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ClarityColors.border),
          ),
          style: ClarityTypography.body(),
        ),
      ],
    ),
  );
}

// 7. Add / Edit Lane Step Sheet
Future<void> showEditStepSheet(
  BuildContext context,
  ClarityStore store, {
  required String laneId,
  LaneItem? existing,
  ItemStatus initialStatus = ItemStatus.next,
}) {
  final textCtrl = TextEditingController(text: existing?.text ?? '');
  final detailsCtrl = TextEditingController(text: existing?.details ?? '');
  var status = existing?.status ?? initialStatus;

  return showClaritySheet(
    context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => ClaritySheetWrapper(
        title: existing == null ? 'Add Step' : 'Edit Step',
        child: ListView(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          children: [
            Text('Action', style: ClarityTypography.small(color: ClarityColors.ink, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            CupertinoTextField(
              controller: textCtrl,
              maxLines: 3,
              placeholder: 'One concrete step...',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ClarityColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ClarityColors.border),
              ),
              style: ClarityTypography.body(),
            ),
            const SizedBox(height: 12),
            Text('Notes (optional)', style: ClarityTypography.small(color: ClarityColors.ink, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            CupertinoTextField(
              controller: detailsCtrl,
              maxLines: 2,
              placeholder: 'Context or rules...',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ClarityColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ClarityColors.border),
              ),
              style: ClarityTypography.body(),
            ),
            const SizedBox(height: 14),
            CupertinoSlidingSegmentedControl<ItemStatus>(
              groupValue: status,
              thumbColor: ClarityColors.card,
              backgroundColor: ClarityColors.cardRecessed,
              children: const {
                ItemStatus.next: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('Next'),
                ),
                ItemStatus.done: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('Done'),
                ),
                ItemStatus.parked: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('Parked'),
                ),
              },
              onValueChanged: (v) {
                if (v != null) {
                  ClarityHaptics.tap();
                  setState(() => status = v);
                }
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (existing != null) ...[
                  CupertinoButton(
                    color: ClarityColors.cardRecessed,
                    borderRadius: BorderRadius.circular(10),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    onPressed: () async {
                      await store.deleteLaneItem(laneId, existing.id);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: const Text('Delete',
                        style: TextStyle(color: ClarityColors.ink, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: CupertinoButton(
                    color: ClarityColors.signal,
                    borderRadius: BorderRadius.circular(10),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    onPressed: () async {
                      final t = textCtrl.text.trim();
                      if (t.isEmpty) return;
                      ClarityHaptics.checkOff();
                      if (existing == null) {
                        await store.addLaneItem(
                          laneId,
                          t,
                          status: status,
                          details: detailsCtrl.text,
                        );
                      } else {
                        await store.updateLaneItem(
                          laneId: laneId,
                          itemId: existing.id,
                          text: t,
                          details: detailsCtrl.text,
                          status: status,
                        );
                      }
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Text(
                      existing == null ? 'Add Step' : 'Save Changes',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
