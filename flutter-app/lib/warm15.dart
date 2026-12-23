part of 'main.dart';

const _burg = Color(0xffa11a2e), _creamInk = Color(0xfffff6e5);
const _portalInk = Color(0xff110c12);

class _WineGround extends CustomPainter {
  const _WineGround({this.dark = true});
  final bool dark;
  @override
  void paint(Canvas c, Size s) {
    final bounds = Offset.zero & s;
    c.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(0, -.58),
          radius: .91,
          colors:
              dark
                  ? const [Color(0xff251721), _portalInk]
                  : const [Color(0xfffff8ee), Color(0xfff5eade)],
        ).createShader(bounds),
    );
    final curve =
        Path()
          ..moveTo(s.width * .46, 0)
          ..lineTo(s.width, 0)
          ..lineTo(s.width, s.height * .175)
          ..cubicTo(
            s.width * .74,
            s.height * .174,
            s.width * .55,
            s.height * .102,
            s.width * .46,
            0,
          )
          ..close();
    c.drawPath(
      curve,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              dark
                  ? const [Color(0xff411b2d), Color(0xff24131e)]
                  : const [Color(0xffead1cd), Color(0xfff1ded4)],
        ).createShader(bounds),
    );
    c.drawPath(
      curve,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = const Color(0x28bd607f),
    );
    final foot =
        Path()
          ..moveTo(0, s.height * .86)
          ..quadraticBezierTo(
            s.width * .43,
            s.height * .89,
            s.width * .56,
            s.height,
          )
          ..lineTo(0, s.height)
          ..close();
    c.drawPath(
      foot,
      Paint()
        ..color = (dark ? const Color(0xff21101a) : const Color(0xffebd8cf)),
    );
    c.drawPath(
      foot,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = const Color(0x28bd607f),
    );
  }

  @override
  bool shouldRepaint(_WineGround oldDelegate) => oldDelegate.dark != dark;
}

typedef _SchoolNav = ({IconData icon, String name, VoidCallback tap});

class _WarmTone {
  _WarmTone(BuildContext c) : dark = Theme.of(c).brightness == Brightness.dark;
  final bool dark;
  Color get ground => dark ? _portalInk : const Color(0xfff5eade);
  Color get paper => dark ? const Color(0xff1b131a) : const Color(0xfffff8ee);
  Color get darkPaper =>
      dark ? const Color(0xff251922) : const Color(0xfff4e5d9);
  Color get blush => dark ? const Color(0xff352430) : const Color(0xfff0ded5);
  Color get ink => dark ? const Color(0xffffecde) : const Color(0xff40202a);
  Color get quiet => dark ? const Color(0xffcab4bc) : const Color(0xff684252);
  Color get red => dark ? const Color(0xffffbac8) : const Color(0xff912841);
  Color get line => dark ? const Color(0xff51414d) : const Color(0xffceadb0);
}

