import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/clarity_models.dart';
import '../../services/clarity_store.dart';
import '../../theme/clarity_theme.dart';

/// Minimal line-drawn flame icon matching Ge'ez Wordle's signature header.
class LineFlameIcon extends StatelessWidget {
  final double size;
  final Color color;
  final double strokeWidth;

  const LineFlameIcon({
    super.key,
    this.size = 18.0,
    this.color = ClarityColors.flameInk,
    this.strokeWidth = 1.7,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _LineFlamePainter(color: color, strokeWidth: strokeWidth),
    );
  }
}

class _LineFlamePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _LineFlamePainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.50, h * 0.94)
      ..cubicTo(w * 0.28, h * 0.94, w * 0.14, h * 0.78, w * 0.14, h * 0.60)
      ..cubicTo(w * 0.14, h * 0.44, w * 0.26, h * 0.32, w * 0.38, h * 0.26)
      ..cubicTo(w * 0.44, h * 0.36, w * 0.50, h * 0.34, w * 0.50, h * 0.22)
      ..cubicTo(w * 0.50, h * 0.14, w * 0.56, h * 0.06, w * 0.58, h * 0.06)
      ..cubicTo(w * 0.60, h * 0.12, w * 0.62, h * 0.20, w * 0.64, h * 0.26)
      ..cubicTo(w * 0.76, h * 0.36, w * 0.86, h * 0.48, w * 0.86, h * 0.62)
      ..cubicTo(w * 0.86, h * 0.80, w * 0.72, h * 0.94, w * 0.50, h * 0.94);

    canvas.drawPath(path, paint);

    final innerPath = Path()
      ..moveTo(w * 0.50, h * 0.82)
      ..cubicTo(w * 0.38, h * 0.82, w * 0.34, h * 0.70, w * 0.36, h * 0.60)
      ..cubicTo(w * 0.42, h * 0.64, w * 0.48, h * 0.60, w * 0.50, h * 0.50)
      ..cubicTo(w * 0.52, h * 0.60, w * 0.58, h * 0.64, w * 0.64, h * 0.60)
      ..cubicTo(w * 0.66, h * 0.70, w * 0.62, h * 0.82, w * 0.50, h * 0.82);

    canvas.drawPath(
      innerPath,
      Paint()
        ..color = color.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 0.85
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _LineFlamePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

class StreakAndXpHeader extends StatelessWidget {
  final int streak;
  final int xp;
  final String tier;
  final VoidCallback? onTapXp;
  final VoidCallback? onTapBell;

  const StreakAndXpHeader({
    super.key,
    required this.streak,
    required this.xp,
    required this.tier,
    this.onTapXp,
    this.onTapBell,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Non-interactive streak indicator (uses espresso ink, never signal color)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: ClarityColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ClarityColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              LineFlameIcon(
                size: 16,
                color: streak > 0
                    ? ClarityColors.ink
                    : ClarityColors.inkMuted,
              ),
              const SizedBox(width: 4),
              Text(
                '$streak',
                style: ClarityTypography.small(
                  color: streak > 0 ? ClarityColors.ink : ClarityColors.inkMuted,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        if (onTapXp != null)
          GestureDetector(
            onTap: () {
              ClarityHaptics.tap();
              onTapXp!();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: ClarityColors.signalTint,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ClarityColors.signalBorder),
              ),
              child: Text(
                '$xp XP · $tier',
                style: ClarityTypography.small(
                  color: ClarityColors.signal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (onTapBell != null) ...[
          const SizedBox(width: 4),
          CupertinoButton(
            key: const Key('btn_open_reminders'),
            padding: const EdgeInsets.all(6),
            minimumSize: const Size(34, 34),
            onPressed: () {
              ClarityHaptics.tap();
              onTapBell!();
            },
            child: const Icon(
              CupertinoIcons.bell,
              size: 20,
              color: ClarityColors.signal,
            ),
          ),
        ],
      ],
    );
  }
}

class ClarityCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  const ClarityCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? ClarityColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? ClarityColors.border),
        boxShadow: [
          BoxShadow(
            color: ClarityColors.ink.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Interactive circular check control (Things 3 tactile style).
class ClarityCheckCircle extends StatelessWidget {
  final bool checked;
  final VoidCallback onTap;
  final double size;

  const ClarityCheckCircle({
    super.key,
    required this.checked,
    required this.onTap,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        ClarityHaptics.checkOff();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: checked ? ClarityColors.doneInk : Colors.transparent,
            border: Border.all(
              color: checked ? ClarityColors.doneInk : ClarityColors.signal,
              width: 2.0,
            ),
          ),
          child: checked
              ? Icon(
                  CupertinoIcons.check_mark,
                  size: size * 0.62,
                  color: ClarityColors.card,
                )
              : null,
        ),
      ),
    );
  }
}

/// Swipe-right to check off, swipe-left to Park/Edit — Things 3 / iOS Mail feel.
class SwipeableTaskRow extends StatelessWidget {
  final String itemKey;
  final String title;
  final String? subtitle;
  final String? tag;
  final bool isDone;
  final bool isParked;
  final VoidCallback onToggleDone;
  final VoidCallback? onSwipeParkOrActivate;
  final VoidCallback? onTap;
  final Widget? trailing;

  const SwipeableTaskRow({
    super.key,
    required this.itemKey,
    required this.title,
    this.subtitle,
    this.tag,
    required this.isDone,
    this.isParked = false,
    required this.onToggleDone,
    this.onSwipeParkOrActivate,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(itemKey),
      direction: onSwipeParkOrActivate != null
          ? DismissDirection.horizontal
          : DismissDirection.startToEnd,
      confirmDismiss: (direction) async {
        ClarityHaptics.checkOff();
        if (direction == DismissDirection.startToEnd) {
          onToggleDone();
        } else if (direction == DismissDirection.endToStart) {
          onSwipeParkOrActivate?.call();
        }
        return false; // We mutate store directly so Dismissible doesn't fight list updates.
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: ClarityColors.doneBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(CupertinoIcons.check_mark_circled_solid,
                color: ClarityColors.ink, size: 20),
            const SizedBox(width: 8),
            Text(
              isDone ? 'Move to Next' : 'Done',
              style: ClarityTypography.small(
                color: ClarityColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: ClarityColors.cardRecessed,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              isParked ? 'Activate' : 'Park',
              style: ClarityTypography.small(
                color: ClarityColors.inkSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isParked
                  ? CupertinoIcons.arrow_up_circle
                  : CupertinoIcons.archivebox,
              color: ClarityColors.inkSecondary,
              size: 19,
            ),
          ],
        ),
      ),
      child: InkWell(
        onTap: onTap != null
            ? () {
                ClarityHaptics.tap();
                onTap!();
              }
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: ClarityColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ClarityColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClarityCheckCircle(checked: isDone, onTap: onToggleDone, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (tag != null && tag!.isNotEmpty) ...[
                      Text(
                        tag!.toUpperCase(),
                        style: ClarityTypography.micro(color: ClarityColors.inkMuted),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      title,
                      style: ClarityTypography.body(
                        color: isDone
                            ? ClarityColors.inkMuted
                            : ClarityColors.ink,
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ).copyWith(
                        decoration: isDone
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: ClarityTypography.small(
                          color: ClarityColors.inkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 7-day Monday-Sunday Habit Grid ported cleanly from PC Clarity.
class HabitWeekGrid extends StatelessWidget {
  final ClarityStore store;
  final bool compact;

  const HabitWeekGrid({
    super.key,
    required this.store,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final monday = ClarityStore.startOfWeekMonday(store.now);
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final days = List.generate(7, (i) {
      final d = monday.add(Duration(days: i));
      return (
        label: labels[i],
        dayNum: '${d.day}',
        dateStr: ClarityStore.formatDateYmd(d),
        isToday: ClarityStore.formatDateYmd(d) == store.todayStr,
      );
    });

    return ClarityCard(
      padding: EdgeInsets.all(compact ? 12 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Weekly Habits',
                  style: ClarityTypography.sectionTitle(),
                ),
              ),
              Text(
                'Mon – Sun',
                style: ClarityTypography.small(color: ClarityColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(flex: 5, child: SizedBox()),
              ...days.map(
                (d) => Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      Text(
                        d.label,
                        style: ClarityTypography.micro(
                          color: d.isToday
                              ? ClarityColors.ink
                              : ClarityColors.inkMuted,
                        ),
                      ),
                      Text(
                        d.dayNum,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              d.isToday ? FontWeight.w800 : FontWeight.w500,
                          color: d.isToday
                              ? ClarityColors.ink
                              : ClarityColors.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...HabitDef.defaults.map((h) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          compact ? h.shortName : h.name,
                          style: ClarityTypography.small(
                            color: ClarityColors.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!compact)
                          Text(
                            h.desc,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: ClarityColors.inkMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  ...days.map((d) {
                    final checked = store.isHabitDone(h.key, d.dateStr);
                    return Expanded(
                      flex: 2,
                      child: Center(
                        child: GestureDetector(
                          key: Key('habit_${h.key}_${d.dateStr}'),
                          onTap: () {
                            ClarityHaptics.checkOff();
                            store.toggleHabit(h.key, d.dateStr);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: checked
                                  ? ClarityColors.doneInk
                                  : (d.isToday
                                      ? ClarityColors.signalTint
                                      : ClarityColors.cardRecessed),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: checked
                                    ? ClarityColors.doneInk
                                    : (d.isToday
                                        ? ClarityColors.signal
                                        : ClarityColors.border),
                                width: d.isToday && !checked ? 1.4 : 1.0,
                              ),
                            ),
                            child: checked
                                ? const Icon(
                                    CupertinoIcons.check_mark,
                                    size: 13,
                                    color: ClarityColors.card,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class ClaritySheetWrapper extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;

  const ClaritySheetWrapper({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: ClarityColors.paperBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: ClarityColors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: ClarityTypography.sectionTitle().copyWith(
                            fontSize: 19,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: ClarityTypography.small(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  ?trailing,
                  CupertinoButton(
                    padding: const EdgeInsets.all(6),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: ClarityColors.inkMuted,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: ClarityColors.border),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

Future<T?> showClaritySheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: builder,
  );
}
