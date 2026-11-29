import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'services/clarity_store.dart';
import 'services/pomodoro_controller.dart';
import 'theme/clarity_theme.dart';
import 'ui/sheets/clarity_sheets.dart';
import 'ui/tabs/learn_tab.dart';
import 'ui/tabs/plan_tab.dart';
import 'ui/tabs/today_tab.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = ClarityStore();
  await store.init();
  // Schedule local reminders without blocking cold start.
  store.syncReminders();
  runApp(ClarityApp(store: store));
}

class ClarityApp extends StatelessWidget {
  final ClarityStore store;

  const ClarityApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clarity',
      debugShowCheckedModeBanner: false,
      theme: buildClarityTheme(),
      home: ClarityShell(store: store),
    );
  }
}

class ClarityShell extends StatefulWidget {
  final ClarityStore store;

  const ClarityShell({super.key, required this.store});

  @override
  State<ClarityShell> createState() => _ClarityShellState();
}

class _ClarityShellState extends State<ClarityShell> {
  int _tabIndex = 0;
  PlanSegment _planSegment = PlanSegment.lanes;
  late final PomodoroController _pomodoro;

  @override
  void initState() {
    super.initState();
    _pomodoro = PomodoroController(store: widget.store);
  }

  @override
  void dispose() {
    _pomodoro.dispose();
    super.dispose();
  }

  void _goToLearn() {
    ClarityHaptics.tap();
    setState(() => _tabIndex = 1);
  }

  void _goToSchedule() {
    ClarityHaptics.tap();
    setState(() {
      _planSegment = PlanSegment.schedule;
      _tabIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, _pomodoro]),
      builder: (context, _) {
        if (!widget.store.isLoaded) {
          return const Scaffold(
            backgroundColor: ClarityColors.paperBg,
            body: Center(child: CupertinoActivityIndicator()),
          );
        }

        final pages = [
          TodayTab(
            store: widget.store,
            pomodoro: _pomodoro,
            onJumpToLearn: _goToLearn,
            onJumpToSchedule: _goToSchedule,
          ),
          LearnTab(store: widget.store),
          PlanTab(
            store: widget.store,
            pomodoro: _pomodoro,
            initialSegment: _planSegment,
          ),
        ];

        return Scaffold(
          backgroundColor: ClarityColors.paperBg,
          body: Column(
            children: [
              // Active Focus Timer mini-banner across tabs when running
              if (_pomodoro.isRunning || _pomodoro.lastCompletedAlert != null)
                SafeArea(
                  bottom: false,
                  child: GestureDetector(
                    onTap: () => showPomodoroSheet(context, _pomodoro),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      color: ClarityColors.signal,
                      child: Row(
                        children: [
                          const Icon(CupertinoIcons.timer,
                              color: Colors.white, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _pomodoro.lastCompletedAlert ??
                                  'Focus ${_pomodoro.formattedRemaining} · ${_pomodoro.taskTitle}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Text(
                            'Open',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: _tabIndex,
                  children: pages,
                ),
              ),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: ClarityColors.card,
              border: Border(
                top: BorderSide(color: ClarityColors.border, width: 0.7),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 58,
                child: Row(
                  children: [
                    _tabItem(
                      index: 0,
                      icon: CupertinoIcons.sun_max,
                      activeIcon: CupertinoIcons.sun_max_fill,
                      label: 'Today',
                    ),
                    _tabItem(
                      index: 1,
                      icon: CupertinoIcons.map,
                      activeIcon: CupertinoIcons.map_fill,
                      label: 'Learn',
                    ),
                    _tabItem(
                      index: 2,
                      icon: CupertinoIcons.square_grid_2x2,
                      activeIcon: CupertinoIcons.square_grid_2x2_fill,
                      label: 'Plan',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tabItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final active = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        key: Key('tab_$label'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_tabIndex != index) {
            ClarityHaptics.tap();
            setState(() => _tabIndex = index);
          }
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              active ? activeIcon : icon,
              size: 22,
              color: active ? ClarityColors.signal : ClarityColors.inkMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? ClarityColors.signal : ClarityColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
