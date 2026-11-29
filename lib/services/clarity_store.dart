import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/lesson_content.dart';
import '../models/clarity_models.dart';
import 'notification_service.dart';

class ClarityStore extends ChangeNotifier {
  static const String storageKey = 'clarity_mobile_state_v1';

  final SharedPreferences? _prefs;
  final ClarityNotificationService notifications;
  final DateTime Function() _nowProvider;

  List<ClarityLane> _lanes = [];
  OneThing _oneThing = OneThing.fromJson(const {});
  ProgressMetrics _progress = ProgressMetrics.fromJson(const {});
  List<CheckinEntry> _checkins = [];
  Map<String, Map<String, bool>> _habitHistory = {};
  ReminderSettings _settings = ReminderSettings.defaults();
  List<WeeklyReviewEntry> _weeklyReviews = [];
  List<CurriculumChapter> _chapters = [];
  Map<String, Map<String, String>> _lessonAnswers = {};
  List<LessonWord> _wordBank = [];
  List<String> _endOfTunnel = [];
  String _gateRule = '';
  String _certTarget = '';
  Map<String, int> _skips = {};
  String? _lastCompletedLane;
  String? _lastCompletedAt;

  // Plan Your Day & Focus stats
  List<DayBlock> _dayBlocks = [];
  String _dayBlocksDate = '';
  int _todayFocusMinutes = 0;
  int _todayPomodoros = 0;
  int _todayCompletedTasks = 0;

  bool _loaded = false;

  ClarityStore({
    this._prefs,
    ClarityNotificationService? notifications,
    DateTime Function()? nowProvider,
  })  : notifications = notifications ?? ClarityNotificationService(),
        _nowProvider = nowProvider ?? DateTime.now;

  bool get isLoaded => _loaded;
  List<ClarityLane> get lanes => List.unmodifiable(_lanes);
  OneThing get oneThing => _oneThing;
  ProgressMetrics get progress => _progress;
  List<CheckinEntry> get checkins => List.unmodifiable(_checkins);
  Map<String, Map<String, bool>> get habitHistory => _habitHistory;
  ReminderSettings get settings => _settings;
  List<WeeklyReviewEntry> get weeklyReviews => List.unmodifiable(_weeklyReviews);
  List<CurriculumChapter> get chapters => List.unmodifiable(_chapters);
  Map<String, Map<String, String>> get lessonAnswers => _lessonAnswers;
  List<LessonWord> get wordBank => List.unmodifiable(_wordBank);
  List<String> get endOfTunnel => List.unmodifiable(_endOfTunnel);
  String get gateRule => _gateRule;
  String get certTarget => _certTarget;
  List<DayBlock> get dayBlocks => List.unmodifiable(_dayBlocks);
  int get todayFocusMinutes => _todayFocusMinutes;
  int get todayPomodoros => _todayPomodoros;
  int get todayCompletedTasks => _todayCompletedTasks;

  DateTime get now => _nowProvider();
  String get todayStr => formatDateYmd(now);

  static String formatDateYmd(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static DateTime startOfWeekMonday(DateTime d) {
    final mondayOffset = (d.weekday + 6) % 7;
    return DateTime(d.year, d.month, d.day).subtract(Duration(days: mondayOffset));
  }

  Future<void> init({String? seedJsonOverride}) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final saved = prefs.getString(storageKey);

    if (saved != null && saved.isNotEmpty) {
      try {
        final map = jsonDecode(saved) as Map<String, dynamic>;
        _applyFullJson(map);
        _loaded = true;
        _ensureDayBlocksRollover();
        notifyListeners();
        return;
      } catch (_) {
        // Fall through to seed import if stored JSON is corrupted.
      }
    }

    final seedRaw = seedJsonOverride ??
        await rootBundle.loadString('assets/seed/clarity_seed.json');
    final seedMap = jsonDecode(seedRaw) as Map<String, dynamic>;
    _applySeedJson(seedMap);
    _loaded = true;
    await _persist(prefs);
    notifyListeners();
  }

