import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/clarity_models.dart';
import '../../services/clarity_store.dart';
import '../../theme/clarity_theme.dart';
import '../sheets/clarity_sheets.dart';
import '../widgets/clarity_widgets.dart';

class LearnTab extends StatefulWidget {
  final ClarityStore store;

  const LearnTab({super.key, required this.store});

  @override
  State<LearnTab> createState() => _LearnTabState();
}

class _LearnTabState extends State<LearnTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _openLesson(CurriculumLesson lesson) {
    ClarityHaptics.tap();
    if (!lesson.isUnlocked) {
      showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text('Lesson ${lesson.number} Locked'),
          content: Text(
            'Complete Lesson ${lesson.number - 1} and its quick check first to unlock this node.',
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => LessonDetailScreen(
          store: widget.store,
          lessonNumber: lesson.number,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final p = store.progress;
    final tier = XpTierInfo.forXp(p.xpCurrent);
    final active = store.activeLesson;

    return Stack(
      children: [
        CustomScrollView(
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
              largeTitle: Text('Learn', style: ClarityTypography.largeTitle()),
              trailing: StreakAndXpHeader(
                streak: p.streakCurrent,
                xp: p.xpCurrent,
                tier: tier.name,
                onTapXp: () => showTierDetailsSheet(context, store),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: _buildTierBanner(context, store, tier),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 110),
                child: _WindingCurriculumPath(
                  chapters: store.chapters,
                  activeLessonNumber: active.number,
                  pulseAnim: _pulseCtrl,
                  onTapLesson: _openLesson,
                ),
              ),
            ),
          ],
        ),

        // Floating Continue CTA for the active lesson
        Positioned(
          left: 16,
          right: 16,
          bottom: 14,
          child: SafeArea(
            top: false,
            child: GestureDetector(
              key: const Key('btn_continue_active_lesson'),
              onTap: () => _openLesson(active),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                decoration: BoxDecoration(
                  color: ClarityColors.signal,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: ClarityColors.ink.withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'NEXT UP · CHAPTER ${active.chapterNumber}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: Colors.white70,
                            ),
                          ),
                          Text(
                            'Lesson ${active.number}: ${active.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      CupertinoIcons.play_fill,
                      color: Colors.white,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTierBanner(
    BuildContext context,
    ClarityStore store,
    XpTierInfo tier,
  ) {
    final xp = store.progress.xpCurrent;
    final pct = tier.progressFor(xp);
    final total = store.allLessons.length;
    final done = store.completedLessonsCount;

    return GestureDetector(
      onTap: () {
        ClarityHaptics.tap();
        showTierDetailsSheet(context, store);
      },
      child: ClarityCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${tier.name} Tier',
                  style: ClarityTypography.sectionTitle(),
                ),
                Text(
                  '$done / $total lessons',
                  style: ClarityTypography.small(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              tier.nextTierName != null
                  ? '$xp / ${tier.nextTierXp} XP → ${tier.nextTierName}'
                  : '$xp XP · Master',
              style: ClarityTypography.small(
                color: ClarityColors.signal,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 7,
                backgroundColor: ClarityColors.cardRecessed,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(ClarityColors.ink),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Gasha (0) → Maekelay (400) → Kebid (1000) → Shimagile (2500)',
              style: ClarityTypography.small(color: ClarityColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _WindingCurriculumPath extends StatelessWidget {
  final List<CurriculumChapter> chapters;
  final int activeLessonNumber;
  final Animation<double> pulseAnim;
  final ValueChanged<CurriculumLesson> onTapLesson;

  const _WindingCurriculumPath({
    required this.chapters,
    required this.activeLessonNumber,
    required this.pulseAnim,
    required this.onTapLesson,
  });

  static const double _rowHeight = 96.0;
  static const double _headerHeight = 56.0;

  static double _xFactor(int index) => math.sin(index * 0.82) * 0.66;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final maxOffset = ((width - 132.0) / 2.0).clamp(28.0, 108.0);

        final centers = <Offset>[];
        final lessons = <CurriculumLesson>[];
        final headers = <({double y, CurriculumChapter ch})>[];
        double yCursor = 8.0;
        int globalIdx = 0;

        for (final ch in chapters) {
          headers.add((y: yCursor, ch: ch));
          yCursor += _headerHeight;
          for (final lesson in ch.lessons) {
            final cx = (width / 2.0) + _xFactor(globalIdx) * maxOffset;
            final cy = yCursor + _rowHeight * 0.44;
            centers.add(Offset(cx, cy));
            lessons.add(lesson);
            yCursor += _rowHeight;
            globalIdx++;
          }
        }

        final totalHeight = yCursor + 20.0;

        return SizedBox(
          height: totalHeight,
          width: width,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PathTrailPainter(
                    centers: centers,
                    lessons: lessons,
                  ),
                ),
              ),
              ...headers.map(
                (h) => Positioned(
                  top: h.y,
                  left: 8,
                  right: 8,
                  height: _headerHeight - 8,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: ClarityColors.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ClarityColors.borderStrong),
                      ),
                      child: Text(
                        'Chapter ${h.ch.number} · ${h.ch.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ClarityTypography.small(
                          color: ClarityColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ...List.generate(lessons.length, (i) {
                final l = lessons[i];
                final c = centers[i];
                final isActive = l.number == activeLessonNumber && !l.completed;
                return Positioned(
                  left: c.dx - 56,
                  top: c.dy - 33,
                  width: 112,
                  child: _LessonNodeWidget(
                    lesson: l,
                    isActive: isActive,
                    pulseAnim: pulseAnim,
                    onTap: () => onTapLesson(l),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _LessonNodeWidget extends StatelessWidget {
  final CurriculumLesson lesson;
  final bool isActive;
  final Animation<double> pulseAnim;
  final VoidCallback onTap;

  const _LessonNodeWidget({
    required this.lesson,
    required this.isActive,
    required this.pulseAnim,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = lesson.completed;
    final unlocked = lesson.isUnlocked;

    Color fill;
    Color border;
    Color textColor;

    if (isActive) {
      fill = ClarityColors.signal;
      border = ClarityColors.signalPressed;
      textColor = Colors.white;
    } else if (isDone) {
      fill = ClarityColors.doneInk;
      border = ClarityColors.ink;
      textColor = ClarityColors.card;
    } else if (unlocked) {
      fill = ClarityColors.card;
      border = ClarityColors.signal;
      textColor = ClarityColors.signal;
    } else {
      fill = ClarityColors.cardRecessed;
      border = ClarityColors.borderStrong;
      textColor = ClarityColors.inkMuted;
    }

    final circle = Container(
      key: Key('lesson_node_${lesson.number}'),
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: isActive ? 2.5 : 1.8),
        boxShadow: unlocked
            ? [
                BoxShadow(
                  color: ClarityColors.ink.withValues(alpha: 0.14),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Center(
        child: isDone
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.check_mark, size: 17, color: textColor),
                  Text(
                    '${lesson.number}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      height: 1.0,
                    ),
                  ),
                ],
              )
            : unlocked
                ? Text(
                    '${lesson.number}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(CupertinoIcons.lock_fill,
                          size: 14, color: textColor),
                      const SizedBox(height: 1),
                      Text(
                        '${lesson.number}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: isActive
              ? AnimatedBuilder(
                  animation: pulseAnim,
                  builder: (_, child) {
                    final scale = 1.0 + (pulseAnim.value * 0.06);
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: circle,
                )
              : circle,
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: ClarityColors.paperBg.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            lesson.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              color: unlocked ? ClarityColors.ink : ClarityColors.inkMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _PathTrailPainter extends CustomPainter {
  final List<Offset> centers;
  final List<CurriculumLesson> lessons;

  const _PathTrailPainter({
    required this.centers,
    required this.lessons,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.length < 2) return;
    for (int i = 0; i < centers.length - 1; i++) {
      final p1 = centers[i];
      final p2 = centers[i + 1];
      final midY = (p1.dy + p2.dy) / 2.0;
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..cubicTo(p1.dx, midY, p2.dx, midY, p2.dx, p2.dy);

      final done = lessons[i].completed;
      if (done) {
        canvas.drawPath(
          path,
          Paint()
            ..color = ClarityColors.inkSecondary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..strokeCap = StrokeCap.round,
        );
      } else {
        final dashed = _dash(path);
        canvas.drawPath(
          dashed,
          Paint()
            ..color = ClarityColors.borderStrong
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  Path _dash(Path src) {
    final dst = Path();
    for (final metric in src.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        final next = math.min(d + 7.0, metric.length);
        dst.addPath(metric.extractPath(d, next), Offset.zero);
        d += 14.0;
      }
    }
    return dst;
  }

  @override
  bool shouldRepaint(covariant _PathTrailPainter oldDelegate) =>
      oldDelegate.lessons != lessons;
}

/// One short lesson per screen + interactive Quick Check at the end.
class LessonDetailScreen extends StatefulWidget {
  final ClarityStore store;
  final int lessonNumber;

  const LessonDetailScreen({
    super.key,
    required this.store,
    required this.lessonNumber,
  });

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  final Map<int, int> _selectedOptions = {};
  bool _checked = false;
  late List<TextEditingController> _reflectionCtrls;

  @override
  void initState() {
    super.initState();
    final lesson = _lesson;
    final saved =
        widget.store.lessonAnswers['lesson_${lesson.number}'] ?? const {};
    _reflectionCtrls = List.generate(
      lesson.practicePrompts.length,
      (i) => TextEditingController(text: saved['q${i + 1}'] ?? ''),
    );
  }

  @override
  void dispose() {
    for (final c in _reflectionCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  CurriculumLesson get _lesson => widget.store.allLessons
      .firstWhere((l) => l.number == widget.lessonNumber);

  int _correctCount(CurriculumLesson lesson) {
    int count = 0;
    for (int i = 0; i < lesson.quickCheck.length; i++) {
      if (_selectedOptions[i] == lesson.quickCheck[i].correctIndex) {
        count++;
      }
    }
    return count;
  }

  Future<void> _submitQuickCheck(CurriculumLesson lesson) async {
    setState(() => _checked = true);
    final total = lesson.quickCheck.length;
    final score = _correctCount(lesson);
    final passed = total == 0 || score == total;

    final answers = <String, String>{};
    for (int i = 0; i < _reflectionCtrls.length; i++) {
      final v = _reflectionCtrls[i].text.trim();
      if (v.isNotEmpty) answers['q${i + 1}'] = v;
    }

    if (!passed) {
      ClarityHaptics.light();
      return;
    }

    ClarityHaptics.success();
    final earned = await widget.store.completeLesson(
      lesson.number,
      passedQuickCheck: true,
      reflectionAnswers: answers.isNotEmpty ? answers : null,
    );

    if (!mounted) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(earned > 0
            ? '+$earned XP Earned!'
            : 'Lesson ${lesson.number} Reviewed'),
        content: Text(
          earned > 0
              ? 'Streak: ${widget.store.progress.streakCurrent} day(s) · ${widget.store.progress.xpCurrent} XP (${widget.store.progress.xpTier} tier). Lesson ${lesson.number + 1} is unlocked!'
              : 'All $total quick-check questions passed.',
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Back to Path'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lesson = _lesson;

    return CupertinoPageScaffold(
      backgroundColor: ClarityColors.paperBg,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: ClarityColors.paperBg.withValues(alpha: 0.95),
        border: const Border(
          bottom: BorderSide(color: ClarityColors.border, width: 0.6),
        ),
        middle: Text(
          'Ch ${lesson.chapterNumber} · Lesson ${lesson.number}',
          style: ClarityTypography.body(fontWeight: FontWeight.w700),
        ),
        previousPageTitle: 'Learn',
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: ListView(
            key: const Key('lesson_detail_list'),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            children: [
              Text(
                lesson.title,
                style: ClarityTypography.largeTitle().copyWith(fontSize: 26),
              ),
              const SizedBox(height: 14),

              if (lesson.goal.isNotEmpty)
                _sectionCard('Goal', lesson.goal),
              if (lesson.ladder.isNotEmpty)
                _sectionCard('From Daily Life', lesson.ladder),
              if (lesson.whyExists.isNotEmpty)
                _sectionCard('Why It Exists', lesson.whyExists),

              if (lesson.codeSnippet.isNotEmpty) ...[
                ClarityCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'THE TRACE · ${lesson.codeLanguage.toUpperCase()}',
                        style: ClarityTypography.micro(),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: ClarityColors.ink,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          lesson.codeSnippet,
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            fontSize: 13,
                            height: 1.4,
                            color: ClarityColors.paperBg,
                          ),
                        ),
                      ),
                      if (lesson.codeExplanation.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(lesson.codeExplanation,
                            style: ClarityTypography.small(
                                color: ClarityColors.inkSecondary)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (lesson.fourThings.isNotEmpty) ...[
                ClarityCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CORE PIECES', style: ClarityTypography.micro()),
                      const SizedBox(height: 8),
                      ...lesson.fourThings.map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: RichText(
                            text: TextSpan(
                              style: ClarityTypography.body(fontSize: 14),
                              children: [
                                TextSpan(
                                  text: '${f['name']}: ',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                TextSpan(text: f['desc'] ?? ''),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (lesson.trap.isNotEmpty)
                _sectionCard('The Trap', lesson.trap),

              if (lesson.newWords.isNotEmpty) ...[
                ClarityCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('NEW WORDS', style: ClarityTypography.micro()),
                      const SizedBox(height: 8),
                      ...lesson.newWords.map(
                        (w) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: RichText(
                            text: TextSpan(
                              style: ClarityTypography.body(fontSize: 14),
                              children: [
                                TextSpan(
                                  text: '${w.word} — ',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                TextSpan(text: w.definition),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Optional written reflection answers (imported from Lesson 1!)
              if (lesson.practicePrompts.isNotEmpty) ...[
                ClarityCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YOUR NOTES', style: ClarityTypography.micro()),
                      const SizedBox(height: 8),
                      ...List.generate(lesson.practicePrompts.length, (i) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}. ${lesson.practicePrompts[i]}',
                                style: ClarityTypography.small(
                                  color: ClarityColors.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              CupertinoTextField(
                                controller: _reflectionCtrls[i],
                                maxLines: 2,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: ClarityColors.paperBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: ClarityColors.border),
                                ),
                                style: ClarityTypography.small(
                                    color: ClarityColors.ink),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Quick Check at the end
              Text('QUICK CHECK', style: ClarityTypography.micro()),
              const SizedBox(height: 8),
              ...List.generate(lesson.quickCheck.length, (qIdx) {
                final q = lesson.quickCheck[qIdx];
                final chosen = _selectedOptions[qIdx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ClarityCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${qIdx + 1}. ${q.prompt}',
                          style: ClarityTypography.body(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...List.generate(q.options.length, (optIdx) {
                          final isSelected = chosen == optIdx;
                          final isCorrect = optIdx == q.correctIndex;
                          Color bg = ClarityColors.paperBg;
                          Color border = ClarityColors.border;
                          if (_checked && isSelected) {
                            bg = ClarityColors.doneBg;
                            border = ClarityColors.ink;
                          } else if (isSelected) {
                            bg = ClarityColors.signalTint;
                            border = ClarityColors.signal;
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: GestureDetector(
                              key: Key('qc_${qIdx}_opt_$optIdx'),
                              onTap: () {
                                ClarityHaptics.tap();
                                setState(() {
                                  _selectedOptions[qIdx] = optIdx;
                                  _checked = false;
                                });
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: border,
                                    width: isSelected ? 1.6 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        q.options[optIdx],
                                        style: ClarityTypography.small(
                                          color: ClarityColors.ink,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (_checked && isSelected)
                                      Icon(
                                        isCorrect
                                            ? CupertinoIcons.check_mark_circled_solid
                                            : CupertinoIcons.xmark_circle,
                                        size: 18,
                                        color: ClarityColors.ink,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        if (_checked && chosen != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            chosen == q.correctIndex
                                ? '✓ ${q.explanation}'
                                : 'Try again — ${q.explanation}',
                            style: ClarityTypography.small(
                              color: ClarityColors.inkSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: CupertinoButton(
                  key: const Key('btn_complete_lesson_check'),
                  color: ClarityColors.signal,
                  borderRadius: BorderRadius.circular(12),
                  onPressed: _selectedOptions.length < lesson.quickCheck.length
                      ? null
                      : () => _submitQuickCheck(lesson),
                  child: Text(
                    lesson.completed
                        ? 'Check Answers'
                        : 'Complete Lesson & Earn +20 XP',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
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

  Widget _sectionCard(String label, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClarityCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: ClarityTypography.micro()),
            const SizedBox(height: 6),
            Text(body, style: ClarityTypography.body()),
          ],
        ),
      ),
    );
  }
}
