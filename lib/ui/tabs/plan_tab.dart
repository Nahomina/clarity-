import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/clarity_models.dart';
import '../../services/clarity_store.dart';
import '../../services/pomodoro_controller.dart';
import '../../theme/clarity_theme.dart';
import '../sheets/clarity_sheets.dart';
import '../widgets/clarity_widgets.dart';

enum PlanSegment { lanes, schedule, summary }

class PlanTab extends StatefulWidget {
  final ClarityStore store;
  final PomodoroController pomodoro;
  final PlanSegment initialSegment;

  const PlanTab({
    super.key,
    required this.store,
    required this.pomodoro,
    this.initialSegment = PlanSegment.lanes,
  });

  @override
  State<PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends State<PlanTab> {
  late PlanSegment _segment;

  // Weekly review form controllers
  final _workedCtrl = TextEditingController();
  final _didntCtrl = TextEditingController();
  final _prioritiesCtrl = TextEditingController();
  final _quickParkCtrl = TextEditingController();
  final String _quickParkLaneId = 'focus';

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment;
  }

  @override
  void didUpdateWidget(covariant PlanTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSegment != widget.initialSegment) {
      setState(() => _segment = widget.initialSegment);
    }
  }

  @override
  void dispose() {
    _workedCtrl.dispose();
    _didntCtrl.dispose();
    _prioritiesCtrl.dispose();
    _quickParkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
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
          largeTitle: Text('Plan', style: ClarityTypography.largeTitle()),
          trailing: StreakAndXpHeader(
            streak: p.streakCurrent,
            xp: p.xpCurrent,
            tier: p.xpTier,
            onTapBell: () => showRemindersSettingsSheet(context, store),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: CupertinoSlidingSegmentedControl<PlanSegment>(
              groupValue: _segment,
              thumbColor: ClarityColors.card,
              backgroundColor: ClarityColors.cardRecessed,
              children: const {
                PlanSegment.lanes: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text('7 Lanes', style: TextStyle(fontSize: 13)),
                ),
                PlanSegment.schedule: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text('Schedule', style: TextStyle(fontSize: 13)),
                ),
                PlanSegment.summary: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text('Summary', style: TextStyle(fontSize: 13)),
                ),
              },
              onValueChanged: (v) {
                if (v != null) {
                  ClarityHaptics.tap();
                  setState(() => _segment = v);
                }
              },
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          sliver: SliverList(
            delegate: SliverChildListDelegate(
              switch (_segment) {
                PlanSegment.lanes => _buildLanesView(context, store),
                PlanSegment.schedule => _buildScheduleView(context, store),
                PlanSegment.summary => _buildSummaryView(context, store),
              },
            ),
          ),
        ),
      ],
    );
  }

  // ---------------- 1. SEVEN CLARITY LANES ----------------

  List<Widget> _buildLanesView(BuildContext context, ClarityStore store) {
    final p = store.progress;
    final groups = [
      ('ground', 'Ground', 'Holds everything up'),
      ('chain', 'The Chain', 'Each unlocks the next'),
      ('horizon', 'Horizons', 'Low heat, not weights'),
    ];

    return [
      // Progress Numbers compact strip
      Row(
        children: [
          Expanded(
            child: Text('Real Numbers', style: ClarityTypography.sectionTitle()),
          ),
          GestureDetector(
            onTap: () {
              ClarityHaptics.tap();
              showProgressNumbersSheet(context, store);
            },
            child: Text(
              'Edit',
              style: ClarityTypography.small(
                color: ClarityColors.signal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.2,
        children: [
          _metricMiniCard(
            'Kepler',
            '${p.keplerCurrent} / ${p.keplerTarget}',
            p.keplerTarget > 0 ? p.keplerCurrent / p.keplerTarget : 0,
            () => showProgressNumbersSheet(context, store),
          ),
          _metricMiniCard(
            'AdMob',
            '\$${p.admobCurrent.toStringAsFixed(2)} / \$${p.admobTarget.toStringAsFixed(0)}',
            p.admobTarget > 0 ? p.admobCurrent / p.admobTarget : 0,
            () => showProgressNumbersSheet(context, store),
          ),
          _metricMiniCard(
            'Weight',
            '${p.weightCurrent.toStringAsFixed(1)} / ${p.weightTarget.toStringAsFixed(0)} kg',
            ((p.weightCurrent - 50) / (p.weightTarget - 50)).clamp(0.0, 1.0),
            () => showProgressNumbersSheet(context, store),
          ),
          _metricMiniCard(
            'Money Goal',
            '\$${p.moneyCurrent} / \$${p.moneyTarget}',
            p.moneyTarget > 0 ? p.moneyCurrent / p.moneyTarget : 0,
            () => showProgressNumbersSheet(context, store),
          ),
        ],
      ),
      const SizedBox(height: 18),

      for (final (catId, title, subtitle) in groups) ...[
        Text(
          '${title.toUpperCase()} · ${subtitle.toUpperCase()}',
          style: ClarityTypography.micro(),
        ),
        const SizedBox(height: 8),
        ...store.lanes.where((l) => l.category == catId).map(
              (lane) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildLaneOverviewCard(context, store, lane),
              ),
            ),
        const SizedBox(height: 10),
      ],
    ];
  }

  Widget _metricMiniCard(
    String label,
    String value,
    double ratio,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: () {
        ClarityHaptics.tap();
        onTap();
      },
      child: ClarityCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: ClarityTypography.micro()),
            Text(
              value,
              style: ClarityTypography.body(fontWeight: FontWeight.w700),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio.clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: ClarityColors.cardRecessed,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(ClarityColors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLaneOverviewCard(
    BuildContext context,
    ClarityStore store,
    ClarityLane lane,
  ) {
    final topNext = lane.nextItems.isNotEmpty ? lane.nextItems.first.text : null;

    return GestureDetector(
      key: Key('lane_card_${lane.id}'),
      onTap: () {
        ClarityHaptics.tap();
        Navigator.of(context).push(
          CupertinoPageRoute(
            builder: (_) => LaneDetailScreen(
              store: store,
              laneId: lane.id,
              pomodoro: widget.pomodoro,
            ),
          ),
        );
      },
      child: ClarityCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${lane.order}. ${lane.title}',
                    style: ClarityTypography.sectionTitle(),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  CupertinoIcons.chevron_right,
                  size: 15,
                  color: ClarityColors.signal,
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              '${lane.nextItems.length} next · ${lane.doneItems.length} done · ${lane.parkedItems.length} parked',
              style: ClarityTypography.small(),
            ),
            if (topNext != null) ...[
              const SizedBox(height: 6),
              Text(
                'Next: $topNext',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ClarityTypography.small(color: ClarityColors.inkSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------- 2. SUPER PRODUCTIVITY PLAN-YOUR-DAY SCHEDULE ----------------

  List<Widget> _buildScheduleView(BuildContext context, ClarityStore store) {
    final totalPlanned =
        store.dayBlocks.fold<int>(0, (s, b) => s + b.durationMinutes);

    return [
      // Pomodoro Focus Mode Hero
      ListenableBuilder(
        listenable: widget.pomodoro,
        builder: (ctx, _) {
          final pomo = widget.pomodoro;
          return ClarityCard(
            color: ClarityColors.cardRecessed,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('FOCUS MODE · POMODORO',
                          style: ClarityTypography.micro()),
                      const SizedBox(height: 3),
                      Text(
                        pomo.isRunning
                            ? '${pomo.formattedRemaining} · ${pomo.taskTitle}'
                            : '${pomo.focusDurationMinutes}m work / ${pomo.breakDurationMinutes}m break',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ClarityTypography.body(
                            fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${store.todayPomodoros} sessions · ${store.todayFocusMinutes}m focused today',
                        style: ClarityTypography.small(),
                      ),
                    ],
                  ),
                ),
                CupertinoButton(
                  key: const Key('btn_schedule_open_pomodoro'),
                  color: ClarityColors.signal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: const Size(0, 36),
                  borderRadius: BorderRadius.circular(10),
                  onPressed: () {
                    ClarityHaptics.tap();
                    showPomodoroSheet(context, pomo);
                  },
                  child: Text(
                    pomo.isRunning ? 'Open Timer' : 'Start Focus',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      const SizedBox(height: 16),

      Row(
        children: [
          Expanded(
            child: Text(
              'Plan Your Day ($totalPlanned min)',
              style: ClarityTypography.sectionTitle(),
            ),
          ),
          GestureDetector(
            key: const Key('btn_add_day_block'),
            onTap: () {
              ClarityHaptics.tap();
              _showAddDayBlockSheet(context, store);
            },
            child: Text(
              '+ Add Block',
              style: ClarityTypography.small(
                color: ClarityColors.signal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),

      if (store.dayBlocks.isEmpty)
        ClarityCard(
          child: Text(
            'Pick 2–3 concrete blocks for today so your day has clear time boundaries before midnight.',
            style: ClarityTypography.small(),
          ),
        )
      else
        ...store.dayBlocks.map(
          (blk) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SwipeableTaskRow(
              itemKey: 'sched_${blk.id}',
              title: blk.title,
              subtitle: '${blk.startTime} · ${blk.durationMinutes} min',
              isDone: blk.completed,
              onToggleDone: () => store.toggleDayBlock(blk.id),
              onSwipeParkOrActivate: () => store.removeDayBlock(blk.id),
              trailing: GestureDetector(
                onTap: () {
                  ClarityHaptics.tap();
                  widget.pomodoro.setFocusMinutes(blk.durationMinutes);
                  showPomodoroSheet(
                    context,
                    widget.pomodoro,
                    taskTitle: blk.title,
                  );
                },
                child: const Icon(
                  CupertinoIcons.play_circle_fill,
                  color: ClarityColors.signal,
                  size: 26,
                ),
              ),
            ),
          ),
        ),
    ];
  }

  Future<void> _showAddDayBlockSheet(
    BuildContext context,
    ClarityStore store,
  ) {
    final titleCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '10:00');
    int duration = 25;

    final nextCandidates = <({LaneItem item, ClarityLane lane})>[];
    for (final l in store.lanes) {
      for (final i in l.nextItems) {
        nextCandidates.add((item: i, lane: l));
      }
    }

    return showClaritySheet(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => ClaritySheetWrapper(
          title: 'Add Time Block',
          subtitle: 'Schedule a step into today',
          child: ListView(
            padding: const EdgeInsets.all(16),
            shrinkWrap: true,
            children: [
              CupertinoTextField(
                controller: titleCtrl,
                placeholder: 'Task title...',
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: ClarityColors.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ClarityColors.border),
                ),
                style: ClarityTypography.body(),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: CupertinoTextField(
                      controller: timeCtrl,
                      placeholder: '10:00',
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: ClarityColors.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: ClarityColors.border),
                      ),
                      style: ClarityTypography.body(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ...[15, 25, 45].map(
                    (m) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: GestureDetector(
                        onTap: () => setState(() => duration = m),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: duration == m
                                ? ClarityColors.signalTint
                                : ClarityColors.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: duration == m
                                  ? ClarityColors.signal
                                  : ClarityColors.border,
                            ),
                          ),
                          child: Text(
                            '${m}m',
                            style: ClarityTypography.small(
                              color: duration == m
                                  ? ClarityColors.signal
                                  : ClarityColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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
                  color: ClarityColors.signal,
                  borderRadius: BorderRadius.circular(10),
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    ClarityHaptics.checkOff();
                    await store.addDayBlock(
                      title: titleCtrl.text,
                      durationMinutes: duration,
                      startTime: timeCtrl.text.trim().isEmpty
                          ? '10:00'
                          : timeCtrl.text.trim(),
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text(
                    'Add to Schedule',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('OR PICK FROM NEXT STEPS', style: ClarityTypography.micro()),
              const SizedBox(height: 8),
              ...nextCandidates.take(12).map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: GestureDetector(
                        onTap: () async {
                          ClarityHaptics.checkOff();
                          await store.addDayBlock(
                            title: c.item.text,
                            durationMinutes: duration,
                            startTime: timeCtrl.text.trim().isEmpty
                                ? '10:00'
                                : timeCtrl.text.trim(),
                            laneId: c.lane.id,
                            itemId: c.item.id,
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        child: ClarityCard(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${c.lane.title}: ${c.item.text}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: ClarityTypography.small(
                                      color: ClarityColors.ink),
                                ),
                              ),
                              const Icon(CupertinoIcons.add_circled,
                                  color: ClarityColors.signal, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- 3. PC CLARITY SUMMARY & WEEKLY REVIEW ----------------

  List<Widget> _buildSummaryView(BuildContext context, ClarityStore store) {
    final nextFocus = store.nextWeekFocus();
    final completed = store.completedThisWeek();
    final parked = store.allParkedItems;

    return [
      ClarityCard(
        color: ClarityColors.cardRecessed,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text("NEXT WEEK'S FOCUS", style: ClarityTypography.micro()),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nextFocus.source,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: ClarityTypography.micro(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              nextFocus.headline,
              style: ClarityTypography.body(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),

      ClarityCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('THIS WEEK AT A GLANCE', style: ClarityTypography.micro()),
            const SizedBox(height: 6),
            Text(store.autoSummaryParagraph(), style: ClarityTypography.body()),
          ],
        ),
      ),
      const SizedBox(height: 14),

      Text(
        'STEPS COMPLETED THIS WEEK (${completed.length})',
        style: ClarityTypography.micro(),
      ),
      const SizedBox(height: 6),
      if (completed.isEmpty)
        ClarityCard(
          child: Text('No steps completed yet this week.',
              style: ClarityTypography.small()),
        )
      else
        ...completed.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ClarityCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.laneTitle.toUpperCase()} · ${entry.item.completedAt ?? ''}',
                    style: ClarityTypography.micro(),
                  ),
                  const SizedBox(height: 2),
                  Text(entry.item.text, style: ClarityTypography.body()),
                ],
              ),
            ),
          ),
        ),

      const SizedBox(height: 16),

      // Structured Weekly Review (Notion Model)
      ClarityCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Weekly Review', style: ClarityTypography.sectionTitle()),
            const SizedBox(height: 8),
            _reviewField('1. What worked this week', _workedCtrl),
            const SizedBox(height: 8),
            _reviewField('2. What didn’t work', _didntCtrl),
            const SizedBox(height: 8),
            _reviewField('3. Next week’s 3 priorities', _prioritiesCtrl),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                color: ClarityColors.signal,
                borderRadius: BorderRadius.circular(10),
                onPressed: () async {
                  if (_workedCtrl.text.trim().isEmpty &&
                      _didntCtrl.text.trim().isEmpty &&
                      _prioritiesCtrl.text.trim().isEmpty) {
                    return;
                  }
                  ClarityHaptics.success();
                  await store.addWeeklyReview(
                    whatWorked: _workedCtrl.text,
                    whatDidnt: _didntCtrl.text,
                    nextWeekPriorities: _prioritiesCtrl.text,
                  );
                  _workedCtrl.clear();
                  _didntCtrl.clear();
                  _prioritiesCtrl.clear();
                },
                child: const Text(
                  'Save Weekly Review',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),

      if (store.weeklyReviews.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text('PAST WEEKLY REVIEWS (${store.weeklyReviews.length})',
            style: ClarityTypography.micro()),
        const SizedBox(height: 6),
        ...store.weeklyReviews.map(
          (r) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ClarityCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.date, style: ClarityTypography.micro()),
                  if (r.whatWorked.isNotEmpty)
                    Text('✓ ${r.whatWorked}', style: ClarityTypography.small(color: ClarityColors.ink)),
                  if (r.whatDidnt.isNotEmpty)
                    Text('! ${r.whatDidnt}', style: ClarityTypography.small(color: ClarityColors.inkSecondary)),
                  if (r.nextWeekPriorities.isNotEmpty)
                    Text('→ ${r.nextWeekPriorities}', style: ClarityTypography.small(color: ClarityColors.ink, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ),
      ],

      const SizedBox(height: 16),

      // Global Parked List + Quick Park
      Text('PARKED IDEAS (${parked.length})', style: ClarityTypography.micro()),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: CupertinoTextField(
              controller: _quickParkCtrl,
              placeholder: 'Distracted by an idea? Park it...',
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            borderRadius: BorderRadius.circular(10),
            onPressed: () async {
              final t = _quickParkCtrl.text.trim();
              if (t.isEmpty) return;
              ClarityHaptics.tap();
              await store.addLaneItem(_quickParkLaneId, t,
                  status: ItemStatus.parked);
              _quickParkCtrl.clear();
            },
            child: const Text(
              'Park',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      ...parked.map(
        (pItem) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: SwipeableTaskRow(
            itemKey: 'global_park_${pItem.item.id}',
            title: pItem.item.text,
            tag: pItem.laneTitle,
            subtitle: pItem.item.details,
            isDone: false,
            isParked: true,
            onToggleDone: () =>
                store.toggleLaneItem(pItem.laneId, pItem.item.id),
            onSwipeParkOrActivate: () =>
                store.setItemStatus(pItem.laneId, pItem.item.id, ItemStatus.next),
          ),
        ),
      ),
    ];
  }

  Widget _reviewField(String label, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: ClarityTypography.small(
                color: ClarityColors.ink, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        CupertinoTextField(
          controller: ctrl,
          maxLines: 2,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: ClarityColors.paperBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ClarityColors.border),
          ),
          style: ClarityTypography.body(),
        ),
      ],
    );
  }
}

/// Detail screen for each of the 7 Clarity Lanes (Next / Done / Parked / Habit Grid / Material).
class LaneDetailScreen extends StatefulWidget {
  final ClarityStore store;
  final String laneId;
  final PomodoroController pomodoro;

  const LaneDetailScreen({
    super.key,
    required this.store,
    required this.laneId,
    required this.pomodoro,
  });

  @override
  State<LaneDetailScreen> createState() => _LaneDetailScreenState();
}

class _LaneDetailScreenState extends State<LaneDetailScreen> {
  bool _showDone = true;
  bool _showParked = false;
  bool _showMaterial = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (ctx, _) {
        final lane = widget.store.laneById(widget.laneId);
        if (lane == null) {
          return const CupertinoPageScaffold(
            child: Center(child: Text('Lane not found')),
          );
        }

        return CupertinoPageScaffold(
          backgroundColor: ClarityColors.paperBg,
          navigationBar: CupertinoNavigationBar(
            backgroundColor: ClarityColors.paperBg.withValues(alpha: 0.95),
            border: const Border(
              bottom: BorderSide(color: ClarityColors.border, width: 0.6),
            ),
            middle: Text(
              lane.title,
              style: ClarityTypography.body(fontWeight: FontWeight.w700),
            ),
            previousPageTitle: 'Plan',
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () {
                ClarityHaptics.tap();
                showEditStepSheet(context, widget.store, laneId: lane.id);
              },
              child: const Icon(CupertinoIcons.add, color: ClarityColors.signal),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
                children: [
                  Text(lane.categoryLabel.toUpperCase(),
                      style: ClarityTypography.micro()),
                  const SizedBox(height: 4),
                  Text(lane.subtitle, style: ClarityTypography.body()),
                  if (lane.principles.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ClarityCard(
                      color: ClarityColors.cardRecessed,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: lane.principles
                            .map((pr) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text('• $pr',
                                      style: ClarityTypography.small(
                                          color: ClarityColors.ink)),
                                ))
                            .toList(),
                      ),
                    ),
                  ],

                  if (lane.id == 'body') ...[
                    const SizedBox(height: 14),
                    HabitWeekGrid(store: widget.store),
                  ],

                  const SizedBox(height: 16),
                  Text('NEXT STEPS (${lane.nextItems.length})',
                      style: ClarityTypography.micro()),
                  const SizedBox(height: 8),
                  if (lane.nextItems.isEmpty)
                    ClarityCard(
                      child: Text('No next steps queued.',
                          style: ClarityTypography.small()),
                    )
                  else
                    ...lane.nextItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SwipeableTaskRow(
                          itemKey: 'lane_${lane.id}_${item.id}',
                          title: item.text,
                          subtitle: item.details,
                          isDone: false,
                          onToggleDone: () =>
                              widget.store.toggleLaneItem(lane.id, item.id),
                          onSwipeParkOrActivate: () => widget.store
                              .setItemStatus(lane.id, item.id, ItemStatus.parked),
                          onTap: () => showEditStepSheet(
                            context,
                            widget.store,
                            laneId: lane.id,
                            existing: item,
                          ),
                          trailing: GestureDetector(
                            onTap: () {
                              ClarityHaptics.checkOff();
                              widget.store.setOneThing(
                                text: item.text,
                                itemId: item.id,
                                laneId: lane.id,
                                laneTitle: lane.title,
                                category: lane.category,
                              );
                            },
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

                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () => setState(() => _showDone = !_showDone),
                    child: Row(
                      children: [
                        Text('DONE (${lane.doneItems.length})',
                            style: ClarityTypography.micro()),
                        const Spacer(),
                        Text(
                          _showDone ? 'Hide' : 'Show',
                          style: ClarityTypography.small(
                              color: ClarityColors.signal,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  if (_showDone) ...[
                    const SizedBox(height: 8),
                    ...lane.doneItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SwipeableTaskRow(
                          itemKey: 'done_${lane.id}_${item.id}',
                          title: item.text,
                          subtitle: item.completedAt != null
                              ? 'Done ${item.completedAt}'
                              : item.details,
                          isDone: true,
                          onToggleDone: () =>
                              widget.store.toggleLaneItem(lane.id, item.id),
                          onTap: () => showEditStepSheet(
                            context,
                            widget.store,
                            laneId: lane.id,
                            existing: item,
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () => setState(() => _showParked = !_showParked),
                    child: Row(
                      children: [
                        Text('PARKED (${lane.parkedItems.length})',
                            style: ClarityTypography.micro()),
                        const Spacer(),
                        Text(
                          _showParked ? 'Hide' : 'Show',
                          style: ClarityTypography.small(
                              color: ClarityColors.signal,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  if (_showParked) ...[
                    const SizedBox(height: 8),
                    ...lane.parkedItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SwipeableTaskRow(
                          itemKey: 'parked_${lane.id}_${item.id}',
                          title: item.text,
                          subtitle: item.details,
                          isDone: false,
                          isParked: true,
                          onToggleDone: () =>
                              widget.store.toggleLaneItem(lane.id, item.id),
                          onSwipeParkOrActivate: () => widget.store
                              .setItemStatus(lane.id, item.id, ItemStatus.next),
                          onTap: () => showEditStepSheet(
                            context,
                            widget.store,
                            laneId: lane.id,
                            existing: item,
                          ),
                        ),
                      ),
                    ),
                  ],

                  if (lane.material.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _showMaterial = !_showMaterial),
                      child: ClarityCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Material & Reference',
                                    style: ClarityTypography.sectionTitle(),
                                  ),
                                ),
                                Text(
                                  _showMaterial ? 'Hide' : 'Read',
                                  style: ClarityTypography.small(
                                    color: ClarityColors.signal,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            if (_showMaterial) ...[
                              const SizedBox(height: 10),
                              ...lane.material.entries.map((e) {
                                final keyLabel = e.key
                                    .replaceAll('_', ' ')
                                    .toUpperCase();
                                final val = e.value;
                                if (val is List) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(keyLabel,
                                            style: ClarityTypography.micro()),
                                        ...val.map(
                                          (item) => Text(
                                            '• ${item is Map ? item.values.join(' — ') : item}',
                                            style: ClarityTypography.small(
                                                color: ClarityColors.ink),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(keyLabel,
                                          style: ClarityTypography.micro()),
                                      Text('$val',
                                          style: ClarityTypography.small(
                                              color: ClarityColors.ink)),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