class _WarmPanel extends StatelessWidget {
  const _WarmPanel({
    required this.child,
    this.rose = false,
    this.red = false,
    this.wave = true,
    this.dock = false,
    this.padding = const EdgeInsets.all(15),
    this.corner = 26,
    super.key,
  });
  final Widget child;
  final bool rose, red, wave, dock;
  final EdgeInsets padding;
  final double corner;
  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c);
    final r = BorderRadius.circular(corner);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          BoxShadow(
            color:
                tone.dark ? const Color(0x36080509) : const Color(0x143a1822),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color:
                red
                    ? (tone.dark ? const Color(0xff261b26) : tone.darkPaper)
                    : rose
                    ? tone.darkPaper
                    : tone.paper,
            gradient:
                red && tone.dark
                    ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xff372331), Color(0xff211922)],
                    )
                    : null,
            borderRadius: r,
            border: Border.all(
              color:
                  tone.dark
                      ? const Color(0x44c39bab)
                      : tone.line.withAlpha(165),
            ),
          ),
          child: CustomPaint(
            painter: null,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

Widget _warmText(
  BuildContext c,
  String text, {
  double size = 13,
  int weight = 500,
  Color? color,
  int? lines,
  TextAlign? align,
  TextDirection? dir,
}) => Text(
  text,
  textDirection: dir,
  textAlign: align,
  maxLines: lines,
  overflow: lines == null ? null : TextOverflow.ellipsis,
  style: TextStyle(
    fontFamily: 'PlexArabic',
    fontSize: size,
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    color: color ?? _WarmTone(c).ink,
    height: 1.37,
  ),
);
Widget _chip(BuildContext c, String s, {bool blush = false}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  decoration: BoxDecoration(
    color: blush ? _WarmTone(c).blush : const Color(0xff581c30),
    borderRadius: BorderRadius.circular(10),
  ),
  child: _warmText(
    c,
    s,
    size: 11,
    weight: 600,
    color: blush ? _WarmTone(c).ink : _creamInk,
  ),
);
Widget _surfaceRow(
  BuildContext c,
  String title, {
  String? subtitle,
  String? end,
  IconData? icon,
  VoidCallback? onTap,
  double minHeight = 53,
  bool low = false,
  Key? key,
}) {
  final tone = _WarmTone(c);
  return Material(
    key: key,
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 11,
            vertical: 8,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                PortalGlyph(icon, color: tone.red, size: 20),
                const SizedBox(width: 9),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _warmText(c, title, size: 14, weight: 700),
                    if (subtitle != null)
                      _warmText(c, subtitle, size: 11, color: tone.quiet),
                  ],
                ),
              ),
              if (end != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 7),
                  child:
                      low
                          ? _chip(c, end, blush: true)
                          : _warmText(
                            c,
                            end,
                            size: 12,
                            weight: 700,
                            dir: end.endsWith('٪') ? TextDirection.ltr : null,
                          ),
                ),
              if (onTap != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 5),
                  child: PortalGlyph(
                    Icons.chevron_left,
                    color: tone.red,
                    size: 19,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _rowsWarm(BuildContext c, List<Widget> rows) => ClipRRect(
  borderRadius: BorderRadius.circular(15),
  child: ColoredBox(
    color: _WarmTone(c).paper,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, w) in rows.indexed) ...[
          if (i > 0)
            Divider(height: 1, color: _WarmTone(c).line.withAlpha(105)),
          w,
        ],
      ],
    ),
  ),
);
Widget _heading(BuildContext c, String name, {String? sub, Widget? trailing}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _warmText(c, name, size: 19, weight: 700),
                if (sub != null)
                  _warmText(c, sub, size: 12, color: _WarmTone(c).quiet),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
Widget _reportCard(
  BuildContext c,
  String label,
  String number,
  String note,
  IconData icon,
) {
  final tone = _WarmTone(c),
      accent = tone.dark ? _creamInk : tone.ink,
      supporting = tone.dark ? _creamInk : tone.quiet;
  return _WarmPanel(
    red: true,
    padding: const EdgeInsets.all(17),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _warmText(c, label, size: 12, weight: 600, color: supporting),
              _warmText(
                c,
                number,
                size: 34,
                weight: 700,
                color: accent,
                dir: number.endsWith('٪') ? TextDirection.ltr : null,
              ),
              _warmText(c, note, size: 11, color: supporting),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 62,
          width: 62,
          decoration: BoxDecoration(
            color: tone.dark ? const Color(0xfff9eddd) : tone.paper,
            borderRadius: BorderRadius.circular(19),
          ),
          child: Center(
            child: PortalGlyph(icon, size: 27, color: const Color(0xff822139)),
          ),
        ),
      ],
    ),
  );
}

class _WarmPickerButton extends StatelessWidget {
  const _WarmPickerButton(this.students, this.selected, this.tap, {super.key});
  final List<Record> students;
  final int selected;
  final VoidCallback tap;
  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c);
    final narrow = MediaQuery.sizeOf(c).width < 360;
    return Material(
      color: tone.paper,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: tap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: EdgeInsets.symmetric(
            horizontal: narrow ? 7 : 9,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tone.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _warmText(
                    c,
                    'تبديل الطالب',
                    size: narrow ? 10 : 11,
                    weight: 700,
                    color: tone.ink,
                  ),
                  _warmText(
                    c,
                    '${count(students.length)} مرتبطون',
                    size: 9,
                    color: tone.quiet,
                  ),
                ],
              ),
              const SizedBox(width: 3),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: tone.red,
                size: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WarmHeader extends StatelessWidget {
  const _WarmHeader({
    required this.title,
    required this.sub,
    this.icon,
    this.avatar,
    this.onBack,
    this.action,
  });
  final String title, sub;
  final IconData? icon;
  final String? avatar;
  final VoidCallback? onBack;
  final Widget? action;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.fromLTRB(15, 9, 15, 11),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 70),
      child: Row(
        children: [
          if (icon != null || onBack != null) ...[
            Material(
              color:
                  avatar != null
                      ? const Color(0xffe3b6b7)
                      : const Color(0xff581c30),
              borderRadius: BorderRadius.circular(14),
              child:
                  onBack != null
                      ? IconButton(
                        tooltip: 'رجوع',
                        onPressed: onBack,
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: _creamInk,
                          size: 17,
                        ),
                      )
                      : SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(
                          child:
                              avatar != null
                                  ? _warmText(
                                    c,
                                    avatar!,
                                    size: 19,
                                    weight: 700,
                                    color: const Color(0xff581c30),
                                  )
                                  : PortalGlyph(
                                    icon!,
                                    color: _creamInk,
                                    size: 19,
                                  ),
                        ),
                      ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _warmText(
                  c,
                  title,
                  size: 21,
                  weight: 700,
                  color: _WarmTone(c).ink,
                ),
                _warmText(c, sub, size: 12, color: _WarmTone(c).quiet),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 5), action!],
        ],
      ),
    ),
  );
}

List<Record> _futureSlots(Record s, DateTime date) {
  final c =
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  return dayPeriods(s, date.weekday % 7)
      .where(
        (x) => x['is_break'] != true && value(x, 'starts_at').compareTo(c) >= 0,
      )
      .toList();
}

