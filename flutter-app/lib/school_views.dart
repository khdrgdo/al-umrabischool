part of 'main.dart';

List<Record> _published(Record s) =>
    rows(s['grades']).where((x) {
      final state = value(x, 'status');
      return x['published'] != false && (state.isEmpty || state == 'published');
    }).toList();
bool _isDaughter(Record s) => value(s, 'relation') == 'ابنة';
bool _closedStudent(Record s) =>
    {'graduated', 'transferred'}.contains(value(s, 'status'));
String _roleLabel(Record s) => _isDaughter(s) ? 'الطالبة' : 'الطالب';
String _studentStatus(Record s) => switch (value(s, 'status')) {
  'graduated' => _isDaughter(s) ? 'متخرجة' : 'متخرج',
  'transferred' => _isDaughter(s) ? 'منقولة' : 'منقول',
  _ => _isDaughter(s) ? 'ابنة' : 'ابن',
};
double _authEase(double t, double start, double end) => Curves.easeInOutCubic
    .transform(((t - start) / (end - start)).clamp(0.0, 1.0));

class _AuthStage extends StatelessWidget {
  const _AuthStage({
    required this.entry,
    required this.begin,
    required this.end,
    required this.dy,
    required this.child,
  });
  final Animation<double> entry;
  final double begin, end, dy;
  final Widget child;
  @override
  Widget build(BuildContext c) => AnimatedBuilder(
    animation: entry,
    child: child,
    builder: (c, w) {
      final p =
          MediaQuery.disableAnimationsOf(c)
              ? 1.0
              : _authEase(entry.value, begin, end);
      return Opacity(
        opacity: p,
        child: Transform.translate(offset: Offset(0, dy * (1 - p)), child: w),
      );
    },
  );
}