  Future<void> resetToSeed({String? seedJsonOverride}) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final seedRaw = seedJsonOverride ??
        await rootBundle.loadString('assets/seed/clarity_seed.json');
    final seedMap = jsonDecode(seedRaw) as Map<String, dynamic>;
    _applySeedJson(seedMap);
    await _persist(prefs);
    await syncReminders();
    notifyListeners();
  }

  void _applySeedJson(Map<String, dynamic> map) {
    _applyFullJson(map);
    // Seed default Plan-Your-Day block from the active One Thing if empty.
    if (_dayBlocks.isEmpty && _oneThing.text.isNotEmpty) {
      _dayBlocksDate = todayStr;
      _dayBlocks = [
        DayBlock(
          id: 'blk-seed-1',
          title: _oneThing.text,
          laneId: _oneThing.laneId,
          itemId: _oneThing.itemId,
          durationMinutes: 25,
          startTime: '09:30',
          completed: _oneThing.completed,
        ),
      ];
    }
  }

  void _applyFullJson(Map<String, dynamic> map) {
    final lanesRaw = (map['lanes'] as List<dynamic>? ?? []);
    _lanes = lanesRaw
        .map((e) => ClarityLane.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    _oneThing = OneThing.fromJson(
      Map<String, dynamic>.from(map['one_thing'] as Map? ?? {}),
    );
    _progress = ProgressMetrics.fromJson(
      Map<String, dynamic>.from(map['progress'] as Map? ?? {}),
    );

    final checkinsRaw = (map['checkins'] as List<dynamic>? ?? []);
    _checkins = checkinsRaw
        .map((e) => CheckinEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final habitsMap = Map<String, dynamic>.from(map['habits'] as Map? ?? {});
    final rawHist = Map<String, dynamic>.from(habitsMap['history'] as Map? ?? {});
    _habitHistory = rawHist.map(
      (dateKey, val) => MapEntry(
        dateKey,
        Map<String, dynamic>.from(val as Map? ?? {}).map(
          (hk, hv) => MapEntry(hk, hv == true),
        ),
      ),
    );

    _settings = ReminderSettings.fromJson(
      Map<String, dynamic>.from(map['settings'] as Map? ?? {}),
    );

    final reviewsRaw = (map['weekly_reviews'] as List<dynamic>? ?? []);
    _weeklyReviews = reviewsRaw
        .map((e) =>
            WeeklyReviewEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final curr = Map<String, dynamic>.from(map['curriculum'] as Map? ?? {});
    final chRaw = (curr['chapters'] as List<dynamic>? ?? []);
    _chapters = chRaw.map((c) {
      final chMap = Map<String, dynamic>.from(c as Map);
      final chNum = (chMap['number'] as num?)?.toInt() ?? 0;
      final lessonsRaw = (chMap['lessons'] as List<dynamic>? ?? []);
      return CurriculumChapter(
        number: chNum,
        title: chMap['title'] as String? ?? 'Chapter $chNum',
        lessons: lessonsRaw
            .map((l) => LessonContentCatalog.enrichFromSeed(
                  chapterNumber: chNum,
                  raw: Map<String, dynamic>.from(l as Map),
                ))
            .toList(),
      );
    }).toList();

    final uaRaw = Map<String, dynamic>.from(curr['user_answers'] as Map? ?? {});
    _lessonAnswers = uaRaw.map(
      (k, v) => MapEntry(
        k,
        Map<String, dynamic>.from(v as Map? ?? {}).map(
          (ak, av) => MapEntry(ak, av.toString()),
        ),
      ),
    );

    final rules = Map<String, dynamic>.from(curr['rules'] as Map? ?? {});
    _wordBank = (rules['word_bank'] as List<dynamic>? ?? [])
        .map((e) => LessonWord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    _endOfTunnel = (rules['end_of_tunnel'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    _gateRule = rules['gate_70_percent'] as String? ??
        'No \$150 AWS exam payment until a free timed practice exam scores 70%+.';
    _certTarget = rules['cert_target'] as String? ??
        'AWS Developer – Associate (DVA-C03)';

    final hist = Map<String, dynamic>.from(map['suggestion_history'] as Map? ?? {});
    _skips = Map<String, dynamic>.from(hist['skips'] as Map? ?? {}).map(
      (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
    );
    _lastCompletedLane = hist['last_completed_lane'] as String?;
    _lastCompletedAt = hist['last_completed_at'] as String?;

    final blocksRaw = (map['day_blocks'] as List<dynamic>? ?? []);
    _dayBlocks = blocksRaw
        .map((e) => DayBlock.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    _dayBlocksDate = map['day_blocks_date'] as String? ?? todayStr;
    _todayFocusMinutes = (map['today_focus_minutes'] as num?)?.toInt() ?? 0;
    _todayPomodoros = (map['today_pomodoros'] as num?)?.toInt() ?? 0;
    _todayCompletedTasks = (map['today_completed_tasks'] as num?)?.toInt() ?? 0;
  }

  void _ensureDayBlocksRollover() {
    if (_dayBlocksDate != todayStr) {
      _dayBlocksDate = todayStr;
      _todayFocusMinutes = 0;
      _todayPomodoros = 0;
      _todayCompletedTasks = 0;
      // Keep uncompleted scheduled blocks carried forward cleanly.
      _dayBlocks = _dayBlocks.where((b) => !b.completed).toList();
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'lanes': _lanes.map((l) => l.toJson()).toList(),
      'one_thing': _oneThing.toJson(),
      'progress': _progress.toJson(),
      'checkins': _checkins.map((c) => c.toJson()).toList(),
      'habits': {'history': _habitHistory},
      'settings': _settings.toJson(),
      'weekly_reviews': _weeklyReviews.map((r) => r.toJson()).toList(),
      'curriculum': {
        'chapters': _chapters
            .map((ch) => {
                  'number': ch.number,
                  'title': ch.title,
                  'lesson_count': ch.lessons.length,
                  'lessons': ch.lessons
                      .map((l) => {
                            'number': l.number,
                            'title': l.title,
                            'status': l.status,
                            'completed': l.completed,
                            'quiz_passed': l.quizPassed,
                            if (l.number == 1) ...{
                              'goal': l.goal,
                              'ladder': l.ladder,
                              'why_programs_exist': l.whyExists,
                              'trace': {
                                'language': l.codeLanguage,
                                'code': l.codeSnippet,
                                'explanation': l.codeExplanation,
                              },
                              'four_things': l.fourThings,
                              'the_trap': l.trap,
                              'new_words': l.newWords.map((w) => w.toJson()).toList(),
                              'practice_questions': List.generate(
                                l.practicePrompts.length,
                                (i) => {'num': i + 1, 'question': l.practicePrompts[i]},
                              ),
                            },
                          })
                      .toList(),
                })
            .toList(),
        'user_answers': _lessonAnswers,
        'rules': {
          'word_bank': _wordBank.map((w) => w.toJson()).toList(),
          'end_of_tunnel': _endOfTunnel,
          'gate_70_percent': _gateRule,
          'cert_target': _certTarget,
        },
      },
      'suggestion_history': {
        'skips': _skips,
        'last_completed_lane': _lastCompletedLane,
        'last_completed_at': _lastCompletedAt,
      },
      'day_blocks': _dayBlocks.map((b) => b.toJson()).toList(),
      'day_blocks_date': _dayBlocksDate,
      'today_focus_minutes': _todayFocusMinutes,
      'today_pomodoros': _todayPomodoros,
      'today_completed_tasks': _todayCompletedTasks,
    };
  }

  Future<void> _persist([SharedPreferences? overridePrefs]) async {
    final prefs = overridePrefs ?? _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(toJson()));
  }

  String _genId(String prefix) {
    final r = math.Random().nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '$prefix-${now.millisecondsSinceEpoch.toRadixString(36)}-$r';
  }

  // ---------------- Lane & Item Mutations ----------------

  ClarityLane? laneById(String laneId) {
    for (final l in _lanes) {
      if (l.id == laneId) return l;
    }
    return null;
  }

  Future<void> toggleLaneItem(String laneId, String itemId) async {
    final laneIdx = _lanes.indexWhere((l) => l.id == laneId);
    if (laneIdx == -1) return;
    final lane = _lanes[laneIdx];
    final itemIdx = lane.items.indexWhere((i) => i.id == itemId);
    if (itemIdx == -1) return;

    final item = lane.items[itemIdx];
    final items = List<LaneItem>.from(lane.items);

    if (item.status == ItemStatus.done) {
      items[itemIdx] = item.copyWith(
        status: ItemStatus.next,
        clearCompletedAt: true,
      );
    } else {
      items[itemIdx] = item.copyWith(
        status: ItemStatus.done,
        completedAt: todayStr,
      );
      _lastCompletedLane = laneId;
      _lastCompletedAt = todayStr;
      _todayCompletedTasks += 1;
      _skips.remove(itemId);

      // Google-Tasks recurrence model from PC app.py
      if (item.recurring == 'weigh_in' || item.recurring == 'workout') {
        final hasActive = items.any(
          (other) =>
              other.id != itemId &&
              other.recurring == item.recurring &&
              other.status == ItemStatus.next,
        );
        if (!hasActive) {
          final nextDate = _nextRecurringDate(item.recurring!);
          items.add(_buildRecurringReplacement(item.recurring!, nextDate));
        }
      }
    }

    _lanes[laneIdx] = lane.copyWith(items: items);

    // Sync One Thing if linked
    if (_oneThing.itemId == itemId) {
      final isDone = items[itemIdx].status == ItemStatus.done;
      _oneThing = _oneThing.copyWith(
        completed: isDone,
        completedAt: isDone ? todayStr : null,
        clearCompletedAt: !isDone,
      );
    }

    await _persist();
    notifyListeners();
  }

  String _nextRecurringDate(String recurringType) {
    final today = DateTime(now.year, now.month, now.day);
    if (recurringType == 'weigh_in') {
      var daysAhead = (DateTime.monday - today.weekday + 7) % 7;
      if (daysAhead == 0) daysAhead = 7;
      return formatDateYmd(today.add(Duration(days: daysAhead)));
    }
    const workoutWeekdays = {DateTime.monday, DateTime.wednesday, DateTime.friday};
    for (int i = 1; i <= 7; i++) {
      final cand = today.add(Duration(days: i));
      if (workoutWeekdays.contains(cand.weekday)) {
        return formatDateYmd(cand);
      }
    }
    return formatDateYmd(today.add(const Duration(days: 2)));
  }

  LaneItem _buildRecurringReplacement(String recurringType, String nextDate) {
    if (recurringType == 'weigh_in') {
      return LaneItem(
        id: _genId('body'),
        text: 'Weigh in this morning (${_progress.weightCurrent.toStringAsFixed(1)} kg → ${_progress.weightTarget.toStringAsFixed(0)} kg target)',
        status: ItemStatus.next,
        recurring: 'weigh_in',
        details: 'Scheduled for next Monday ($nextDate). Weigh in after waking up.',
      );
    }
    return LaneItem(
      id: _genId('body'),
      text: 'Bodyweight workout — pushups, squats, core. Stop if fatigued or stomach is uneasy.',
      status: ItemStatus.next,
      recurring: 'workout',
      details: 'Scheduled for next workout day ($nextDate). Mon/Wed/Fri.',
    );
  }

  Future<void> addLaneItem(
    String laneId,
    String text, {
    ItemStatus status = ItemStatus.next,
    String details = '',
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final idx = _lanes.indexWhere((l) => l.id == laneId);
    if (idx == -1) return;

    final newItem = LaneItem(
      id: _genId(laneId),
      text: trimmed,
      status: status,
      details: details.trim(),
      completedAt: status == ItemStatus.done ? todayStr : null,
    );
    final items = List<LaneItem>.from(_lanes[idx].items)..add(newItem);
    _lanes[idx] = _lanes[idx].copyWith(items: items);

    await _persist();
    notifyListeners();
  }

  Future<void> updateLaneItem({
    required String laneId,
    required String itemId,
    required String text,
    required String details,
    required ItemStatus status,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final laneIdx = _lanes.indexWhere((l) => l.id == laneId);
    if (laneIdx == -1) return;

    final items = List<LaneItem>.from(_lanes[laneIdx].items);
    final itemIdx = items.indexWhere((i) => i.id == itemId);
    if (itemIdx == -1) return;

    final prev = items[itemIdx];
    String? completedAt = prev.completedAt;
    if (status == ItemStatus.done && prev.status != ItemStatus.done) {
      completedAt = todayStr;
    } else if (status != ItemStatus.done) {
      completedAt = null;
    }

    items[itemIdx] = prev.copyWith(
      text: trimmed,
      details: details.trim(),
      status: status,
      completedAt: completedAt,
      clearCompletedAt: completedAt == null,
    );
    _lanes[laneIdx] = _lanes[laneIdx].copyWith(items: items);

    if (_oneThing.itemId == itemId) {
      _oneThing = _oneThing.copyWith(
        text: trimmed,
        completed: status == ItemStatus.done,
        completedAt: completedAt,
        clearCompletedAt: completedAt == null,
      );
    }

    await _persist();
    notifyListeners();
  }

  Future<void> deleteLaneItem(String laneId, String itemId) async {
    final laneIdx = _lanes.indexWhere((l) => l.id == laneId);
    if (laneIdx == -1) return;
    final items =
        _lanes[laneIdx].items.where((i) => i.id != itemId).toList();
    _lanes[laneIdx] = _lanes[laneIdx].copyWith(items: items);

    if (_oneThing.itemId == itemId) {
      _oneThing = _oneThing.copyWith(
        clearItemId: true,
        text: 'Pick one tangible thing today.',
        completed: false,
        clearCompletedAt: true,
      );
    }

    await _persist();
    notifyListeners();
  }

  Future<void> setItemStatus(
    String laneId,
    String itemId,
    ItemStatus status,
  ) async {
    final lane = laneById(laneId);
    if (lane == null) return;
    final item = lane.items.where((i) => i.id == itemId).firstOrNull;
    if (item == null) return;
    await updateLaneItem(
      laneId: laneId,
      itemId: itemId,
      text: item.text,
      details: item.details,
      status: status,
    );
  }

  // ---------------- One Thing ----------------

  Future<void> setOneThing({
    required String text,
    String? itemId,
    String? laneId,
    String laneTitle = 'Focus',
    String category = 'chain',
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _oneThing = OneThing(
      itemId: itemId,
      laneId: laneId,
      laneTitle: laneTitle,
      category: category,
      text: trimmed,
      setAt: todayStr,
      completed: false,
      note: 'One tangible thing at a time. No stacks. Finish before midnight.',
    );

    await _persist();
    await syncReminders();
    notifyListeners();
  }

  Future<void> toggleOneThingCompleted() async {
    final nextState = !_oneThing.completed;
    _oneThing = _oneThing.copyWith(
      completed: nextState,
      completedAt: nextState ? todayStr : null,
      clearCompletedAt: !nextState,
    );

    if (nextState) {
      _todayCompletedTasks += 1;
    }

    if (_oneThing.laneId != null && _oneThing.itemId != null) {
      final laneIdx = _lanes.indexWhere((l) => l.id == _oneThing.laneId);
      if (laneIdx != -1) {
        final items = List<LaneItem>.from(_lanes[laneIdx].items);
        final itemIdx = items.indexWhere((i) => i.id == _oneThing.itemId);
        if (itemIdx != -1) {
          items[itemIdx] = items[itemIdx].copyWith(
            status: nextState ? ItemStatus.done : ItemStatus.next,
            completedAt: nextState ? todayStr : null,
            clearCompletedAt: !nextState,
          );
          _lanes[laneIdx] = _lanes[laneIdx].copyWith(items: items);
        }
      }
    }

    await _persist();
    notifyListeners();
  }

  // ---------------- Habits ----------------

  bool isHabitDone(String habitKey, String dateStr) {
    return _habitHistory[dateStr]?[habitKey] ?? false;
  }

  int habitStreak(String habitKey) {
    int streak = 0;
    final today = DateTime(now.year, now.month, now.day);
    for (int i = 0; i < 30; i++) {
      final d = formatDateYmd(today.subtract(Duration(days: i)));
      if (isHabitDone(habitKey, d)) {
        streak += 1;
      } else if (i == 0) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  Future<void> toggleHabit(String habitKey, String dateStr) async {
    final dayMap = Map<String, bool>.from(_habitHistory[dateStr] ?? {});
    dayMap[habitKey] = !(dayMap[habitKey] ?? false);
    _habitHistory = Map<String, Map<String, bool>>.from(_habitHistory)
      ..[dateStr] = dayMap;
    await _persist();
    notifyListeners();
  }

  // ---------------- Progress, XP & Streaks ----------------

  Future<void> updateProgress(ProgressMetrics next) async {
    _progress = next;
    await _persist();
    notifyListeners();
  }

  Future<void> addXp(int delta) async {
    final nextXp = math.max(0, _progress.xpCurrent + delta);
    _progress = _progress.copyWith(xpCurrent: nextXp);
    await _persist();
    notifyListeners();
  }

  Future<void> incrementStreak() async {
    final nextStreak = _progress.streakCurrent + 1;
    var bonusXp = 0;
    if (nextStreak > 0 && nextStreak % 7 == 0) {
      bonusXp = 20;
    }
    _progress = _progress.copyWith(
      streakCurrent: nextStreak,
      xpCurrent: _progress.xpCurrent + bonusXp,
    );
    await _persist();
    notifyListeners();
  }

  Future<void> resetStreak() async {
    _progress = _progress.copyWith(streakCurrent: 0);
    await _persist();
    notifyListeners();
  }

  // ---------------- Curriculum & Learning Path ----------------

  List<CurriculumLesson> get allLessons =>
      _chapters.expand((c) => c.lessons).toList();

  CurriculumLesson get activeLesson {
    for (final l in allLessons) {
      if (!l.completed && l.status == 'next') return l;
    }
    for (final l in allLessons) {
      if (!l.completed) return l;
    }
    return allLessons.last;
  }

  int get completedLessonsCount =>
      allLessons.where((l) => l.completed).length;

  /// Completes a lesson + optional Quick Check, awards XP (+10 lesson, +10 quiz,
  /// +20 7-day bonus), updates streak, unlocks the next lesson, and syncs Skill lane.
  Future<int> completeLesson(
    int lessonNumber, {
    required bool passedQuickCheck,
    Map<String, String>? reflectionAnswers,
  }) async {
    int xpEarned = 0;
    bool newlyCompletedLesson = false;
    bool newlyPassedQuiz = false;

    final updatedChapters = <CurriculumChapter>[];
    for (final ch in _chapters) {
      final lessons = <CurriculumLesson>[];
      for (final l in ch.lessons) {
        if (l.number == lessonNumber) {
          if (!l.completed) {
            newlyCompletedLesson = true;
            xpEarned += 10;
          }
          if (passedQuickCheck && !l.quizPassed) {
            newlyPassedQuiz = true;
            xpEarned += 10;
          }
          lessons.add(l.copyWith(
            status: 'taught',
            completed: true,
            quizPassed: l.quizPassed || passedQuickCheck,
          ));
        } else if (l.number == lessonNumber + 1 &&
            l.status == 'locked' &&
            (newlyCompletedLesson || passedQuickCheck)) {
          lessons.add(l.copyWith(status: 'next'));
        } else {
          lessons.add(l);
        }
      }
      updatedChapters.add(CurriculumChapter(
        number: ch.number,
        title: ch.title,
        lessons: lessons,
      ));
    }
    _chapters = updatedChapters;

    if (reflectionAnswers != null && reflectionAnswers.isNotEmpty) {
      _lessonAnswers = Map<String, Map<String, String>>.from(_lessonAnswers)
        ..['lesson_$lessonNumber'] = reflectionAnswers;
    }

    // Add newly learned words to wordBank if missing
    final completedLesson = allLessons
        .where((l) => l.number == lessonNumber)
        .firstOrNull;
    if (completedLesson != null) {
      for (final w in completedLesson.newWords) {
        final exists = _wordBank
            .any((existing) => existing.word.toLowerCase() == w.word.toLowerCase());
        if (!exists && w.word.isNotEmpty) {
          _wordBank = [..._wordBank, w];
        }
      }
    }

    int nextStreak = _progress.streakCurrent;
    if (newlyCompletedLesson || newlyPassedQuiz) {
      nextStreak = math.max(1, _progress.streakCurrent + 1);
      if (nextStreak % 7 == 0) {
        xpEarned += 20;
      }
    }

    _progress = _progress.copyWith(
      xpCurrent: _progress.xpCurrent + xpEarned,
      streakCurrent: nextStreak,
    );

    // Sync Skill lane if Lesson 2 completed
    if (lessonNumber == 2 && (newlyCompletedLesson || newlyPassedQuiz)) {
      final skillIdx = _lanes.indexWhere((l) => l.id == 'skill');
      if (skillIdx != -1) {
        final items = List<LaneItem>.from(_lanes[skillIdx].items);
        final l2Idx = items.indexWhere((i) => i.id == 'skill-next-2');
        if (l2Idx != -1 && items[l2Idx].status != ItemStatus.done) {
          items[l2Idx] = items[l2Idx].copyWith(
            status: ItemStatus.done,
            completedAt: todayStr,
          );
          _lanes[skillIdx] = _lanes[skillIdx].copyWith(items: items);
        }
      }
      if (_oneThing.itemId == 'skill-next-2') {
        _oneThing = _oneThing.copyWith(
          completed: true,
          completedAt: todayStr,
        );
      }
    }

    await _persist();
    await syncReminders();
    notifyListeners();
    return xpEarned;
  }

  // ---------------- Deterministic Smart Suggestion Engine ----------------

  SmartSuggestion computeSmartSuggestion() {
    // Learning Rule i: 3-day habit streak notice
    for (final h in HabitDef.defaults) {
      final st = habitStreak(h.key);
      if (st >= 3 && !isHabitDone(h.key, todayStr)) {
        return SmartSuggestion(
          title: '$st-day streak on ${h.name} — keep it going today.',
          reason: 'Habit consistency: logged $st consecutive days.',
          type: 'habit',
          habitKey: h.key,
          laneId: 'body',
        );
      }
    }

    // Learning Rule g: Lane momentum today
    if (_lastCompletedLane != null && _lastCompletedAt == todayStr) {
      final lastLane = laneById(_lastCompletedLane!);
      if (lastLane != null && lastLane.nextItems.isNotEmpty) {
        final cand = lastLane.nextItems.first;
        final skipCount = _skips[cand.id] ?? 0;
        if (skipCount >= 3) {
          return SmartSuggestion(
            title: "Break '${cand.text}' into smaller step, or park it.",
            reason: 'Skipped $skipCount times in ${lastLane.title}. Reduce friction.',
            type: 'item',
            itemId: cand.id,
            laneId: lastLane.id,
            actionText: 'Park',
          );
        }
        return SmartSuggestion(
          title: cand.text,
          reason: 'Momentum: you just moved ${lastLane.title} forward today.',
          type: 'item',
          itemId: cand.id,
          laneId: lastLane.id,
        );
      }
    }

    // Base Rule a: One Thing is empty or completed
    if (_oneThing.text.trim().isEmpty || _oneThing.completed) {
      for (final lid in [
        'focus',
        'skill',
        'body',
        'money',
        'one_global_app',
        'canada_prep',
        'faith',
      ]) {
        final lane = laneById(lid);
        if (lane != null && lane.nextItems.isNotEmpty) {
          final cand = lane.nextItems.first;
          return SmartSuggestion(
            title: 'Pick one thing: ${cand.text}',
            reason: 'One tangible thing at a time. No stacks.',
            type: 'pick_one_thing',
            itemId: cand.id,
            laneId: lane.id,
          );
        }
      }
    }

    // Base Rule b: Study streak is 0
    if (_progress.streakCurrent == 0) {
      final lesson = activeLesson;
      return SmartSuggestion(
        title: 'Lesson ${lesson.number}: ${lesson.title}',
        reason: 'Study streak is 0 — one short lesson + quick check restarts the chain.',
        type: 'item',
        laneId: 'skill',
      );
    }

    // Base Rule c: Mon / Wed / Fri workout not logged
    const workoutDays = {DateTime.monday, DateTime.wednesday, DateTime.friday};
    if (workoutDays.contains(now.weekday) && !isHabitDone('workout', todayStr)) {
      final body = laneById('body');
      final wItem = body?.nextItems
          .where((i) => i.recurring == 'workout')
          .firstOrNull;
      return SmartSuggestion(
        title: 'Bodyweight workout — pushups, squats, core.',
        reason: 'Scheduled workout day (Mon/Wed/Fri). Never push through illness.',
        type: wItem != null ? 'item' : 'habit',
        itemId: wItem?.id,
        habitKey: 'workout',
        laneId: 'body',
      );
    }

    // Base Rule d: Monday weigh-in
    if (now.weekday == DateTime.monday) {
      final body = laneById('body');
      final weighItem = body?.nextItems
          .where((i) => i.recurring == 'weigh_in')
          .firstOrNull;
      if (weighItem != null) {
        return SmartSuggestion(
          title: weighItem.text,
          reason: 'Monday morning check toward ${_progress.weightTarget.toStringAsFixed(0)} kg.',
          type: 'item',
          itemId: weighItem.id,
          laneId: 'body',
        );
      }
    }

    // Base Rule e: Kepler downloads < 100
    if (_progress.keplerCurrent < 100) {
      final money = laneById('money');
      final kItem = money?.nextItems
          .where((i) => i.text.toLowerCase().contains('kepler'))
          .firstOrNull;
      return SmartSuggestion(
        title:
            'Kepler needs downloads (${_progress.keplerCurrent}/${_progress.keplerTarget}). One Short or post today is the lever.',
        reason: 'Milestone 2 unlocks the second 25,000 ETB payout at 300 downloads.',
        type: kItem != null ? 'item' : 'general',
        itemId: kItem?.id,
        laneId: 'money',
      );
    }

    // Base Rule f: First next step across lanes
    for (final lane in _lanes) {
      if (lane.nextItems.isNotEmpty) {
        final cand = lane.nextItems.first;
        return SmartSuggestion(
          title: cand.text,
          reason: 'Next concrete step in ${lane.title}.',
          type: 'item',
          itemId: cand.id,
          laneId: lane.id,
        );
      }
    }

    return const SmartSuggestion(
      title: 'All queued steps completed!',
      reason: 'All 7 Clarity lanes are caught up.',
      type: 'none',
    );
  }

  Future<void> actOnSuggestion(SmartSuggestion s, String action) async {
    if (action == 'done') {
      if (s.laneId != null && s.itemId != null) {
        await toggleLaneItem(s.laneId!, s.itemId!);
      }
      if (s.habitKey != null && !isHabitDone(s.habitKey!, todayStr)) {
        await toggleHabit(s.habitKey!, todayStr);
      }
    } else if (action == 'skip') {
      if (s.itemId != null) {
        _skips[s.itemId!] = (_skips[s.itemId!] ?? 0) + 1;
        await _persist();
        notifyListeners();
      }
    } else if (action == 'focus') {
      final laneTitle = laneById(s.laneId ?? '')?.title ?? 'Focus';
      await setOneThing(
        text: s.title,
        itemId: s.itemId,
        laneId: s.laneId,
        laneTitle: laneTitle,
      );
    }
  }

  // ---------------- Plan Your Day & Pomodoro ----------------

  Future<void> addDayBlock({
    required String title,
    int durationMinutes = 25,
    String startTime = '09:30',
    String? laneId,
    String? itemId,
  }) async {
    _ensureDayBlocksRollover();
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;

    _dayBlocks = [
      ..._dayBlocks,
      DayBlock(
        id: _genId('blk'),
        title: trimmed,
        laneId: laneId,
        itemId: itemId,
        durationMinutes: durationMinutes,
        startTime: startTime,
        completed: false,
      ),
    ];
    await _persist();
    notifyListeners();
  }

  Future<void> toggleDayBlock(String blockId) async {
    final idx = _dayBlocks.indexWhere((b) => b.id == blockId);
    if (idx == -1) return;
    final b = _dayBlocks[idx];
    final nextDone = !b.completed;
    final updated = List<DayBlock>.from(_dayBlocks);
    updated[idx] = b.copyWith(completed: nextDone);
    _dayBlocks = updated;

    if (nextDone) {
      _todayCompletedTasks += 1;
    }

    if (b.laneId != null && b.itemId != null) {
      final lane = laneById(b.laneId!);
      final item = lane?.items.where((i) => i.id == b.itemId).firstOrNull;
      if (item != null &&
          ((nextDone && item.status != ItemStatus.done) ||
              (!nextDone && item.status == ItemStatus.done))) {
        await toggleLaneItem(b.laneId!, b.itemId!);
        return;
      }
    }

    await _persist();
    notifyListeners();
  }

  Future<void> removeDayBlock(String blockId) async {
    _dayBlocks = _dayBlocks.where((b) => b.id != blockId).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> recordPomodoroSession(int minutes) async {
    _ensureDayBlocksRollover();
    _todayFocusMinutes += minutes;
    _todayPomodoros += 1;
    await _persist();
    notifyListeners();
  }

  // ---------------- Check-ins & Weekly Reviews ----------------

  Future<void> addCheckin({
    required String whatIDid,
    required String howIFeel,
  }) async {
    final w = whatIDid.trim();
    final f = howIFeel.trim();
    if (w.isEmpty && f.isEmpty) return;

    final entry = CheckinEntry(
      id: _genId('checkin'),
      date: todayStr,
      whatIDid: w,
      howIFeel: f,
      createdAt:
          '$todayStr ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      focusMinutes: _todayFocusMinutes,
      tasksCompleted: _todayCompletedTasks,
    );
    _checkins = [entry, ..._checkins];
    await _persist();
    notifyListeners();
  }

  Future<void> deleteCheckin(String id) async {
    _checkins = _checkins.where((c) => c.id != id).toList();
    await _persist();
    notifyListeners();
  }

  List<({LaneItem item, String laneTitle, String laneId})> completedThisWeek() {
    final monday = startOfWeekMonday(now);
    final startStr = formatDateYmd(monday);
    final results = <({LaneItem item, String laneTitle, String laneId})>[];
    for (final lane in _lanes) {
      for (final item in lane.items) {
        if (item.status == ItemStatus.done &&
            item.completedAt != null &&
            item.completedAt!.compareTo(startStr) >= 0) {
          results.add((item: item, laneTitle: lane.title, laneId: lane.id));
        }
      }
    }
    results.sort(
      (a, b) => (b.item.completedAt ?? '').compareTo(a.item.completedAt ?? ''),
    );
    return results;
  }

  int get totalNextSteps =>
      _lanes.fold(0, (sum, l) => sum + l.nextItems.length);

  int get totalParkedSteps =>
      _lanes.fold(0, (sum, l) => sum + l.parkedItems.length);

  List<({LaneItem item, String laneTitle, String laneId})> get allParkedItems {
    final list = <({LaneItem item, String laneTitle, String laneId})>[];
    for (final l in _lanes) {
      for (final i in l.parkedItems) {
        list.add((item: i, laneTitle: l.title, laneId: l.id));
      }
    }
    return list;
  }

  String autoSummaryParagraph() {
    final doneCount = completedThisWeek().length;
    return 'This week: $doneCount step(s) completed. '
        'Active queue holds $totalNextSteps next step(s) across 7 lanes. '
        'Parked list holds $totalParkedSteps item(s) out of the way. '
        'Study streak is ${_progress.streakCurrent} day(s) with '
        '${_progress.xpCurrent} XP (${_progress.xpTier} tier). '
        'Kepler is at ${_progress.keplerCurrent}/${_progress.keplerTarget}, '
        'AdMob is \$${_progress.admobCurrent.toStringAsFixed(2)}/\$${_progress.admobTarget.toStringAsFixed(0)}, '
        'and weight is ${_progress.weightCurrent.toStringAsFixed(1)}/${_progress.weightTarget.toStringAsFixed(1)} kg.';
  }

  ({String headline, String source}) nextWeekFocus() {
    if (_weeklyReviews.isNotEmpty &&
        _weeklyReviews.first.nextWeekPriorities.trim().isNotEmpty) {
      return (
        headline: _weeklyReviews.first.nextWeekPriorities.trim(),
        source: 'Weekly Review Priorities',
      );
    }

    final candidates = [
      (
        name: 'Kepler Downloads',
        ratio: _progress.keplerTarget > 0
            ? _progress.keplerCurrent / _progress.keplerTarget
            : 1.0,
        action:
            'Kepler needs downloads (${_progress.keplerCurrent}/${_progress.keplerTarget}). One Short or post today is the lever.',
      ),
      (
        name: 'AdMob Revenue',
        ratio: _progress.admobTarget > 0
            ? _progress.admobCurrent / _progress.admobTarget
            : 1.0,
        action:
            'AdMob is \$${_progress.admobCurrent.toStringAsFixed(2)}/\$${_progress.admobTarget.toStringAsFixed(0)}. Grow engagement toward the \$50 gate.',
      ),
      (
        name: 'Body Weight',
        ratio: _progress.weightTarget > 50
            ? (_progress.weightCurrent - 50) / (_progress.weightTarget - 50)
            : 1.0,
        action:
            'Body weight is ${_progress.weightCurrent.toStringAsFixed(1)}/${_progress.weightTarget.toStringAsFixed(1)} kg. Keep 5 small Habesha meals + 3x bodyweight workouts.',
      ),
      (
        name: 'Money Goal',
        ratio: _progress.moneyTarget > 0
            ? _progress.moneyCurrent / _progress.moneyTarget
            : 1.0,
        action:
            'Money goal (\$${_progress.moneyCurrent}/\$${_progress.moneyTarget}): keep 2 proposals/week cadence.',
      ),
      (
        name: 'Dart/Flutter XP',
        ratio: _progress.xpTarget > 0
            ? _progress.xpCurrent / _progress.xpTarget
            : 1.0,
        action:
            'Study XP (${_progress.xpCurrent}/${_progress.xpTarget}): finish Lesson ${activeLesson.number} + quick check.',
      ),
    ]..sort((a, b) => a.ratio.compareTo(b.ratio));

    final furthest = candidates.first;
    return (
      headline: furthest.action,
      source: 'Furthest Behind (${furthest.name})',
    );
  }

  Future<void> addWeeklyReview({
    required String whatWorked,
    required String whatDidnt,
    required String nextWeekPriorities,
  }) async {
    if (whatWorked.trim().isEmpty &&
        whatDidnt.trim().isEmpty &&
        nextWeekPriorities.trim().isEmpty) {
      return;
    }
    final entry = WeeklyReviewEntry(
      id: _genId('review'),
      date: todayStr,
      whatWorked: whatWorked.trim(),
      whatDidnt: whatDidnt.trim(),
      nextWeekPriorities: nextWeekPriorities.trim(),
      statsSummary: autoSummaryParagraph(),
      createdAt:
          '$todayStr ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
    );
    _weeklyReviews = [entry, ..._weeklyReviews];
    await _persist();
    notifyListeners();
  }

  Future<void> deleteWeeklyReview(String id) async {
    _weeklyReviews = _weeklyReviews.where((r) => r.id != id).toList();
    await _persist();
    notifyListeners();
  }

  // ---------------- Settings & Reminders ----------------

  Future<void> updateSettings(ReminderSettings next) async {
    _settings = next;
    await _persist();
    await syncReminders();
    notifyListeners();
  }

  Future<void> syncReminders() async {
    await notifications.syncAllReminders(
      settings: _settings,
      oneThingText: _oneThing.text,
      nextLessonTitle: activeLesson.title,
    );
  }
}
