import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'data.dart';
import 'style.dart';

String kMoney(num n) => '${NumberFormat('#,##0.##', 'en').format(n)} جنيه';
String kPercent(num n) => '${n.round()}%';
String kDate(String raw, {bool year = false}) {
  final d = DateTime.tryParse(raw);
  return d == null
      ? raw
      : '${d.day} ${months[d.month - 1]}${year ? ' ${d.year}' : ''}';
}

String kTime(String s) {
  final p = s.split(':');
  if (p.length != 2) return s;
  final h = int.tryParse(p[0]);
  if (h == null) return s;
  return '${h % 12 == 0 ? 12 : h % 12}:${p[1]} ${h < 12 ? 'ص' : 'م'}';
}

String kFirst(String s) => s.trim().split(RegExp(r'\s+')).first;
String kGroup(Record s) =>
    '${value(s, 'grade_name')} · ${value(s, 'section_name')}';
String kRelation(Record s) => value(s, 'relation', 'ابن');
int rate(Record s) {
  final a = rows(s['attendance']);
  return a.isEmpty
      ? 0
      : (a.where((r) => ['present', 'late'].contains(r['status'])).length *
              100 /
              a.length)
          .round();
}

Record? nextPeriod(Record s, DateTime now) {
  final clock =
      '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  return dayPeriods(s, now.weekday % 7)
      .where(
        (e) =>
            e['is_break'] != true && value(e, 'ends_at').compareTo(clock) > 0,
      )
      .firstOrNull;
}

class KCircle extends StatelessWidget {
  const KCircle(
    this.icon, {
    super.key,
    this.onTap,
    this.hint,
    this.bg,
    this.ink,
    this.dot = false,
    this.size = 44,
  });
  final IconData icon;
  final VoidCallback? onTap;
  final String? hint;
  final Color? bg, ink;
  final bool dot;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        Center(child: Icon(icon, size: 22, color: ink ?? c.onSurface)),
        if (dot)
          PositionedDirectional(
            top: 10,
            end: 9,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xffb8283d),
                border: Border.all(color: bg ?? c.surface, width: 1),
              ),
            ),
          ),
      ],
    );
    final circle = Material(
      color: bg ?? c.surfaceContainer,
      shape: const CircleBorder(),
      child: SizedBox.square(
        dimension: size,
        child:
            onTap == null
                ? content
                : InkResponse(radius: 24, onTap: onTap, child: content),
      ),
    );
    return hint == null
        ? circle
        : Tooltip(
          message: hint!,
          child: Semantics(button: onTap != null, child: circle),
        );
  }
}

class Bubble extends StatelessWidget {
  const Bubble(this.text, {super.key, this.size = 48, this.selected = false});
  final String text;
  final double size;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color:
            selected
                ? Colors.white.withAlpha(47)
                : theme.colorScheme.primaryContainer,
      ),
      child: Text(
        text.trim().isEmpty ? '؟' : text.trim().characters.first,
        style: (size < 30
                ? theme.textTheme.labelMedium
                : theme.textTheme.titleMedium)
            ?.copyWith(color: selected ? Colors.white : redInk(context)),
      ),
    );
  }
}