class _QuietNotice extends StatelessWidget {
  const _QuietNotice(this.title, this.note, this.icon);
  final String title, note;
  final IconData icon;
  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c);
    return _WarmPanel(
      wave: false,
      rose: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: tone.blush,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: PortalGlyph(icon, color: tone.red, size: 21),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _warmText(c, title, size: 16, weight: 700),
                const SizedBox(height: 3),
                _warmText(c, note, size: 13, color: tone.quiet),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _contactChannel = MethodChannel('sd.alumrabi.parent/contacts');
Uri? _schoolContact(Record school, bool whats) {
  if (whats) {
    final number = value(school, 'whatsapp_number').replaceFirst('+', '');
    if (RegExp(r'^[1-9][0-9]{7,14}$').hasMatch(number)) {
      return Uri.https('wa.me', '/$number');
    }
    return null;
  }
  final url = Uri.tryParse(value(school, 'facebook_url'));
  if (url == null ||
      url.scheme != 'https' ||
      url.userInfo.isNotEmpty ||
      url.hasPort ||
      !{
        'facebook.com',
        'www.facebook.com',
        'm.facebook.com',
      }.contains(url.host) ||
      url.pathSegments.isEmpty) {
    return null;
  }
  return url;
}

class _ContactButtons extends StatelessWidget {
  const _ContactButtons(this.school);
  final Record school;
  Future<void> open(BuildContext c, bool whats) async {
    final u = _schoolContact(school, whats);
    if (u != null) {
      try {
        if (await _contactChannel.invokeMethod<bool>('open', {
              'url': u.toString(),
            }) ==
            true) {
          return;
        }
      } on MissingPluginException {
        /* Preview on a non-Android host. */
      } on PlatformException {
        /* Show the graceful state below. */
      }
    }
    if (c.mounted) {
      ScaffoldMessenger.of(c).showSnackBar(
        SnackBar(
          content: Text(
            u == null
                ? 'لم يصل رابط رسمي لهذه القناة.'
                : 'تعذّر فتح الرابط على هذا الجهاز.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _warmText(
            c,
            'تواصل مع المدرسة',
            size: 12,
            weight: 700,
            color: tone.quiet,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 3,
            children: [
              for (final (whats, title, icon) in [
                (true, 'واتساب', FontAwesomeIcons.whatsapp),
                (false, 'فيسبوك', FontAwesomeIcons.facebook),
              ])
                Tooltip(
                  message:
                      _schoolContact(school, whats) == null
                          ? 'قناة $title غير متاحة حاليًا'
                          : 'افتح $title',
                  child: OutlinedButton.icon(
                    key: ValueKey(
                      whats ? 'contact-whatsapp' : 'contact-facebook',
                    ),
                    onPressed: () => open(c, whats),
                    icon: FaIcon(
                      icon,
                      size: 17,
                      color:
                          whats
                              ? const Color(0xff17804c)
                              : const Color(0xff1877f2),
                    ),
                    label: Text(title, style: TextStyle(color: tone.ink)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      side: BorderSide(color: tone.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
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
}

class _CompactSchedule extends StatefulWidget {
  const _CompactSchedule(this.s, this.date, {super.key});
  final Record s;
  final DateTime date;
  @override
  State<_CompactSchedule> createState() => _CompactScheduleState();
}

class _CompactScheduleState extends State<_CompactSchedule> {
  late int day = widget.date.weekday % 7;
  bool week = false;
  final _scroll = ScrollController(keepScrollOffset: false);
  void selectView({required bool weekly, int? index}) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      week = weekly;
      if (index != null) day = index;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String get now =>
      '${widget.date.hour.toString().padLeft(2, '0')}:${widget.date.minute.toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c), s = widget.s, today = widget.date.weekday % 7;
    if (_closedStudent(s)) {
      return _WarmPageList([
        _QuietNotice(
          'لا جدول حالي',
          'هذه صفحة سجل سابق. لا توجد حصص قادمة لهذا الطالب.',
          Icons.calendar_month_outlined,
        ),
      ], keyName: 'warm-schedule');
    }
    if (rows(s['schedule']).isEmpty) {
      return _WarmPageList([
        _QuietNotice(
          'الجدول غير منشور',
          'عند إتاحة المدرسة الجدول، ستظهر أوقات الحصص والفسح هنا.',
          Icons.calendar_month_outlined,
        ),
      ], keyName: 'warm-schedule');
    }
    final selected = dayPeriods(s, day),
        next = day == today ? _futureSlots(s, widget.date).firstOrNull : null;
    final reliability = next != null ? periodKey(next) : null;
    Widget modeButton(
      String title,
      bool selected,
      VoidCallback click,
      Key key,
    ) => Expanded(
      child: Semantics(
        selected: selected,
        child: Material(
          color: selected ? tone.blush : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: BorderSide(color: selected ? tone.red : tone.line),
          ),
          child: InkWell(
            key: key,
            onTap: click,
            borderRadius: BorderRadius.circular(11),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                child: Center(
                  child: _warmText(
                    c,
                    title,
                    size: 13,
                    weight: selected ? 700 : 500,
                    align: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return _WarmPageList(
      [
        _WarmPanel(
          wave: false,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heading(c, 'جدول الحصص', sub: 'الحصص مرتبة من بداية اليوم'),
              Row(
                children: [
                  modeButton(
                    'حسب اليوم',
                    !week,
                    () => selectView(weekly: false),
                    const Key('schedule-day-view'),
                  ),
                  const SizedBox(width: 6),
                  modeButton(
                    'نظرة أسبوعية',
                    week,
                    () => selectView(weekly: true),
                    const Key('schedule-week-view'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (week)
          _WarmPanel(
            wave: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _heading(
                  c,
                  'الأسبوع الدراسي',
                  sub: 'اختر يومًا لعرض حصصه بالتفصيل',
                ),
                _rowsWarm(c, [
                  for (var i = 0; i < 7; i++)
                    _surfaceRow(
                      c,
                      weekdays[i],
                      key: ValueKey('week-day-$i'),
                      subtitle:
                          dayPeriods(s, i).isEmpty
                              ? 'لا توجد حصص'
                              : dayPeriods(s, i)
                                  .where((x) => x['is_break'] != true)
                                  .take(2)
                                  .map(periodName)
                                  .join(' · '),
                      end:
                          dayPeriods(s, i).isEmpty
                              ? null
                              : '${count(dayPeriods(s, i).where((x) => x['is_break'] != true).length)} حصص',
                      onTap: () => selectView(weekly: false, index: i),
                    ),
                ]),
              ],
            ),
          )
        else ...[
          LayoutBuilder(
            builder: (c, b) {
              final choices = [
                for (var i = 0; i < 7; i++)
                  if (i < 5 || i == day || dayPeriods(s, i).isNotEmpty) i,
              ];
              final scale = MediaQuery.textScalerOf(c).scale(12) / 12;
              const gap = 5.0;
              final fit = ((b.maxWidth + gap) / (65 * scale + gap))
                  .floor()
                  .clamp(1, 7);
              final cols =
                  fit >= choices.length
                      ? choices.length
                      : ((choices.length + 1) ~/ 2).clamp(1, fit);
              final width = (b.maxWidth - (cols - 1) * gap) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final i in choices)
                    SizedBox(
                      width: width,
                      child: Semantics(
                        selected: i == day,
                        child: Material(
                          color: i == day ? tone.blush : Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                            side: BorderSide(
                              color: i == day ? tone.red : tone.line,
                            ),
                          ),
                          child: InkWell(
                            key: ValueKey('schedule-day-$i'),
                            borderRadius: BorderRadius.circular(11),
                            onTap: () => selectView(weekly: false, index: i),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 6,
                                ),
                                child: Center(
                                  child: _warmText(
                                    c,
                                    weekdays[i],
                                    size: 12,
                                    weight: i == day ? 700 : 500,
                                    align: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          if (selected.isEmpty)
            const _QuietNotice(
              'لا حصص في هذا اليوم',
              'اختر يومًا آخر من الجدول.',
              Icons.event_outlined,
            )
          else
            _WarmPanel(
              wave: false,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _heading(
                    c,
                    weekdays[day],
                    sub: day == today ? 'اليوم' : null,
                  ),
                  for (final (i, session) in selected.indexed) ...[
                    if (i > 0) Divider(color: tone.line, height: 1),
                    Builder(
                      builder: (c) {
                        final rest = session['is_break'] == true,
                            starts = value(session, 'starts_at'),
                            ends = value(session, 'ends_at');
                        final current =
                            day == today &&
                            starts.compareTo(now) <= 0 &&
                            ends.compareTo(now) > 0;
                        final isNext =
                            reliability == periodKey(session) && !current;
                        return Container(
                          key: ValueKey('schedule-period-$i'),
                          constraints: const BoxConstraints(minHeight: 53),
                          padding: const EdgeInsets.symmetric(
                            vertical: 7,
                            horizontal: 4,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 58,
                                child: Column(
                                  children: [
                                    _warmText(
                                      c,
                                      arabDigits(starts),
                                      size: 14,
                                      weight: 700,
                                      dir: TextDirection.ltr,
                                    ),
                                    _warmText(
                                      c,
                                      arabDigits(ends),
                                      size: 11,
                                      color: tone.quiet,
                                      dir: TextDirection.ltr,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _warmText(
                                      c,
                                      periodName(session),
                                      size: 15,
                                      weight: 700,
                                      color: rest ? tone.quiet : null,
                                    ),
                                    if (value(session, 'room').isNotEmpty &&
                                        !rest)
                                      _warmText(
                                        c,
                                        arabDigits(value(session, 'room')),
                                        size: 11,
                                        color: tone.quiet,
                                      ),
                                    if (current || isNext)
                                      _warmText(
                                        c,
                                        current ? 'الآن' : 'الحصة التالية',
                                        size: 11,
                                        color: tone.red,
                                        weight: 700,
                                      ),
                                  ],
                                ),
                              ),
                              if (rest)
                                PortalGlyph(
                                  Icons.schedule_outlined,
                                  color: tone.quiet,
                                  size: 17,
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
      keyName: 'warm-schedule',
      bottomSpace: 25,
      controller: _scroll,
    );
  }
}

String _term(Record x) => switch (value(x, 'term', value(x, 'term_name'))) {
  'term_1' || 'الفصل الأول' || 'الفصل الدراسي الأول' => 'الفصل الأول',
  'term_2' || 'الفصل الثاني' || 'الفصل الدراسي الثاني' => 'الفصل الثاني',
  'annual' || 'العام الدراسي' => 'العام الدراسي',
  _ => 'دون فصل محدد',
};
String _assessmentType(Record x) => switch (value(x, 'assessment_type')) {
  'midyear' || 'midterm' => 'امتحان منتصف العام',
  'final' => 'الامتحان النهائي',
  'teacher' || 'teacher_exam' => 'اختبار المعلّم',
  'coursework' => 'أعمال السنة',
  _ => switch (value(x, 'term', value(x, 'term_name'))) {
    'midterm' => 'امتحان منتصف العام',
    'final' => 'الامتحان النهائي',
    _ => 'دون نوع محدد',
  },
};
String _year(Record x) =>
    value(x, 'academic_year', value(x, 'academic_year_name', 'دون سنة محددة'));
bool _hasScore(Record x) =>
    x['is_absent'] != true && x['score'] is num && amount(x, 'max_score') > 0;
String _mark(Record x) =>
    x['is_absent'] == true
        ? 'غائب'
        : _hasScore(x)
        ? '\u2066${schoolDecimal(amount(x, 'score'))}\u2069 من \u2066${schoolDecimal(amount(x, 'max_score'))}\u2069'
        : 'دون درجة';

class _AssessmentCard extends StatelessWidget {
  const _AssessmentCard(this.g);
  final Record g;
  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c),
        hasScore = _hasScore(g),
        limit = amount(g, 'max_score');
    Widget number(String label, num n, {bool percent = false}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _warmText(c, label, color: tone.quiet, size: 12),
        const SizedBox(height: 2),
        _warmText(
          c,
          percent ? detailedPercent(n) : schoolDecimal(n),
          dir: TextDirection.ltr,
          weight: 700,
          size: 18,
        ),
      ],
    );
    return _WarmPanel(
      wave: false,
      rose: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading(
            c,
            value(g, 'title', 'تقييم دراسي'),
            sub: '${_term(g)} · ${_assessmentType(g)} · ${_year(g)}',
          ),
          if (value(g, 'graded_at').isNotEmpty)
            _warmText(
              c,
              'تاريخ التقييم: ${fullDate(value(g, 'graded_at'))}',
              color: tone.quiet,
              size: 12,
            ),
          const SizedBox(height: 12),
          if (!hasScore)
            _warmText(
              c,
              g['is_absent'] == true
                  ? 'غائب عن التقييم'
                  : 'لا توجد درجة مسجّلة',
              size: 21,
              weight: 700,
            )
          else ...[
            _warmText(c, 'الدرجة المحصّلة', size: 12, color: tone.quiet),
            Wrap(
              spacing: 8,
              runSpacing: 3,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _warmText(
                  c,
                  schoolDecimal(amount(g, 'score')),
                  dir: TextDirection.ltr,
                  size: 33,
                  weight: 700,
                ),
                _warmText(
                  c,
                  'من أصل \u2066${schoolDecimal(limit)}\u2069',
                  size: 14,
                  color: tone.quiet,
                ),
              ],
            ),
            Divider(height: 20, color: tone.line),
            Wrap(
              spacing: 27,
              runSpacing: 10,
              children: [
                number('النسبة', percentage(g), percent: true),
                if (amount(g, 'pass_score') > 0)
                  number(
                    'حد النجاح من ${schoolDecimal(limit)}',
                    amount(g, 'pass_score'),
                  ),
              ],
            ),
          ],
          if (value(g, 'comment').isNotEmpty) ...[
            const SizedBox(height: 8),
            _warmText(c, value(g, 'comment')),
          ],
        ],
      ),
    );
  }
}

class _DetailedResults extends StatefulWidget {
  const _DetailedResults(this.student, this.subjects);
  final Record student;
  final VoidCallback subjects;
  @override
  State<_DetailedResults> createState() => _DetailedResultsState();
}

class _DetailedResultsState extends State<_DetailedResults> {
  String? term, year, assessmentType;
  @override
  void didUpdateWidget(_DetailedResults old) {
    super.didUpdateWidget(old);
    final list = _published(widget.student);
    if (value(old.student, 'id') != value(widget.student, 'id') ||
        !list.map(_term).contains(term)) {
      term = null;
    }
    if (value(old.student, 'id') != value(widget.student, 'id') ||
        !list.map(_assessmentType).contains(assessmentType)) {
      assessmentType = null;
    }
    if (value(old.student, 'id') != value(widget.student, 'id') ||
        !list.map(_year).contains(year)) {
      year = null;
    }
  }

  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c),
        list = _published(widget.student)..sort(
          (a, b) => value(b, 'graded_at').compareTo(value(a, 'graded_at')),
        );
    final years = list.map(_year).toSet().toList(),
        terms = list.map(_term).toSet().toList(),
        types = list.map(_assessmentType).toSet().toList();
    final filtered =
        list
            .where(
              (x) =>
                  (term == null || _term(x) == term) &&
                  (assessmentType == null ||
                      _assessmentType(x) == assessmentType) &&
                  (year == null || _year(x) == year),
            )
            .toList();
    final valid = evaluated(filtered), bySubject = <String, List<Record>>{};
    for (final x in filtered) {
      bySubject
          .putIfAbsent(value(x, 'subject_name', 'مادة غير محددة'), () => [])
          .add(x);
    }
    final absent = filtered.where((x) => x['is_absent'] == true).length,
        graph = trend(filtered);
    void open(String title, List<Record> group) => Navigator.of(c).push(
      MaterialPageRoute(
        builder:
            (_) => Secondary(
              title: title,
              subtitle: studentName(widget.student),
              body: _WarmPageList([for (final g in group) _AssessmentCard(g)]),
            ),
      ),
    );
    Widget filter(
      String label,
      String? sel,
      List<String> options,
      ValueChanged<String?> update,
    ) => DropdownButtonFormField<String>(
      value: sel ?? '',
      isExpanded: true,
      key: ValueKey('$label/${value(widget.student, 'id')}/$sel'),
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem(value: '', child: Text('الكل')),
        for (final x in options)
          DropdownMenuItem(
            value: x,
            child: Text(x, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (x) => update(x == '' ? null : x),
    );
    if (list.isEmpty) {
      return _WarmPageList([
        const _QuietNotice(
          'لا نتائج منشورة',
          'تظهر هنا نتائج الامتحانات بعد اعتماد المدرسة ونشرها. غياب النتيجة لا يعني درجة صفر.',
          Icons.bar_chart_rounded,
        ),
        OutlinedButton(
          onPressed: widget.subjects,
          child: const Text('المواد الدراسية'),
        ),
      ], keyName: 'warm-results');
    }
    return _WarmPageList([
      if (_closedStudent(widget.student))
        const _QuietNotice(
          'سجل دراسي سابق',
          'النتائج المنشورة المتاحة من فترة الدراسة في المدرسة.',
          Icons.inventory_2_outlined,
        ),
      _WarmPanel(
        rose: true,
        wave: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading(
              c,
              'النتائج المنشورة',
              sub: 'متوسط التقييمات المعروضة، وليس معدل الشهادة الرسمي',
            ),
            Wrap(
              spacing: 16,
              runSpacing: 9,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _warmText(
                  c,
                  valid.isEmpty ? 'غير متاح' : pct(average(valid)),
                  size: 31,
                  weight: 700,
                  dir: TextDirection.ltr,
                ),
                _warmText(
                  c,
                  '${count(valid.length)} بدرجة · ${count(absent)} غياب',
                  size: 13,
                  color: tone.quiet,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (years.length > 1) ...[
              filter(
                'العام الدراسي',
                year,
                years,
                (x) => setState(() => year = x),
              ),
              const SizedBox(height: 9),
            ],
            filter(
              'الفصل الدراسي',
              term,
              terms,
              (x) => setState(() => term = x),
            ),
            const SizedBox(height: 9),
            filter(
              'نوع التقييم',
              assessmentType,
              types,
              (x) => setState(() => assessmentType = x),
            ),
          ],
        ),
      ),
      if (bySubject.isEmpty)
        const _QuietNotice(
          'لا نتائج توافق الفلاتر',
          'اختر فصلًا أو نوع تقييم أو سنة مختلفة.',
          Icons.filter_alt_outlined,
        )
      else
        _WarmPanel(
          wave: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _heading(
                c,
                'التفاصيل حسب المادة',
                sub: 'اختر مادة لرؤية كل تقييم ودرجته وتاريخه',
              ),
              _rowsWarm(c, [
                for (final e in bySubject.entries)
                  _surfaceRow(
                    c,
                    e.key,
                    key: ValueKey('result-subject-${e.key}'),
                    subtitle:
                        '${count(e.value.length)} تقييم · ${value(e.value.first, 'title')}',
                    end: _mark(e.value.first),
                    onTap: () => open(e.key, e.value),
                    icon: Icons.menu_book_outlined,
                  ),
              ]),
            ],
          ),
        ),
      if (graph.length > 1)
        _WarmPanel(
          wave: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _heading(
                c,
                'آخر التقييمات حسب التاريخ',
                sub: 'متوسط النسب في كل يوم، دون احتساب الغياب',
              ),
              _rowsWarm(c, [
                for (final v in graph.reversed)
                  _surfaceRow(c, fullDate(v.date), end: pct(v.percent)),
              ]),
            ],
          ),
        ),
      OutlinedButton(
        onPressed: widget.subjects,
        child: const Text('المواد والمدرسون'),
      ),
    ], keyName: 'warm-results');
  }
}

class _SchoolSubjects extends StatelessWidget {
  const _SchoolSubjects({required this.student, this.picker});
  final Record student;
  final Widget? picker;
  @override
  Widget build(BuildContext c) {
    final subjects = rows(student['subjects']);
    return Secondary(
      title: 'المواد الدراسية',
      subtitle: studentName(student),
      action: picker,
      body: _WarmPageList([
        if (subjects.isEmpty)
          const _QuietNotice(
            'لا توجد مواد منشورة',
            'ستظهر هنا أسماء المواد عند نشرها.',
            Icons.menu_book_outlined,
          ),
        if (subjects.isNotEmpty)
          _WarmPanel(
            wave: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _heading(
                  c,
                  'المواد المسجّلة',
                  sub: 'المعلّم وعدد الحصص في الأسبوع إن توفّرا',
                ),
                _rowsWarm(c, [
                  for (final e in subjects)
                    _surfaceRow(
                      c,
                      value(e, 'subject_name', 'مادة دراسية'),
                      icon: Icons.menu_book_outlined,
                      subtitle: value(
                        e,
                        'teacher_name',
                        'اسم المعلّم غير متاح',
                      ),
                      end:
                          e['weekly_periods'] is num
                              ? '${count(amount(e, 'weekly_periods'))} / أسبوع'
                              : null,
                    ),
                ]),
              ],
            ),
          ),
      ], keyName: 'school-subject-list'),
    );
  }
}

class _PaymentDetails extends StatelessWidget {
  const _PaymentDetails({
    required this.student,
    required this.payment,
    required this.school,
  });
  final Record student, payment;
  final String school;
  @override
  Widget build(BuildContext c) => Secondary(
    title: 'تفاصيل السداد',
    subtitle: studentName(student),
    body: _WarmPageList([
      _WarmPanel(
        rose: true,
        wave: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(c, 'المبلغ المدفوع', sub: school),
            _warmText(
              c,
              money(amount(payment, 'amount')),
              size: 26,
              weight: 700,
            ),
          ],
        ),
      ),
      _WarmPanel(
        wave: false,
        child: _rowsWarm(c, [
          _surfaceRow(
            c,
            'مرجع العملية',
            subtitle: value(payment, 'receipt_number', 'غير متاح'),
            icon: Icons.receipt_long_outlined,
          ),
          _surfaceRow(
            c,
            'تاريخ السداد',
            subtitle: fullDate(value(payment, 'created_at')),
            icon: Icons.calendar_today_outlined,
          ),
          _surfaceRow(
            c,
            'طريقة الدفع',
            subtitle: methodLabel(value(payment, 'payment_method')),
            icon: Icons.account_balance_wallet_outlined,
          ),
          if (value(payment, 'fee_name').isNotEmpty)
            _surfaceRow(
              c,
              'البند',
              subtitle: value(payment, 'fee_name'),
              icon: Icons.list_alt_outlined,
            ),
        ]),
      ),
      const _QuietNotice(
        'للمراجعة فقط',
        'هذا العرض ليس مستند إثبات دفع. راجع المدرسة إذا احتجت إيصالًا معتمدًا.',
        Icons.info_outline,
      ),
    ], keyName: 'school-payment-detail'),
  );
}
