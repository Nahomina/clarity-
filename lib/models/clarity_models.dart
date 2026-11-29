import 'dart:math' as math;

enum ItemStatus { next, done, parked }

ItemStatus itemStatusFromString(String? value) {
  switch (value) {
    case 'done':
      return ItemStatus.done;
    case 'parked':
      return ItemStatus.parked;
    default:
      return ItemStatus.next;
  }
}

String itemStatusToString(ItemStatus status) {
  switch (status) {
    case ItemStatus.done:
      return 'done';
    case ItemStatus.parked:
      return 'parked';
    case ItemStatus.next:
      return 'next';
  }
}

class XpTierInfo {
  final String name;
  final int minXp;
  final String? nextTierName;
  final int? nextTierXp;

  const XpTierInfo({
    required this.name,
    required this.minXp,
    this.nextTierName,
    this.nextTierXp,
  });

  static const List<XpTierInfo> tiers = [
    XpTierInfo(name: 'Gasha', minXp: 0, nextTierName: 'Maekelay', nextTierXp: 400),
    XpTierInfo(name: 'Maekelay', minXp: 400, nextTierName: 'Kebid', nextTierXp: 1000),
    XpTierInfo(name: 'Kebid', minXp: 1000, nextTierName: 'Shimagile', nextTierXp: 2500),
    XpTierInfo(name: 'Shimagile', minXp: 2500, nextTierName: null, nextTierXp: null),
  ];

  static XpTierInfo forXp(int xp) {
    XpTierInfo matched = tiers.first;
    for (final tier in tiers) {
      if (xp >= tier.minXp) {
        matched = tier;
      }
    }
    return matched;
  }

  double progressFor(int xp) {
    if (nextTierXp == null) return 1.0;
    final span = math.max(1, nextTierXp! - minXp);
    return ((xp - minXp) / span).clamp(0.0, 1.0);
  }
}

class LaneItem {
  final String id;
  final String text;
  final ItemStatus status;
  final String details;
  final String? completedAt;
  final String? recurring; // 'weigh_in' | 'workout' | null

  const LaneItem({
    required this.id,
    required this.text,
    required this.status,
    this.details = '',
    this.completedAt,
    this.recurring,
  });