class KRing extends StatelessWidget {
  const KRing({
    super.key,
    required this.value,
    required this.color,
    this.label,
    this.size = 64,
    this.stroke = 7,
    this.trackColor,
    this.foregroundColor,
    this.labelColor,
  });
  final num? value;
  final Color color;
  final Color? trackColor, foregroundColor, labelColor;
  final String? label;
  final double size, stroke;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Semantics(
      label: [
        label,
        value == null ? 'لا بيانات' : kPercent(value!),
      ].whereType<String>().join('، '),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: size,
              child: CustomPaint(
                painter: _KArc(
                  (value ?? 0) / 100,
                  color,
                  trackColor ?? t.colorScheme.surfaceContainer,
                  stroke,
                ),
                child: Center(
                  child: Text(
                    value == null ? 'ـ' : kPercent(value!),
                    style: (size > 70
                            ? t.textTheme.titleMedium
                            : t.textTheme.labelLarge)
                        ?.copyWith(color: foregroundColor),
                    textDirection: TextDirection.ltr,
                  ),
                ),
              ),
            ),
            if (label != null) ...[
              const SizedBox(height: 3),
              Text(
                label!,
                style: t.textTheme.labelMedium?.copyWith(
                  color: labelColor ?? inkMuted(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KArc extends CustomPainter {
  const _KArc(this.progress, this.tint, this.track, this.stroke);
  final double progress, stroke;
  final Color tint, track;
  @override
  void paint(Canvas canvas, Size size) {
    final r = (size.shortestSide - stroke) / 2;
    final circle = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
    final p =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round;
    canvas.drawArc(circle, -math.pi / 2, 2 * math.pi, false, p..color = track);
    if (progress > 0) {
      canvas.drawArc(
        circle,
        -math.pi / 2,
        2 * math.pi * progress.clamp(0, 1),
        false,
        p..color = tint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KArc old) =>
      old.progress != progress ||
      old.tint != tint ||
      old.track != track ||
      old.stroke != stroke;
}

class KPill extends StatelessWidget {
  const KPill(this.label, this.ink, this.bg, {super.key});
  final String label;
  final Color ink, bg;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: ink),
      ),
    ),
  );
}

class KTitle extends StatelessWidget {
  const KTitle(this.title, {super.key, this.subtitle, this.action});
  final String title;
  final String? subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(32, 20, 32, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: t.textTheme.headlineMedium),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: t.textTheme.bodyMedium?.copyWith(
                      color: inkMuted(context),
                    ),
                  ),
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class KSection extends StatelessWidget {
  const KSection(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 4, 3),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class KTabBar extends StatelessWidget {
  const KTabBar({
    super.key,
    required this.index,
    required this.onChange,
    required this.onHold,
    required this.unread,
  });
  final int index, unread;
  final ValueChanged<int> onChange;
  final VoidCallback onHold;
  static const labels = ['الرئيسية', 'النتائج', 'الحضور', 'الرسوم', 'المزيد'];
  static const off = [
    Icons.home_outlined,
    Icons.star_border,
    Icons.event_available_outlined,
    Icons.payments_outlined,
    Icons.more_horiz,
  ];
  static const on = [
    Icons.home,
    Icons.star,
    Icons.event_available,
    Icons.payments,
    Icons.more_horiz,
  ];
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    return Material(
      color: c.surface,
      elevation: 8,
      shadowColor: Colors.black.withAlpha(11),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    child: InkWell(
                      key: ValueKey('tab-$i'),
                      borderRadius: BorderRadius.circular(15),
                      onTap: () => onChange(i),
                      onLongPress: i == 0 ? onHold : null,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              children: [
                                AnimatedContainer(
                                  duration: motion(context),
                                  curve: Curves.easeOutCubic,
                                  width: i == index ? 64 : 36,
                                  height: 32,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color:
                                        i == index
                                            ? c.primaryContainer
                                            : Colors.transparent,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Icon(
                                    i == index ? on[i] : off[i],
                                    color:
                                        i == index
                                            ? redInk(context)
                                            : inkMuted(context),
                                    size: 23,
                                  ),
                                ),
                                if (i == 4 && unread > 0)
                                  PositionedDirectional(
                                    top: 3,
                                    end: 7,
                                    child: Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: burgundy,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              labels[i],
                              textAlign: TextAlign.center,
                              style: t.textTheme.labelMedium?.copyWith(
                                color:
                                    i == index
                                        ? redInk(context)
                                        : inkMuted(context),
                              ),
                            ),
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
}

class KChildChips extends StatefulWidget {
  const KChildChips({
    super.key,
    required this.children,
    required this.child,
    required this.choose,
    required this.open,
  });
  final List<Record> children;
  final int child;
  final ValueChanged<int> choose;
  final VoidCallback open;
  @override
  State<KChildChips> createState() => _KChildChipsState();
}

class _KChildChipsState extends State<KChildChips> {
  final selected = GlobalKey();
  @override
  void initState() {
    super.initState();
    reveal();
  }

  @override
  void didUpdateWidget(KChildChips old) {
    super.didUpdateWidget(old);
    if (widget.child != old.child) reveal();
  }

  void reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final current = selected.currentContext;
    if (current == null || !mounted) return;
    final scroll = Scrollable.of(current);
    scroll.position.ensureVisible(
      current.findRenderObject()!,
      alignment: .5,
      curve: Curves.easeOutCubic,
      duration: motion(context),
    );
  });
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 10, 0),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (i, record) in widget.children.indexed)
                    Padding(
                      key: i == widget.child ? selected : null,
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Semantics(
                        button: true,
                        selected: i == widget.child,
                        label: studentName(record),
                        child: InkWell(
                          onTap: () => widget.choose(i),
                          onLongPress: widget.open,
                          borderRadius: BorderRadius.circular(28),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Center(
                              child: AnimatedContainer(
                                duration: motion(context),
                                padding: const EdgeInsetsDirectional.fromSTEB(
                                  6,
                                  6,
                                  14,
                                  6,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  color:
                                      i == widget.child ? burgundy : c.surface,
                                  border: Border.all(
                                    color:
                                        i == widget.child
                                            ? burgundy
                                            : c.outlineVariant,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Bubble(
                                      studentName(record),
                                      size: 28,
                                      selected: i == widget.child,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      kFirst(studentName(record)),
                                      style: t.textTheme.labelLarge?.copyWith(
                                        color:
                                            i == widget.child
                                                ? Colors.white
                                                : c.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          KCircle(
            Icons.group_outlined,
            key: const Key('student-switcher'),
            hint: 'تبديل الطالب',
            onTap: widget.open,
            size: 48,
            ink: redInk(context),
            bg: c.primaryContainer,
          ),
        ],
      ),
    );
  }
}
