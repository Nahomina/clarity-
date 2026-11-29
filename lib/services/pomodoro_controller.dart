import 'dart:async';

import 'package:flutter/foundation.dart';

import 'clarity_store.dart';

enum PomodoroPhase { focus, shortBreak, longBreak }

class PomodoroController extends ChangeNotifier {
  final ClarityStore store;

  Timer? _timer;
  PomodoroPhase _phase = PomodoroPhase.focus;
  int _focusDurationMinutes = 25;
  final int _breakDurationMinutes = 5;
  int _remainingSeconds = 25 * 60;
  bool _isRunning = false;
  DateTime? _targetEndAt;
  String _taskTitle = '';
  int _sessionsCompletedInCycle = 0;
  String? _lastCompletedAlert;

  PomodoroController({required this.store});

  PomodoroPhase get phase => _phase;
  int get focusDurationMinutes => _focusDurationMinutes;
  int get breakDurationMinutes => _breakDurationMinutes;
  int get remainingSeconds => _remainingSeconds;
  bool get isRunning => _isRunning;
  String get taskTitle =>
      _taskTitle.isNotEmpty ? _taskTitle : store.oneThing.text;
  String? get lastCompletedAlert => _lastCompletedAlert;

  int get totalPhaseSeconds {
    switch (_phase) {
      case PomodoroPhase.focus:
        return _focusDurationMinutes * 60;
      case PomodoroPhase.shortBreak:
        return _breakDurationMinutes * 60;
      case PomodoroPhase.longBreak:
        return 15 * 60;
    }
  }

  double get progress {
    final total = totalPhaseSeconds;
    if (total <= 0) return 0;
    return (1.0 - (_remainingSeconds / total)).clamp(0.0, 1.0);
  }

  String get formattedRemaining {
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void clearAlert() {
    _lastCompletedAlert = null;
    notifyListeners();
  }

  void setTask(String title) {
    _taskTitle = title.trim();
    notifyListeners();
  }

  void setFocusMinutes(int minutes) {
    if (_isRunning) return;
    _focusDurationMinutes = minutes;
    if (_phase == PomodoroPhase.focus) {
      _remainingSeconds = minutes * 60;
    }
    notifyListeners();
  }

  void start({String? forTask}) {
    if (forTask != null && forTask.trim().isNotEmpty) {
      _taskTitle = forTask.trim();
    }
    if (_isRunning) return;
    _isRunning = true;
    _targetEndAt = DateTime.now().add(Duration(seconds: _remainingSeconds));

    store.notifications.schedulePomodoroReminder(
      secondsFromNow: _remainingSeconds,
      isBreakPhase: _phase != PomodoroPhase.focus,
    );

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  void pause() {
    if (!_isRunning) return;
    _syncFromWallClock();
    _isRunning = false;
    _targetEndAt = null;
    _timer?.cancel();
    _timer = null;
    store.notifications.cancelPomodoroReminder();
    notifyListeners();
  }

  void reset() {
    _isRunning = false;
    _targetEndAt = null;
    _timer?.cancel();
    _timer = null;
    _remainingSeconds = totalPhaseSeconds;
    store.notifications.cancelPomodoroReminder();
    notifyListeners();
  }

  void switchPhase(PomodoroPhase nextPhase) {
    _isRunning = false;
    _targetEndAt = null;
    _timer?.cancel();
    _timer = null;
    _phase = nextPhase;
    _remainingSeconds = totalPhaseSeconds;
    store.notifications.cancelPomodoroReminder();
    notifyListeners();
  }

  Future<void> completeCurrentPhaseNow() async {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _targetEndAt = null;
    await store.notifications.cancelPomodoroReminder();
    await _handlePhaseFinished();
  }

  void _tick() {
    _syncFromWallClock();
    if (_remainingSeconds <= 0) {
      _timer?.cancel();
      _timer = null;
      _isRunning = false;
      _targetEndAt = null;
      _handlePhaseFinished();
    } else {
      notifyListeners();
    }
  }

  void _syncFromWallClock() {
    if (_targetEndAt == null) return;
    final diff = _targetEndAt!.difference(DateTime.now()).inSeconds;
    _remainingSeconds = diff < 0 ? 0 : diff;
  }

  Future<void> _handlePhaseFinished() async {
    if (_phase == PomodoroPhase.focus) {
      _sessionsCompletedInCycle += 1;
      await store.recordPomodoroSession(_focusDurationMinutes);
      final isLong = _sessionsCompletedInCycle % 4 == 0;
      _phase = isLong ? PomodoroPhase.longBreak : PomodoroPhase.shortBreak;
      _remainingSeconds = totalPhaseSeconds;
      _lastCompletedAlert = isLong
          ? 'Focus block complete! Take a 15-min long break.'
          : 'Focus block complete! Take a $_breakDurationMinutes-min break — stretch & drink water.';
    } else {
      _phase = PomodoroPhase.focus;
      _remainingSeconds = totalPhaseSeconds;
      _lastCompletedAlert = 'Break complete! Ready for your next focus block.';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