  factory LaneItem.fromJson(Map<String, dynamic> json) {
    return LaneItem(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      status: itemStatusFromString(json['status'] as String?),
      details: json['details'] as String? ?? '',
      completedAt: json['completed_at'] as String?,
      recurring: json['recurring'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'status': itemStatusToString(status),
        'details': details,
        'completed_at': completedAt,
        if (recurring != null) 'recurring': recurring,
      };

  LaneItem copyWith({
    String? id,
    String? text,
    ItemStatus? status,
    String? details,
    String? completedAt,
    bool clearCompletedAt = false,
    String? recurring,
  }) {
    return LaneItem(
      id: id ?? this.id,
      text: text ?? this.text,
      status: status ?? this.status,
      details: details ?? this.details,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      recurring: recurring ?? this.recurring,
    );
  }
}

class ClarityLane {
  final String id;
  final int order;
  final String category; // 'ground' | 'chain' | 'horizon'
  final String categoryLabel;
  final String title;
  final String subtitle;
  final List<String> principles;
  final List<LaneItem> items;
  final Map<String, dynamic> material;

  const ClarityLane({
    required this.id,
    required this.order,
    required this.category,
    required this.categoryLabel,
    required this.title,
    required this.subtitle,
    required this.principles,
    required this.items,
    required this.material,
  });

  factory ClarityLane.fromJson(Map<String, dynamic> json) {
    return ClarityLane(
      id: json['id'] as String? ?? '',
      order: (json['order'] as num?)?.toInt() ?? 0,
      category: json['category'] as String? ?? 'chain',
      categoryLabel: json['category_label'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      principles: (json['principles'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => LaneItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      material: Map<String, dynamic>.from(json['material'] as Map? ?? {}),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order': order,
        'category': category,
        'category_label': categoryLabel,
        'title': title,
        'subtitle': subtitle,
        'principles': principles,
        'items': items.map((e) => e.toJson()).toList(),
        'material': material,
      };

  ClarityLane copyWith({List<LaneItem>? items}) {
    return ClarityLane(
      id: id,
      order: order,
      category: category,
      categoryLabel: categoryLabel,
      title: title,
      subtitle: subtitle,
      principles: principles,
      items: items ?? this.items,
      material: material,
    );
  }

  List<LaneItem> get nextItems =>
      items.where((i) => i.status == ItemStatus.next).toList();
  List<LaneItem> get doneItems =>
      items.where((i) => i.status == ItemStatus.done).toList();
  List<LaneItem> get parkedItems =>
      items.where((i) => i.status == ItemStatus.parked).toList();
}

class OneThing {
  final String? itemId;
  final String? laneId;
  final String laneTitle;
  final String category;
  final String text;
  final String setAt;
  final bool completed;
  final String? completedAt;
  final String note;

  const OneThing({
    this.itemId,
    this.laneId,
    required this.laneTitle,
    required this.category,
    required this.text,
    required this.setAt,
    required this.completed,
    this.completedAt,
    required this.note,
  });

  factory OneThing.fromJson(Map<String, dynamic> json) {
    return OneThing(
      itemId: json['item_id'] as String?,
      laneId: json['lane_id'] as String?,
      laneTitle: json['lane_title'] as String? ?? 'Focus',
      category: json['category'] as String? ?? 'chain',
      text: json['text'] as String? ?? 'Pick one tangible thing today.',
      setAt: json['set_at'] as String? ?? '',
      completed: json['completed'] as bool? ?? false,
      completedAt: json['completed_at'] as String?,
      note: json['note'] as String? ??
          'One tangible thing at a time. No stacks. Finish before midnight.',
    );
  }

  Map<String, dynamic> toJson() => {
        'item_id': itemId,
        'lane_id': laneId,
        'lane_title': laneTitle,
        'category': category,
        'text': text,
        'set_at': setAt,
        'completed': completed,
        'completed_at': completedAt,
        'note': note,
      };

  OneThing copyWith({
    String? itemId,
    bool clearItemId = false,
    String? laneId,
    bool clearLaneId = false,
    String? laneTitle,
    String? category,
    String? text,
    String? setAt,
    bool? completed,
    String? completedAt,
    bool clearCompletedAt = false,
  }) {
    return OneThing(
      itemId: clearItemId ? null : (itemId ?? this.itemId),
      laneId: clearLaneId ? null : (laneId ?? this.laneId),
      laneTitle: laneTitle ?? this.laneTitle,
      category: category ?? this.category,
      text: text ?? this.text,
      setAt: setAt ?? this.setAt,
      completed: completed ?? this.completed,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      note: note,
    );
  }
}

class ProgressMetrics {
  final int keplerCurrent;
  final int keplerTarget;
  final double admobCurrent;
  final double admobTarget;
  final double weightCurrent;
  final double weightTarget;
  final int xpCurrent;
  final int xpTarget;
  final String xpTier;
  final String xpNextTier;
  final int streakCurrent;
  final int moneyCurrent;
  final int moneyTarget;
  final String moneyDeadline;

  const ProgressMetrics({
    required this.keplerCurrent,
    required this.keplerTarget,
    required this.admobCurrent,
    required this.admobTarget,
    required this.weightCurrent,
    required this.weightTarget,
    required this.xpCurrent,
    required this.xpTarget,
    required this.xpTier,
    required this.xpNextTier,
    required this.streakCurrent,
    required this.moneyCurrent,
    required this.moneyTarget,
    required this.moneyDeadline,
  });

  factory ProgressMetrics.fromJson(Map<String, dynamic> json) {
    final kepler = Map<String, dynamic>.from(json['kepler_downloads'] as Map? ?? {});
    final admob = Map<String, dynamic>.from(json['admob_revenue'] as Map? ?? {});
    final weight = Map<String, dynamic>.from(json['weight'] as Map? ?? {});
    final xp = Map<String, dynamic>.from(json['study_xp'] as Map? ?? {});
    final streak = Map<String, dynamic>.from(json['streak'] as Map? ?? {});
    final money = Map<String, dynamic>.from(json['money_goal'] as Map? ?? {});

    final xpVal = (xp['current'] as num?)?.toInt() ?? 20;
    final tierInfo = XpTierInfo.forXp(xpVal);

    return ProgressMetrics(
      keplerCurrent: (kepler['current'] as num?)?.toInt() ?? 41,
      keplerTarget: (kepler['target'] as num?)?.toInt() ?? 300,
      admobCurrent: (admob['current'] as num?)?.toDouble() ?? 0.09,
      admobTarget: (admob['target'] as num?)?.toDouble() ?? 50.0,
      weightCurrent: (weight['current'] as num?)?.toDouble() ?? 52.0,
      weightTarget: (weight['target'] as num?)?.toDouble() ?? 56.0,
      xpCurrent: xpVal,
      xpTarget: tierInfo.nextTierXp ?? (xp['target'] as num?)?.toInt() ?? 2500,
      xpTier: tierInfo.name,
      xpNextTier: tierInfo.nextTierName ?? 'Max',
      streakCurrent: (streak['current'] as num?)?.toInt() ?? 1,
      moneyCurrent: (money['current'] as num?)?.toInt() ?? 0,
      moneyTarget: (money['target'] as num?)?.toInt() ?? 5000,
      moneyDeadline: money['deadline'] as String? ?? 'January 2027',
    );
  }

  Map<String, dynamic> toJson() => {
        'kepler_downloads': {
          'current': keplerCurrent,
          'target': keplerTarget,
          'unit': 'downloads',
          'label': 'Kepler Downloads (Milestone 2)',
        },
        'admob_revenue': {
          'current': admobCurrent,
          'target': admobTarget,
          'unit': '\$',
          'label': 'AdMob Revenue',
        },
        'weight': {
          'current': weightCurrent,
          'target': weightTarget,
          'unit': 'kg',
          'label': 'Body Weight',
        },
        'study_xp': {
          'current': xpCurrent,
          'target': xpTarget,
          'unit': 'XP',
          'tier': xpTier,
          'next_tier': xpNextTier,
          'label': 'Dart/Flutter Study XP',
        },
        'streak': {
          'current': streakCurrent,
          'unit': 'days',
          'label': 'Study Streak',
        },
        'money_goal': {
          'current': moneyCurrent,
          'target': moneyTarget,
          'unit': '\$',
          'deadline': moneyDeadline,
          'label': 'Overall Goal: \$5,000 by Jan 2027',
        },
      };

  ProgressMetrics copyWith({
    int? keplerCurrent,
    int? keplerTarget,
    double? admobCurrent,
    double? admobTarget,
    double? weightCurrent,
    double? weightTarget,
    int? xpCurrent,
    int? streakCurrent,
    int? moneyCurrent,
    int? moneyTarget,
  }) {
    final nextXp = xpCurrent ?? this.xpCurrent;
    final tier = XpTierInfo.forXp(nextXp);
    return ProgressMetrics(
      keplerCurrent: keplerCurrent ?? this.keplerCurrent,
      keplerTarget: keplerTarget ?? this.keplerTarget,
      admobCurrent: admobCurrent ?? this.admobCurrent,
      admobTarget: admobTarget ?? this.admobTarget,
      weightCurrent: weightCurrent ?? this.weightCurrent,
      weightTarget: weightTarget ?? this.weightTarget,
      xpCurrent: nextXp,
      xpTarget: tier.nextTierXp ?? 2500,
      xpTier: tier.name,
      xpNextTier: tier.nextTierName ?? 'Max',
      streakCurrent: streakCurrent ?? this.streakCurrent,
      moneyCurrent: moneyCurrent ?? this.moneyCurrent,
      moneyTarget: moneyTarget ?? this.moneyTarget,
      moneyDeadline: moneyDeadline,
    );
  }
}

class CheckinEntry {
  final String id;
  final String date;
  final String whatIDid;
  final String howIFeel;
  final String createdAt;
  final int focusMinutes;
  final int tasksCompleted;

  const CheckinEntry({
    required this.id,
    required this.date,
    required this.whatIDid,
    required this.howIFeel,
    required this.createdAt,
    this.focusMinutes = 0,
    this.tasksCompleted = 0,
  });

  factory CheckinEntry.fromJson(Map<String, dynamic> json) {
    return CheckinEntry(
      id: json['id'] as String? ?? '',
      date: json['date'] as String? ?? '',
      whatIDid: json['what_i_did'] as String? ?? '',
      howIFeel: json['how_i_feel'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
      focusMinutes: (json['focus_minutes'] as num?)?.toInt() ?? 0,
      tasksCompleted: (json['tasks_completed'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'what_i_did': whatIDid,
        'how_i_feel': howIFeel,
        'created_at': createdAt,
        'focus_minutes': focusMinutes,
        'tasks_completed': tasksCompleted,
      };
}

class WeeklyReviewEntry {
  final String id;
  final String date;
  final String whatWorked;
  final String whatDidnt;
  final String nextWeekPriorities;
  final String statsSummary;
  final String createdAt;

  const WeeklyReviewEntry({
    required this.id,
    required this.date,
    required this.whatWorked,
    required this.whatDidnt,
    required this.nextWeekPriorities,
    required this.statsSummary,
    required this.createdAt,
  });

  factory WeeklyReviewEntry.fromJson(Map<String, dynamic> json) {
    return WeeklyReviewEntry(
      id: json['id'] as String? ?? '',
      date: json['date'] as String? ?? '',
      whatWorked: json['what_worked'] as String? ?? '',
      whatDidnt: json['what_didnt'] as String? ?? '',
      nextWeekPriorities: json['next_week_priorities'] as String? ?? '',
      statsSummary: json['stats_summary'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'what_worked': whatWorked,
        'what_didnt': whatDidnt,
        'next_week_priorities': nextWeekPriorities,
        'stats_summary': statsSummary,
        'created_at': createdAt,
      };
}

/// Super Productivity-style scheduled time block for Plan Your Day.
class DayBlock {
  final String id;
  final String title;
  final String? laneId;
  final String? itemId;
  final int durationMinutes;
  final String startTime; // e.g. '09:00'
  final bool completed;

  const DayBlock({
    required this.id,
    required this.title,
    this.laneId,
    this.itemId,
    required this.durationMinutes,
    required this.startTime,
    required this.completed,
  });

  factory DayBlock.fromJson(Map<String, dynamic> json) {
    return DayBlock(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      laneId: json['lane_id'] as String?,
      itemId: json['item_id'] as String?,
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 25,
      startTime: json['start_time'] as String? ?? '09:00',
      completed: json['completed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'lane_id': laneId,
        'item_id': itemId,
        'duration_minutes': durationMinutes,
        'start_time': startTime,
        'completed': completed,
      };

  DayBlock copyWith({
    String? title,
    int? durationMinutes,
    String? startTime,
    bool? completed,
  }) {
    return DayBlock(
      id: id,
      title: title ?? this.title,
      laneId: laneId,
      itemId: itemId,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      startTime: startTime ?? this.startTime,
      completed: completed ?? this.completed,
    );
  }
}

class ReminderSettings {
  final bool dailyOneThingEnabled;
  final String dailyOneThingTime; // HH:mm
  final bool weeklyWeighInEnabled;
  final String weeklyWeighInDay; // Monday..Sunday
  final String weeklyWeighInTime;
  final bool workoutEnabled;
  final List<String> workoutDays;
  final String workoutTime;
  final bool studyReminderEnabled;
  final String studyReminderTime;

  const ReminderSettings({
    required this.dailyOneThingEnabled,
    required this.dailyOneThingTime,
    required this.weeklyWeighInEnabled,
    required this.weeklyWeighInDay,
    required this.weeklyWeighInTime,
    required this.workoutEnabled,
    required this.workoutDays,
    required this.workoutTime,
    required this.studyReminderEnabled,
    required this.studyReminderTime,
  });

  factory ReminderSettings.defaults() => const ReminderSettings(
        dailyOneThingEnabled: true,
        dailyOneThingTime: '09:00',
        weeklyWeighInEnabled: true,
        weeklyWeighInDay: 'Monday',
        weeklyWeighInTime: '08:00',
        workoutEnabled: true,
        workoutDays: ['Monday', 'Wednesday', 'Friday'],
        workoutTime: '17:00',
        studyReminderEnabled: true,
        studyReminderTime: '20:00',
      );

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    final daily = Map<String, dynamic>.from(json['daily_one_thing'] as Map? ?? {});
    final weigh = Map<String, dynamic>.from(json['weekly_weigh_in'] as Map? ?? {});
    final workout = Map<String, dynamic>.from(json['workout_days'] as Map? ?? {});
    final study = Map<String, dynamic>.from(json['study_reminder'] as Map? ?? {});

    return ReminderSettings(
      dailyOneThingEnabled: daily['enabled'] as bool? ?? true,
      dailyOneThingTime: daily['time'] as String? ?? '09:00',
      weeklyWeighInEnabled: weigh['enabled'] as bool? ?? true,
      weeklyWeighInDay: weigh['day'] as String? ?? 'Monday',
      weeklyWeighInTime: weigh['time'] as String? ?? '08:00',
      workoutEnabled: workout['enabled'] as bool? ?? true,
      workoutDays: (workout['days'] as List<dynamic>? ?? ['Monday', 'Wednesday', 'Friday'])
          .map((e) => e.toString())
          .toList(),
      workoutTime: workout['time'] as String? ?? '17:00',
      studyReminderEnabled: study['enabled'] as bool? ?? true,
      studyReminderTime: study['time'] as String? ?? '20:00',
    );
  }

  Map<String, dynamic> toJson() => {
        'daily_one_thing': {
          'enabled': dailyOneThingEnabled,
          'time': dailyOneThingTime,
        },
        'weekly_weigh_in': {
          'enabled': weeklyWeighInEnabled,
          'day': weeklyWeighInDay,
          'time': weeklyWeighInTime,
        },
        'workout_days': {
          'enabled': workoutEnabled,
          'days': workoutDays,
          'time': workoutTime,
        },
        'study_reminder': {
          'enabled': studyReminderEnabled,
          'time': studyReminderTime,
        },
      };

  ReminderSettings copyWith({
    bool? dailyOneThingEnabled,
    String? dailyOneThingTime,
    bool? weeklyWeighInEnabled,
    String? weeklyWeighInDay,
    String? weeklyWeighInTime,
    bool? workoutEnabled,
    List<String>? workoutDays,
    String? workoutTime,
    bool? studyReminderEnabled,
    String? studyReminderTime,
  }) {
    return ReminderSettings(
      dailyOneThingEnabled: dailyOneThingEnabled ?? this.dailyOneThingEnabled,
      dailyOneThingTime: dailyOneThingTime ?? this.dailyOneThingTime,
      weeklyWeighInEnabled: weeklyWeighInEnabled ?? this.weeklyWeighInEnabled,
      weeklyWeighInDay: weeklyWeighInDay ?? this.weeklyWeighInDay,
      weeklyWeighInTime: weeklyWeighInTime ?? this.weeklyWeighInTime,
      workoutEnabled: workoutEnabled ?? this.workoutEnabled,
      workoutDays: workoutDays ?? this.workoutDays,
      workoutTime: workoutTime ?? this.workoutTime,
      studyReminderEnabled: studyReminderEnabled ?? this.studyReminderEnabled,
      studyReminderTime: studyReminderTime ?? this.studyReminderTime,
    );
  }
}

class SmartSuggestion {
  final String title;
  final String reason;
  final String type; // 'item' | 'habit' | 'pick_one_thing' | 'general' | 'none'
  final String? itemId;
  final String? laneId;
  final String? habitKey;
  final String? actionText;

  const SmartSuggestion({
    required this.title,
    required this.reason,
    required this.type,
    this.itemId,
    this.laneId,
    this.habitKey,
    this.actionText,
  });
}

class LessonWord {
  final String word;
  final String definition;

  const LessonWord({required this.word, required this.definition});

  factory LessonWord.fromJson(Map<String, dynamic> json) => LessonWord(
        word: json['word'] as String? ?? json['term'] as String? ?? '',
        definition:
            json['definition'] as String? ?? json['meaning'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {'word': word, 'definition': definition};
}

class QuickCheckQuestion {
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const QuickCheckQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

class CurriculumLesson {
  final int number;
  final int chapterNumber;
  final String title;
  final String status; // 'taught' | 'next' | 'locked'
  final bool completed;
  final bool quizPassed;
  final String goal;
  final String ladder;
  final String whyExists;
  final String codeLanguage;
  final String codeSnippet;
  final String codeExplanation;
  final List<Map<String, String>> fourThings;
  final String trap;
  final List<LessonWord> newWords;
  final List<String> practicePrompts;
  final List<QuickCheckQuestion> quickCheck;

  const CurriculumLesson({
    required this.number,
    required this.chapterNumber,
    required this.title,
    required this.status,
    required this.completed,
    this.quizPassed = false,
    this.goal = '',
    this.ladder = '',
    this.whyExists = '',
    this.codeLanguage = 'Dart',
    this.codeSnippet = '',
    this.codeExplanation = '',
    this.fourThings = const [],
    this.trap = '',
    this.newWords = const [],
    this.practicePrompts = const [],
    this.quickCheck = const [],
  });

  bool get isUnlocked => completed || status == 'taught' || status == 'next';

  CurriculumLesson copyWith({
    String? status,
    bool? completed,
    bool? quizPassed,
  }) {
    return CurriculumLesson(
      number: number,
      chapterNumber: chapterNumber,
      title: title,
      status: status ?? this.status,
      completed: completed ?? this.completed,
      quizPassed: quizPassed ?? this.quizPassed,
      goal: goal,
      ladder: ladder,
      whyExists: whyExists,
      codeLanguage: codeLanguage,
      codeSnippet: codeSnippet,
      codeExplanation: codeExplanation,
      fourThings: fourThings,
      trap: trap,
      newWords: newWords,
      practicePrompts: practicePrompts,
      quickCheck: quickCheck,
    );
  }
}

class CurriculumChapter {
  final int number;
  final String title;
  final List<CurriculumLesson> lessons;

  const CurriculumChapter({
    required this.number,
    required this.title,
    required this.lessons,
  });
}

class HabitDef {
  final String key;
  final String name;
  final String shortName;
  final String desc;

  const HabitDef({
    required this.key,
    required this.name,
    required this.shortName,
    required this.desc,
  });

  static const List<HabitDef> defaults = [
    HabitDef(
      key: 'meals',
      name: '5 Small Meals',
      shortName: 'Meals',
      desc: 'Habesha household food, gastritis safe',
    ),
    HabitDef(
      key: 'workout',
      name: 'Bodyweight Workout',
      shortName: 'Workout',
      desc: 'Pushups, squats, core (Mon/Wed/Fri)',
    ),
    HabitDef(
      key: 'no_caffeine',
      name: 'Zero Caffeine',
      shortName: 'No Coffee',
      desc: 'No coffee, protects stomach lining',
    ),
    HabitDef(
      key: 'sleep',
      name: '8 Hours Sleep',
      shortName: '8h Sleep',
      desc: 'Cortisol & nervous system recovery',
    ),
  ];
}
