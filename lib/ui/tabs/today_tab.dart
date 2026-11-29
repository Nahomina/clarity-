import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/clarity_models.dart';
import '../../services/clarity_store.dart';
import '../../services/pomodoro_controller.dart';
import '../../theme/clarity_theme.dart';
import '../sheets/clarity_sheets.dart';
import '../widgets/clarity_widgets.dart';

class TodayTab extends StatefulWidget {
  final ClarityStore store;
  final PomodoroController pomodoro;
  final VoidCallback onJumpToLearn;
  final VoidCallback onJumpToSchedule;

  const TodayTab({
    super.key,
    required this.store,
    required this.pomodoro,
    required this.onJumpToLearn,
    required this.onJumpToSchedule,
  });

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  bool _showFullHabitGrid = false;

  String _formattedDate(DateTime d) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${weekdays[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final one = store.oneThing;
    final suggestion = store.computeSmartSuggestion();
    final p = store.progress;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        CupertinoSliverNavigationBar(
          transitionBetweenRoutes: false,
          backgroundColor: ClarityColors.paperBg.withValues(alpha: 0.94),
          border: const Border(
            bottom: BorderSide(color: ClarityColors.border, width: 0.6),
          ),
          largeTitle: Text(
            'Today',
            style: ClarityTypography.largeTitle(),
          ),
          leading: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _formattedDate(store.now),
              style: ClarityTypography.small(
                color: ClarityColors.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          trailing: StreakAndXpHeader(
            streak: p.streakCurrent,
            xp: p.xpCurrent,
            tier: p.xpTier,
            onTapXp: widget.onJumpToLearn,
            onTapBell: () => showRemindersSettingsSheet(context, store),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // 1. THE ONE THING HERO (Things 3 big-type priority)
              _buildOneThingHero(context, store, one),
              const SizedBox(height: 16),

              // 2. SMART NEXT STEP (Deterministic local rule)
              if (suggestion.type != 'none') ...[
                _buildSuggestionCard(context, store, suggestion),
                const SizedBox(height: 18),
              ],

              // 3. TODAY'S CLEAN LIST (Scheduled Blocks + Today's Habits)
              _buildSectionHeader(
                'Today’s Plan',
                trailingLabel: 'Schedule',
                onTapTrailing: widget.onJumpToSchedule,
              ),
              const SizedBox(height: 8),
              if (store.dayBlocks.isEmpty)
                ClarityCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'No time blocks planned yet. Add steps in Plan → Schedule.',
                          style: ClarityTypography.small(),
                        ),
                      ),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        onPressed: () {
                          ClarityHaptics.tap();
                          widget.onJumpToSchedule();
                        },
                        child: const Text(
                          'Plan Day',
                          style: TextStyle(
                            color: ClarityColors.signal,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...store.dayBlocks.map(
                  (blk) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SwipeableTaskRow(
                      itemKey: 'today_blk_${blk.id}',
                      title: blk.title,
                      subtitle: '${blk.startTime} · ${blk.durationMinutes} min',
                      isDone: blk.completed,
                      onToggleDone: () => store.toggleDayBlock(blk.id),
                      trailing: blk.completed
                          ? null
                          : GestureDetector(
                              onTap: () {
                                ClarityHaptics.tap();
                                showPomodoroSheet(
                                  context,
                                  widget.pomodoro,
                                  taskTitle: blk.title,
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: ClarityColors.signalTint,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Focus',
                                  style: ClarityTypography.small(
                                    color: ClarityColors.signal,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),

              const SizedBox(height: 18),

              // 4. DAILY HABITS (Quick pills + expandable 7-day grid)
              _buildSectionHeader(
                'Daily Habits',
                trailingLabel: _showFullHabitGrid ? 'Compact' : '7-Day Grid',
                onTapTrailing: () {
                  ClarityHaptics.tap();
                  setState(() => _showFullHabitGrid = !_showFullHabitGrid);
                },
              ),
              const SizedBox(height: 8),
              if (_showFullHabitGrid)
                HabitWeekGrid(store: store)
              else
                _buildTodayHabitPills(store),

              const SizedBox(height: 20),

              // 5. END-OF-DAY REVIEW (Super Productivity + PC Daily Check-In)
              _buildEndOfDayCard(context, store),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildOneThingHero(
    BuildContext context,
    ClarityStore store,
    OneThing one,
  ) {
    return Dismissible(
      key: ValueKey('one_thing_${one.itemId ?? one.text}_${one.completed}'),
      direction: DismissDirection.startToEnd,
      confirmDismiss: (_) async {
        ClarityHaptics.checkOff();
        await store.toggleOneThingCompleted();
        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: ClarityColors.doneBg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const Icon(CupertinoIcons.check_mark_circled_solid,
                color: ClarityColors.ink),
            const SizedBox(width: 8),
            Text(
              one.completed ? 'Reopen One Thing' : 'Complete One Thing',
              style: ClarityTypography.body(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      child: ClarityCard(
        padding: const EdgeInsets.all(18),
        borderColor: one.completed ? ClarityColors.border : ClarityColors.borderStrong,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'THE ONE THING',
                  style: ClarityTypography.micro(color: ClarityColors.inkMuted),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: ClarityColors.cardRecessed,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    one.laneTitle,
                    style: ClarityTypography.micro(
                      color: ClarityColors.inkSecondary,
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  key: const Key('btn_change_one_thing'),
                  onTap: () {
                    ClarityHaptics.tap();
                    showOneThingPickerSheet(context, store);
                  },
                  child: Text(
                    'Change',
                    style: ClarityTypography.small(
                      color: ClarityColors.signal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: ClarityCheckCircle(
                    key: const Key('one_thing_checkbox'),
                    checked: one.completed,
                    size: 28,
                    onTap: () => store.toggleOneThingCompleted(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    one.text,
                    key: const Key('one_thing_text'),
                    style: ClarityTypography.oneThingHero(
                      completed: one.completed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Swipe right to check off · Before midnight',
                    style: ClarityTypography.small(fontWeight: FontWeight.w400),
                  ),
                ),
                CupertinoButton(
                  key: const Key('btn_focus_one_thing'),
                  color: ClarityColors.signal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: const Size(0, 34),
                  borderRadius: BorderRadius.circular(10),
                  onPressed: () {
                    ClarityHaptics.tap();
                    showPomodoroSheet(
                      context,
                      widget.pomodoro,
                      taskTitle: one.text,
                    );
                  },
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.timer, size: 15, color: Colors.white),
                      SizedBox(width: 5),
                      Text(
                        'Focus',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionCard(
    BuildContext context,
    ClarityStore store,
    SmartSuggestion s,
  ) {
    return ClarityCard(
      color: ClarityColors.cardRecessed,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('SUGGESTED NEXT', style: ClarityTypography.micro()),
              const Spacer(),
              if (s.laneId != null)
                Text(
                  s.laneId!.replaceAll('_', ' ').toUpperCase(),
                  style: ClarityTypography.micro(),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.title,
            style: ClarityTypography.body(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 3),
          Text(s.reason, style: ClarityTypography.small()),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (s.itemId != null || s.habitKey != null)
                _smallSignalAction(
                  s.actionText ?? 'Mark Done',
                  () => store.actOnSuggestion(s, 'done'),
                ),
              _smallSignalAction(
                'Make One Thing',
                () => store.actOnSuggestion(s, 'focus'),
              ),
              if (s.itemId != null)
                GestureDetector(
                  onTap: () {
                    ClarityHaptics.tap();
                    store.actOnSuggestion(s, 'skip');
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 4),
                    child: Text(
                      'Skip',
                      style: ClarityTypography.small(
                        color: ClarityColors.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _smallSignalAction(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        ClarityHaptics.checkOff();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: ClarityColors.signalTint,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ClarityColors.signalBorder),
        ),
        child: Text(
          label,
          style: ClarityTypography.small(
            color: ClarityColors.signal,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildTodayHabitPills(ClarityStore store) {
    return ClarityCard(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: HabitDef.defaults.map((h) {
          final done = store.isHabitDone(h.key, store.todayStr);
          return GestureDetector(
            key: Key('today_habit_${h.key}'),
            onTap: () {
              ClarityHaptics.checkOff();
              store.toggleHabit(h.key, store.todayStr);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: done ? ClarityColors.doneInk : ClarityColors.cardRecessed,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: done ? ClarityColors.doneInk : ClarityColors.signalBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    done
                        ? CupertinoIcons.check_mark_circled_solid
                        : CupertinoIcons.circle,
                    size: 16,
                    color: done ? ClarityColors.card : ClarityColors.signal,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    h.shortName,
                    style: ClarityTypography.small(
                      color: done ? ClarityColors.card : ClarityColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEndOfDayCard(BuildContext context, ClarityStore store) {
    final latest = store.checkins.isNotEmpty ? store.checkins.first : null;
    return ClarityCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('End-of-Day Review',
                        style: ClarityTypography.sectionTitle()),
                    Text(
                      '${store.todayCompletedTasks} steps done · ${store.todayFocusMinutes}m focused today',
                      style: ClarityTypography.small(),
                    ),
                  ],
                ),
              ),
              CupertinoButton(
                key: const Key('btn_open_eod_review'),
                color: ClarityColors.signal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: const Size(0, 34),
                borderRadius: BorderRadius.circular(10),
                onPressed: () {
                  ClarityHaptics.tap();
                  showEndOfDayReviewSheet(context, store);
                },
                child: const Text(
                  'Log Day',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (latest != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: ClarityColors.border),
            const SizedBox(height: 8),
            Text(
              'Last log (${latest.date}): ${latest.whatIDid} · Felt ${latest.howIFeel}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ClarityTypography.small(color: ClarityColors.inkSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title, {
    String? trailingLabel,
    VoidCallback? onTapTrailing,
  }) {
    return Row(
      children: [
        Expanded(child: Text(title, style: ClarityTypography.sectionTitle())),
        if (trailingLabel != null && onTapTrailing != null)
          GestureDetector(
            onTap: () {
              ClarityHaptics.tap();
              onTapTrailing();
            },
            child: Text(
              trailingLabel,
              style: ClarityTypography.small(
                color: ClarityColors.signal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