class _WarmHome extends StatefulWidget {
  const _WarmHome({
    required this.data,
    required this.students,
    required this.index,
    required this.date,
    required this.select,
    required this.schedule,
    required this.announce,
    required this.source,
    required this.photos,
    required this.entry,
  });
  final Record data;
  final List<Record> students;
  final int index;
  final DateTime date;
  final ValueChanged<int> select;
  final VoidCallback schedule, announce;
  final GlobalKey source;
  final Map<String, Uint8List> photos;
  final Animation<double> entry;
  @override
  State<_WarmHome> createState() => _WarmHomeState();
}

class _BurgundyPagePhysics extends PageScrollPhysics {
  const _BurgundyPagePhysics({super.parent});
  @override
  _BurgundyPagePhysics applyTo(ScrollPhysics? ancestor) =>
      _BurgundyPagePhysics(parent: buildParent(ancestor));
  @override
  SpringDescription get spring =>
      const SpringDescription(mass: .95, stiffness: 340, damping: 30);
}

class _WarmHomeState extends State<_WarmHome> {
  late final PageController _pager = PageController(initialPage: widget.index);
  bool dragging = false;
  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _WarmHome old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index &&
        !dragging &&
        _pager.hasClients &&
        (_pager.page! - widget.index).abs() > .03) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _pager.jumpToPage(widget.index);
      } else {
        _pager.animateToPage(
          widget.index,
          duration: const Duration(milliseconds: 440),
          curve: portalSpring,
        );
      }
    }
  }

  @override
  Widget build(BuildContext c) {
    final s = widget.students[widget.index], name = kFirst(studentName(s));
    final turns = _futureSlots(s, widget.date);
    final grades = evaluated(_published(s));
    final fee = s['fees'] as Record?;
    final att = rows(s['attendance']);
    final tone = _WarmTone(c);
    final news =
        rows(widget.data['announcements']).toList()..sort(
          (a, b) =>
              value(b, 'published_at').compareTo(value(a, 'published_at')),
        );
    final day = weekdays[widget.date.weekday % 7];
    final multiple = widget.students.length > 1;
    final cardInk = tone.dark ? _creamInk : tone.ink;
    final cardQuiet = tone.dark ? const Color(0xfff0c8d3) : tone.quiet;
    final cardHeight =
        221 + (MediaQuery.textScalerOf(c).scale(18) - 18).clamp(0, 30) * 3.0;
    Widget step(Widget child, double a, double b, double y) =>
        _AuthStage(entry: widget.entry, begin: a, end: b, dy: y, child: child);
    return ListView(
      key: const PageStorageKey('warm-home'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
      children: [
        step(
          AnimatedBuilder(
            animation: _pager,
            builder: (c, kidContent) {
              final page =
                  _pager.hasClients
                      ? _pager.page ?? widget.index.toDouble()
                      : widget.index.toDouble();
              final offset =
                  MediaQuery.disableAnimationsOf(c)
                      ? 0.0
                      : math.sin(math.pi * (page - page.floor()));
              return _LayeredHomeCard(drag: offset, child: kidContent!);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 11),
              child: Column(
                children: [
                  SizedBox(
                    height: cardHeight - (multiple ? 50 : 67),
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n is ScrollStartNotification &&
                            n.dragDetails != null) {
                          dragging = true;
                        }
                        if (n is ScrollEndNotification && dragging) {
                          dragging = false;
                        }
                        return false;
                      },
                      child: PageView.builder(
                        key: const Key('hero-pager'),
                        controller: _pager,
                        dragStartBehavior: DragStartBehavior.down,
                        physics:
                            multiple
                                ? const _BurgundyPagePhysics()
                                : const NeverScrollableScrollPhysics(),
                        itemCount: widget.students.length,
                        onPageChanged: (i) {
                          if (dragging) widget.select(i);
                        },
                        itemBuilder: (c, i) {
                          final kid = widget.students[i];
                          return AnimatedBuilder(
                            animation: _pager,
                            builder: (c, _) {
                              final dx =
                                  MediaQuery.disableAnimationsOf(c) ||
                                          !_pager.hasClients
                                      ? 0.0
                                      : ((_pager.page ??
                                                  widget.index.toDouble()) -
                                              i)
                                          .clamp(-1.0, 1.0);
                              final art =
                                  MediaQuery.sizeOf(c).width < 360
                                      ? 49.0
                                      : 56.0;
                              return Transform.rotate(
                                angle: dx * .023,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 17,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _warmText(
                                              c,
                                              _closedStudent(kid)
                                                  ? _studentStatus(kid)
                                                  : _roleLabel(kid),
                                              size: 12,
                                              weight: 600,
                                              color: cardQuiet,
                                            ),
                                            const SizedBox(height: 4),
                                            _warmText(
                                              c,
                                              studentName(kid),
                                              size: 23,
                                              weight: 700,
                                              color: cardInk,
                                            ),
                                            const SizedBox(height: 4),
                                            _warmText(
                                              c,
                                              groupName(kid).replaceAll(
                                                RegExp(r'شعبة '),
                                                'شعبة\u00a0',
                                              ),
                                              size: 11,
                                              color: cardInk,
                                            ),
                                            const SizedBox(height: 6),
                                            _warmText(
                                              c,
                                              'رقم التسجيل  \u2066${value(kid, 'student_number')}\u2069',
                                              size: 10,
                                              weight: 700,
                                              color: cardQuiet,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Transform.translate(
                                        offset: Offset(dx * 5, 0),
                                        child: ChildPortrait(
                                          key: ValueKey(
                                            'card-photo-${value(kid, 'student_number')}',
                                          ),
                                          size: art,
                                          bytes:
                                              widget.photos[value(kid, 'id')],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  if (multiple)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 17),
                      child: Column(
                        children: [
                          Divider(height: 1, color: tone.line),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _warmText(
                                  c,
                                  'اسحب للتبديل بين الأبناء',
                                  size: 11,
                                  weight: 600,
                                  color: cardInk,
                                ),
                              ),
                              AnimatedBuilder(
                                animation: _pager,
                                builder: (c, _) {
                                  final pos =
                                      _pager.hasClients
                                          ? _pager.page ??
                                              widget.index.toDouble()
                                          : widget.index.toDouble();
                                  return Semantics(
                                    label:
                                        '${count(widget.index + 1)} من ${count(widget.students.length)}',
                                    child: Row(
                                      children: [
                                        for (final (i, _)
                                            in widget.students.indexed)
                                          Container(
                                            width:
                                                6 +
                                                12 *
                                                    (1 - (pos - i).abs()).clamp(
                                                      0.0,
                                                      1.0,
                                                    ),
                                            height: 6,
                                            margin:
                                                const EdgeInsetsDirectional.only(
                                                  start: 5,
                                                ),
                                            decoration: BoxDecoration(
                                              color: Color.lerp(
                                                tone.line,
                                                cardInk,
                                                (1 - (pos - i).abs()).clamp(
                                                  0.0,
                                                  1.0,
                                                ),
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          .40,
          .80,
          20,
        ),
        const SizedBox(height: 17),
        if (_closedStudent(s)) ...[
          _QuietNotice(
            'ملف دراسي سابق',
            'تقدر تراجع السجلات المتاحة للفترة السابقة. لا توجد حصص أو إشعارات جديدة.',
            Icons.inventory_2_outlined,
          ),
          const SizedBox(height: 12),
        ],
        step(
          _WarmPanel(
            key: widget.source,
            corner: 17,
            wave: false,
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const Key('open-warm-schedule'),
                onTap: widget.schedule,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      PortalGlyph(
                        Icons.calendar_month_outlined,
                        color: tone.quiet,
                        size: 18,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _warmText(
                              c,
                              '$day، ${shortDate(isoDay(widget.date))}${turns.isEmpty ? '' : ' · الحصة القادمة'}',
                              size: 10,
                              color: tone.quiet,
                            ),
                            _warmText(
                              c,
                              turns.isEmpty
                                  ? 'الجدول الدراسي'
                                  : periodName(turns.first),
                              size: 14,
                              weight: 700,
                            ),
                          ],
                        ),
                      ),
                      if (turns.isNotEmpty)
                        _warmText(
                          c,
                          turns.length == 1
                              ? 'الجدول'
                              : 'باقي ${count(turns.length - 1)} حصص',
                          size: 10,
                          weight: 600,
                        ),
                      PortalGlyph(
                        Icons.chevron_left,
                        size: 15,
                        color: tone.quiet,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          .50,
          .87,
          13,
        ),
        const SizedBox(height: 13),
        step(
          _FlatHomeSummary(
            name: name,
            attendance: att.isEmpty ? 'غير متاح' : pct(rate(s)),
            grades: grades.isEmpty ? 'غير منشورة' : pct(average(grades)),
            fees:
                canSeeFees(s) && fee != null
                    ? (remaining(fee) == 0 ? 'مسدّدة' : money(remaining(fee)))
                    : null,
          ),
          .54,
          .90,
          12,
        ),
        const SizedBox(height: 13),
        if (news.isNotEmpty)
          step(
            _WarmPanel(
              wave: false,
              corner: 17,
              padding: EdgeInsets.zero,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.announce,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 65),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          PortalGlyph(
                            Icons.campaign_outlined,
                            color: tone.quiet,
                            size: 18,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _warmText(
                                  c,
                                  'من المدرسة',
                                  size: 10,
                                  color: tone.quiet,
                                ),
                                _warmText(
                                  c,
                                  value(news.first, 'title'),
                                  size: 14,
                                  weight: 700,
                                ),
                              ],
                            ),
                          ),
                          PortalGlyph(
                            Icons.chevron_left,
                            color: tone.quiet,
                            size: 15,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            .66,
            .98,
            11,
          ),
        const SizedBox(height: 9),
      ],
    );
  }
}

class _LayeredHomeCard extends StatelessWidget {
  const _LayeredHomeCard({required this.drag, required this.child});
  final double drag;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final dark = _WarmTone(context).dark;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          left: -3,
          right: 5,
          bottom: -4,
          child: Transform.translate(
            offset: Offset(-10 * drag, 0),
            child: Transform.rotate(
              angle: -.035,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color:
                      dark ? const Color(0xff4a2639) : const Color(0xffdbc0bb),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color:
                        dark
                            ? const Color(0xff734355)
                            : const Color(0xffba9195),
                  ),
                ),
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: Offset(3 * drag, -2 * drag),
          child: Transform.rotate(
            angle: -.018 * drag,
            child: DecoratedBox(
              key: const Key('home-burgundy-student-surface'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color:
                      dark ? const Color(0xff5e4053) : const Color(0xffba9195),
                ),
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.bottomRight,
                  colors:
                      dark
                          ? const [
                            Color(0xff402a36),
                            Color(0xff211920),
                            Color(0xff1f1921),
                          ]
                          : const [
                            Color(0xfff7e4d9),
                            Color(0xfff9ecdf),
                            Color(0xfffff5e9),
                          ],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x6009060a),
                    blurRadius: 18,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FlatHomeSummary extends StatelessWidget {
  const _FlatHomeSummary({
    required this.name,
    required this.attendance,
    required this.grades,
    this.fees,
  });
  final String name, attendance, grades;
  final String? fees;
  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c);
    final metrics = [
      ('الحضور', attendance),
      ('النتائج', grades),
      if (fees != null) ('الرسوم', fees!),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: tone.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 10, 2, 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _warmText(c, 'ملخص $name', size: 17, weight: 700),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, m) in metrics.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _warmText(
                            c,
                            m.$1,
                            size: 12,
                            color: tone.quiet,
                            align: TextAlign.center,
                          ),
                          _warmText(
                            c,
                            m.$2,
                            size: i == 2 ? 12 : 15,
                            weight: 700,
                            align: TextAlign.center,
                            dir: m.$2.endsWith('٪') ? TextDirection.ltr : null,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WarmPageList extends StatelessWidget {
  const _WarmPageList(
    this.blocks, {
    this.keyName = 'warm-page',
    this.dock = false,
    this.bottomSpace = 13,
    this.controller,
  });
  final List<Widget> blocks;
  final double bottomSpace;
  final ScrollController? controller;
  final String keyName;
  final bool dock;
  @override
  Widget build(BuildContext c) => ListView(
    key: PageStorageKey(keyName),
    controller: controller,
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: EdgeInsets.fromLTRB(15, 4, 15, bottomSpace),
    children: [
      for (final w in blocks)
        Padding(padding: const EdgeInsets.only(bottom: 11), child: w),
    ],
  );
}

class _WarmAttendance extends StatefulWidget {
  const _WarmAttendance(this.s, this.date, {super.key});
  final Record s;
  final DateTime date;
  @override
  State<_WarmAttendance> createState() => _WarmAttendanceState();
}

class _WarmAttendanceState extends State<_WarmAttendance> {
  late DateTime selected = widget.date;
  int monthOffset = 0;
  static const short = [
    'أحد',
    'اثنين',
    'ثلاثاء',
    'أربعاء',
    'خميس',
    'جمعة',
    'سبت',
  ];
  static const symbols = <String, ({IconData icon, String label})>{
    'present': (icon: Icons.check_rounded, label: 'حضور'),
    'excused': (icon: Icons.close_rounded, label: 'غياب بعذر'),
    'absent': (icon: Icons.question_mark_rounded, label: 'غياب بلا عذر'),
    'late': (icon: Icons.schedule_outlined, label: 'تأخّر'),
  };
  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c), records = rows(widget.s['attendance']);
    final statuses = {
      for (final row in records) value(row, 'date'): value(row, 'status'),
    };
    final first = DateTime(
      widget.date.year,
      widget.date.month + monthOffset,
      1,
    );
    final last = DateTime(first.year, first.month + 1, 0).day,
        offset = first.weekday % 7,
        lines = ((last + offset) / 7).ceil();
    final here = statuses[isoDay(selected)];
    return _WarmPageList(
      [
        _reportCard(
          c,
          'نسبة الحضور المسجّل',
          records.isEmpty ? 'ـ' : pct(rate(widget.s)),
          records.isEmpty
              ? 'لا توجد أيام مسجّلة'
              : '${count(records.length)} يومًا في سجل الحضور',
          Icons.event_available_outlined,
        ),
        _WarmPanel(
          dock: true,
          rose: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _heading(
                c,
                'تقويم الحضور',
                sub: '${months[first.month - 1]} ${count(first.year)}',
                trailing: monthOffset == 0 ? _chip(c, 'الشهر الحالي') : null,
              ),
              Table(
                columnWidths: {
                  for (int i = 0; i < 7; i++) i: const FlexColumnWidth(),
                },
                children: [
                  TableRow(
                    children: [
                      for (final d in short)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: _warmText(
                              c,
                              d,
                              size: 9,
                              weight: 600,
                              align: TextAlign.center,
                              color: tone.quiet,
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (int j = 0; j < lines; j++)
                    TableRow(
                      children: [
                        for (int i = 0; i < 7; i++)
                          Builder(
                            builder: (c) {
                              final n = j * 7 + i + 1 - offset;
                              if (n < 1 || n > last) {
                                return const SizedBox(height: 42);
                              }
                              final d = DateTime(first.year, first.month, n);
                              final k = statuses[isoDay(d)];
                              final h = isoDay(selected) == isoDay(d);
                              final status = symbols[k];
                              return Padding(
                                padding: const EdgeInsets.all(2),
                                child: Material(
                                  color: k == null ? tone.paper : tone.blush,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Semantics(
                                    button: true,
                                    selected: h,
                                    label:
                                        '${fullDate(isoDay(d))}، ${status?.label ?? 'لا يوجد سجل'}',
                                    child: InkWell(
                                      key: ValueKey(
                                        'attendance-day-${isoDay(d)}',
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => selected = d),
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          minHeight: 40,
                                        ),
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border:
                                              h
                                                  ? Border.all(
                                                    color: tone.red,
                                                    width: 2,
                                                  )
                                                  : null,
                                        ),
                                        child: Center(
                                          child: ExcludeSemantics(
                                            child: Wrap(
                                              alignment: WrapAlignment.center,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              spacing: 2,
                                              children: [
                                                _warmText(
                                                  c,
                                                  count(n),
                                                  size: 12,
                                                  weight: 600,
                                                ),
                                                if (status != null)
                                                  Icon(
                                                    status.icon,
                                                    size: 13,
                                                    color: tone.red,
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 9,
                runSpacing: 3,
                children: [
                  for (final m in symbols.values)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(m.icon, size: 13, color: tone.red),
                        const SizedBox(width: 2),
                        _warmText(c, m.label, size: 10, color: tone.quiet),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              _rowsWarm(c, [
                _surfaceRow(
                  c,
                  '${weekdays[selected.weekday % 7]}، ${shortDate(isoDay(selected))}',
                  end: symbols[here]?.label ?? 'لا يوجد سجل بعد',
                ),
              ]),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'الشهر السابق',
                    onPressed:
                        () => setState(() {
                          monthOffset--;
                          selected = DateTime(first.year, first.month - 1);
                        }),
                    icon: Icon(Icons.chevron_right, color: tone.red),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'الشهر التالي',
                    onPressed:
                        () => setState(() {
                          monthOffset++;
                          selected = DateTime(first.year, first.month + 1);
                        }),
                    icon: Icon(Icons.chevron_left, color: tone.red),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
      keyName: 'warm-attendance',
      dock: true,
    );
  }
}

class _WarmFees extends StatelessWidget {
  const _WarmFees(this.s, this.receipt);
  final Record s;
  final ValueChanged<Record> receipt;
  @override
  Widget build(BuildContext c) {
    if (!canSeeFees(s)) {
      return _WarmPageList([
        _WarmPanel(child: _heading(c, 'عرض الرسوم غير متاح لهذا الحساب')),
      ], keyName: 'warm-fees');
    }
    final f = s['fees'] as Record?;
    if (f == null) {
      return _WarmPageList([
        _WarmPanel(child: _heading(c, 'لا توجد رسوم مسجّلة')),
      ], keyName: 'warm-fees');
    }
    final bal = remaining(f);
    final items = rows(f['items']);
    final pays =
        rows(f['payments']).toList()..sort(
          (a, b) => value(b, 'created_at').compareTo(value(a, 'created_at')),
        );
    return _WarmPageList(
      [
        _reportCard(
          c,
          'المتبقي للسداد',
          money(bal),
          bal == 0
              ? 'الرسوم مسدّدة بالكامل'
              : 'المدفوع ${money(amount(f, 'total_paid'))}',
          Icons.account_balance_wallet_outlined,
        ),
        _WarmPanel(
          rose: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _heading(
                c,
                'بنود الرسوم',
                trailing: bal == 0 ? _chip(c, 'مدفوع بالكامل') : null,
              ),
              _rowsWarm(c, [
                for (final x in items)
                  _surfaceRow(
                    c,
                    value(x, 'name'),
                    subtitle:
                        amount(x, 'paid') >=
                                (amount(x, 'amount') - amount(x, 'discount'))
                            ? 'مسدّدة'
                            : 'المدفوع',
                    minHeight: 60,
                    end: money(amount(x, 'paid')),
                  ),
                if (items.isEmpty) _surfaceRow(c, 'لا توجد بنود رسوم'),
              ]),
            ],
          ),
        ),
        _WarmPanel(
          dock: true,
          wave: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _heading(c, pays.length > 1 ? 'سجل الدفعات' : 'آخر دفعة'),
              _rowsWarm(c, [
                for (final x in pays)
                  _surfaceRow(
                    c,
                    methodLabel(value(x, 'payment_method')),
                    subtitle:
                        '${shortDate(value(x, 'created_at'))} · إيصال \u2066${value(x, 'receipt_number', 'ـ')}\u2069',
                    end: money(amount(x, 'amount')),
                    onTap: () => receipt(x),
                  ),
                if (pays.isEmpty) _surfaceRow(c, 'لا توجد دفعات مسجّلة'),
              ]),
            ],
          ),
        ),
      ],
      keyName: 'warm-fees',
      dock: true,
    );
  }
}

class _WarmMore extends StatelessWidget {
  const _WarmMore({
    required this.guardian,
    required this.children,
    required this.photos,
    required this.photosBusy,
    required this.changePhoto,
    required this.removePhoto,
    required this.settings,
    required this.unread,
    required this.entries,
    required this.logout,
    required this.assistantSource,
    required this.scheduleSource,
  });
  final Record guardian;
  final List<Record> children;
  final Map<String, Uint8List> photos;
  final bool photosBusy;
  final ValueChanged<Record> changePhoto, removePhoto;
  final VoidCallback settings;
  final int unread;
  final List<_SchoolNav> entries;
  final VoidCallback logout;
  final GlobalKey assistantSource, scheduleSource;
  Future<void> _showPhotos(BuildContext context) async {
    if (photosBusy) return;
    final result = await showModalBottomSheet<({Record child, bool remove})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder:
          (c) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _heading(
                    c,
                    'صور الأبناء',
                    sub: 'تُحفظ الصورة بشكل مشفّر على هذا الجهاز فقط.',
                  ),
                  for (final child in children)
                    ListTile(
                      leading: ChildPortrait(
                        size: 39,
                        bytes: photos[value(child, 'id')],
                      ),
                      title: Text(studentName(child)),
                      subtitle: Text(
                        photos.containsKey(value(child, 'id'))
                            ? 'تغيير الصورة'
                            : 'إضافة صورة',
                      ),
                      onTap:
                          () => Navigator.pop(c, (child: child, remove: false)),
                      trailing:
                          photos.containsKey(value(child, 'id'))
                              ? IconButton(
                                tooltip: 'إزالة الصورة',
                                icon: const PortalGlyph(Icons.close_rounded),
                                onPressed:
                                    () => Navigator.pop(c, (
                                      child: child,
                                      remove: true,
                                    )),
                              )
                              : null,
                    ),
                ],
              ),
            ),
          ),
    );
    if (result != null) {
      if (result.remove) {
        removePhoto(result.child);
      } else {
        changePhoto(result.child);
      }
    }
  }

  @override
  Widget build(BuildContext c) {
    return _WarmPageList(
      [
        _WarmPanel(
          rose: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _heading(c, 'خدمات المدرسة'),
              _rowsWarm(c, [
                for (final x in entries)
                  _surfaceRow(
                    c,
                    x.name,
                    icon: x.icon,
                    end:
                        x.name == 'الإعلانات' && unread > 0
                            ? '${count(unread)} جديد'
                            : null,
                    onTap: x.tap,
                    key:
                        x.name == 'المساعد'
                            ? assistantSource
                            : x.name == 'الجدول الدراسي'
                            ? scheduleSource
                            : null,
                  ),
              ]),
            ],
          ),
        ),
        _WarmPanel(
          dock: true,
          rose: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _heading(c, 'الحساب', sub: value(guardian, 'full_name')),
              _rowsWarm(c, [
                _surfaceRow(
                  c,
                  'الإعدادات وحسابي',
                  subtitle: 'الحساب، المظهر، الأمان والخصوصية',
                  icon: Icons.settings_outlined,
                  onTap: settings,
                  key: const Key('open-account-settings'),
                ),
                _surfaceRow(
                  c,
                  'صور الأبناء',
                  subtitle:
                      'تُحفظ لهذا الحساب على هذا الجهاز ولا تُرسل إلى المدرسة.',
                  icon: Icons.photo_camera_outlined,
                  onTap: () => _showPhotos(c),
                ),
                _surfaceRow(c, 'تسجيل الخروج', onTap: logout),
              ]),
            ],
          ),
        ),
      ],
      keyName: 'warm-more',
      dock: true,
    );
  }
}

class _WarmChat extends StatefulWidget {
  const _WarmChat({
    required this.student,
    required this.now,
    required this.conversations,
    super.key,
  });
  final Map<String, _WarmThread> conversations;
  final Record student;
  final DateTime now;
  @override
  State<_WarmChat> createState() => _WarmChatState();
}

class _WarmThread {
  _WarmThread(Record record, DateTime now)
    : brain = LocalAssistant(record, now);
  final LocalAssistant brain;
  final messages = <({bool mine, String text})>[];
}

class _WarmChatState extends State<_WarmChat>
    with SingleTickerProviderStateMixin {
  final draft = TextEditingController();
  final scroll = ScrollController();
  _WarmThread get thread => widget.conversations.putIfAbsent(
    value(widget.student, 'student_number'),
    () => _WarmThread(widget.student, widget.now),
  );
  List<({bool mine, String text})> get chat => thread.messages;
  late final AnimationController animate;
  @override
  void initState() {
    super.initState();
    animate = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 385),
      value: 1,
    );
  }

  @override
  void dispose() {
    draft.dispose();
    scroll.dispose();
    animate.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _WarmChat old) {
    super.didUpdateWidget(old);
    if (old.student != widget.student) {
      draft.clear();
      animate.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && scroll.hasClients) scroll.jumpTo(0);
      });
    }
  }

  void send() {
    final q = draft.text.trim();
    if (q.isEmpty) return;
    draft.clear();
    final reply = thread.brain.reply(q);
    setState(
      () => chat.addAll([(mine: true, text: q), (mine: false, text: reply)]),
    );
    if (!MediaQuery.disableAnimationsOf(context)) animate.forward(from: 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) scroll.jumpTo(0);
    });
  }

  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c), short = kFirst(studentName(widget.student));
    final msg = [
      (
        mine: false,
        text:
            'مرحبًا! أنا مساعد العمرابي. اسألني عن جدول $short أو الحضور أو النتائج أو الرسوم.',
      ),
      ...chat,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: _WarmPanel(
        rose: true,
        dock: true,
        padding: const EdgeInsets.fromLTRB(11, 10, 11, 5),
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _warmText(
                c,
                'يعتمد على بيانات هذه الجلسة',
                size: 11,
                color: tone.quiet,
              ),
            ),
            const SizedBox(height: 5),
            Expanded(
              child: ListView.builder(
                controller: scroll,
                reverse: true,
                key: ValueKey(
                  'warm-thread-${value(widget.student, 'student_number')}',
                ),
                padding: const EdgeInsets.only(top: 6),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: msg.length,
                itemBuilder: (c, k) {
                  final x = msg[msg.length - 1 - k];
                  final recent = msg.length > 1 && k < 2;
                  return PortalReveal(
                    key: ValueKey('chat-bubble-motion-${msg.length - 1 - k}'),
                    animation: recent ? animate : kAlwaysCompleteAnimation,
                    start: x.mine ? 0 : .20,
                    end: x.mine ? .75 : 1,
                    dx: x.mine ? 9 : -9,
                    dy: 4,
                    child: Align(
                      alignment:
                          x.mine
                              ? AlignmentDirectional.centerEnd
                              : AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: .88,
                        alignment:
                            x.mine
                                ? AlignmentDirectional.centerEnd
                                : AlignmentDirectional.centerStart,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color:
                                x.mine ? const Color(0xff661c32) : tone.paper,
                            borderRadius: BorderRadiusDirectional.only(
                              topStart: Radius.circular(x.mine ? 17 : 6),
                              topEnd: Radius.circular(x.mine ? 6 : 17),
                              bottomStart: const Radius.circular(17),
                              bottomEnd: const Radius.circular(17),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _warmText(
                                c,
                                x.mine ? 'أنت' : 'المساعد',
                                size: 11,
                                weight: 700,
                                color:
                                    x.mine ? const Color(0xfff7d4d0) : tone.red,
                              ),
                              _warmText(
                                c,
                                x.text,
                                size: 13,
                                color: x.mine ? _creamInk : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('chat-composer'),
                    controller: draft,
                    maxLength: 240,
                    buildCounter:
                        (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) => null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => send(),
                    decoration: _warmInput(c, 'اكتب سؤالك هنا', label: false),
                  ),
                ),
                const SizedBox(width: 7),
                ValueListenableBuilder(
                  valueListenable: draft,
                  builder:
                      (c, txt, _) => IconButton.filled(
                        key: const Key('chat-send'),
                        tooltip: 'إرسال',
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xff581c30),
                          foregroundColor: _creamInk,
                          minimumSize: const Size(45, 45),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        onPressed: txt.text.trim().isEmpty ? null : send,
                        icon: const Icon(Icons.send_outlined, size: 19),
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration _warmInput(
  BuildContext c,
  String name, {
  String? hint,
  Widget? suffix,
  bool label = true,
}) {
  final tone = _WarmTone(c);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(13),
    borderSide: BorderSide(color: tone.line),
  );
  return InputDecoration(
    hintText: hint ?? (!label ? name : null),
    labelText: label ? name : null,
    suffixIcon: suffix,
    filled: true,
    fillColor: tone.dark ? tone.paper : const Color(0xfffff8ec),
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    enabledBorder: border,
    border: border,
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: tone.red, width: 1.5),
    ),
    hintStyle: TextStyle(
      color: tone.quiet,
      fontFamily: 'PlexArabic',
      fontSize: 12,
    ),
    labelStyle: TextStyle(
      color: tone.quiet,
      fontFamily: 'PlexArabic',
      fontWeight: FontWeight.w600,
    ),
  );
}

class _ContainerFlight extends CustomClipper<RRect> {
  const _ContainerFlight(this.from, this.t);
  final Rect from;
  final double t;
  @override
  RRect getClip(Size s) => RRect.fromRectAndRadius(
    Rect.lerp(from, Offset.zero & s, t)!,
    Radius.circular(lerpDoubleWarm(19, 0, t)),
  );
  @override
  bool shouldReclip(_ContainerFlight old) => old.t != t || old.from != from;
}

double lerpDoubleWarm(double a, double b, double t) => a + (b - a) * t;
