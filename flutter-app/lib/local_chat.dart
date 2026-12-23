import 'package:flutter/material.dart';
import 'data.dart';
import 'legacy.dart' show kTime;
import 'main.dart' show Secondary;
import 'style.dart';
import 'portal_motion.dart';

enum _Topic { schedule, attendance, results, fees }

String _normalize(String value) =>
    value
        .toLowerCase()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670ـ]'), '')
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'[^\w\u0621-\u063A\u0641-\u064A\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

bool _has(String query, List<String> phrases) => phrases.any((phrase) {
  final word = _normalize(phrase);
  return word.isNotEmpty &&
      (' $query '.contains(' $word ') || ' $query '.contains(' و$word '));
});

class LocalAssistant {
  LocalAssistant(this.student, this.now);
  final Record student;
  final DateTime now;
  _Topic? _last;
  DateTime? _day;

  String reply(String prompt) {
    final q = _normalize(prompt);
    final name = studentName(student).split(' ').first;
    final subjectNames = {
      for (final row in [
        ...rows(student['subjects']),
        ...rows(student['grades']),
      ])
        if (value(row, 'subject_name').isNotEmpty) value(row, 'subject_name'),
    };
    final subject =
        subjectNames.where((s) {
          final full = _normalize(s);
          return _has(q, [s, full.split(' ').last]);
        }).firstOrNull;
    final explicit = <_Topic>[
      if (_has(q, [
        'جدول',
        'الجدول',
        'حصص',
        'الحصص',
        'حصة',
        'الحصة',
        'الحصه',
        'درس',
        'دروس',
        'عندو شنو',
        'عندها شنو',
        'عنده شنو',
        'حصة كم',
        'فراغ',
        'الفسحة',
        'schedule',
        'class',
        'period',
      ]))
        _Topic.schedule,
      if (_has(q, [
        'حضور',
        'الحضور',
        'حضر',
        'حضرت',
        'حاضرة',
        'حاضر',
        'غياب',
        'الغياب',
        'غاب',
        'غابت',
        'غايب',
        'غايبة',
        'التأخير',
        'متأخر',
        'داوم',
        'دوام',
        'attendance',
        'absent',
      ]))
        _Topic.attendance,
      if (_has(q, [
        'نتيجة',
        'النتيجة',
        'النتائج',
        'نتائج',
        'درجات',
        'الدرجات',
        'الدرجة',
        'درجته',
        'درجتها',
        'معدل',
        'المعدل',
        'معدله',
        'معدلها',
        'علامات',
        'العلامات',
        'جاب',
        'جابت',
        'results',
        'grades',
      ]))
        _Topic.results,
      if (_has(q, [
        'رسوم',
        'الرسوم',
        'دفع',
        'دفعت',
        'مدفوع',
        'المدفوع',
        'مدفوعات',
        'المتبقي',
        'متبقي',
        'الباقي',
        'باقي',
        'قسط',
        'أقساط',
        'مصاريف',
        'مبلغ',
        'إيصال',
        'fees',
        'balance',
      ]))
        _Topic.fees,
    ];
    final date = _date(q);
    final justFollowing =
        q.split(' ').length <= 8 &&
        _has(q, [
          'طيب',
          'طب',
          'كم',
          'بكم',
          'دي',
          'ده',
          'أول',
          'آخر',
          'أولها',
          'آخرها',
          'الأولى',
          'الأخيرة',
          'والباقي',
          'طيب وبكرة',
          'أي ساعة',
          'متى',
        ]);
    if (explicit.isEmpty) {
      if ((subject != null || _has(q, ['أعلى', 'أقل', 'أفضل'])) &&
          (_last == null || _last == _Topic.results)) {
        explicit.add(_Topic.results);
      } else if (_has(q, ['السلام عليكم', 'سلام عليكم'])) {
        return 'وعليكم السلام! كيف أساعدك؟ أقدر أراجع معك جدول $name أو الحضور أو النتائج أو الرسوم.';
      } else if (_has(q, [
        'مرحبا',
        'مرحباً',
        'أهلا',
        'هلا',
        'هاي',
        'سلام',
        'صباح الخير',
        'مساء الخير',
        'hello',
        'hi',
      ])) {
        return 'مرحبًا! كيف أساعدك؟ أقدر أراجع معك جدول $name أو الحضور أو النتائج أو الرسوم.';
      } else if (_has(q, [
        'شكرا',
        'مشكور',
        'تسلم',
        'يعطيك العافية',
        'thanks',
      ])) {
        return 'العفو! لو عندك سؤال آخر عن $name، أنا معك.';
      } else if (_last != null &&
          (date != null || justFollowing || subject != null)) {
        explicit.add(_last!);
      }
    }
    if (explicit.isEmpty) {
      return 'ما فهمت قصدك. أقدر أجاوب من سجل $name عن الجدول والحضور والنتائج والرسوم. جرّب مثلًا: «عندو شنو بكرة؟» أو «كم باقي من الرسوم؟».';
    }
    final chosen =
        date ??
        (explicit.length == 1 && explicit.single == _last && justFollowing
            ? _day
            : null);
    _last = explicit.last;
    _day = chosen;
    return [
      for (final topic in explicit)
        switch (topic) {
          _Topic.schedule => _schedule(q, name, chosen ?? now, subject),
          _Topic.attendance => _attendance(q, name, chosen),
          _Topic.results => _results(q, name, subject, chosen),
          _Topic.fees => _fees(q, name),
        },
    ].join('\n\n');
  }

  DateTime? _date(String q) {
    if (_has(q, ['اليوم', 'الليلة', 'النهاردة', 'today'])) return now;
    if (_has(q, ['بكره', 'بكرة', 'غدا', 'غد', 'tomorrow'])) {
      return DateTime(now.year, now.month, now.day + 1);
    }
    if (_has(q, ['امبارح', 'أمس', 'مبارح', 'yesterday'])) {
      return DateTime(now.year, now.month, now.day - 1);
    }
    for (final (i, day) in weekdays.indexed) {
      if (_has(q, [day, if (i == 1) 'الإثنين'])) {
        return DateTime(
          now.year,
          now.month,
          now.day + (i - now.weekday % 7) % 7,
        );
      }
    }
    return null;
  }

  String _schedule(String q, String name, DateTime when, String? subject) {
    if (_has(q, ['اسبوع', 'الاسبوع', 'اسبوعي', 'الاسبوعي', 'الاسبوعيه'])) {
      final summary = <String>[];
      for (final (i, day) in weekdays.indexed) {
        final lessons =
            dayPeriods(student, i)
                .where(
                  (e) =>
                      e['is_break'] != true &&
                      (subject == null || subject == periodName(e)),
                )
                .toList();
        if (lessons.isNotEmpty) {
          summary.add(
            subject == null
                ? '$day: ${count(lessons.length)} حصص'
                : '$day: ${lessons.map((e) => kTime(value(e, 'starts_at'))).join('، ')}',
          );
        }
      }
      return summary.isEmpty
          ? 'ما في حصص مسجلة في جدول $name الأسبوعي.'
          : 'الجدول الأسبوعي لـ$name${subject == null ? '' : '، $subject'}:\n${summary.join('\n')}\nإذا داير التفاصيل، اسألني عن يوم معيّن.';
    }
    final day = weekdays[when.weekday % 7];
    final lessons =
        dayPeriods(
          student,
          when.weekday % 7,
        ).where((e) => e['is_break'] != true).toList();
    if (_has(q, ['الفسحة', 'الاستراحة', 'فسحة'])) {
      final pause =
          dayPeriods(
            student,
            when.weekday % 7,
          ).where((e) => e['is_break'] == true).firstOrNull;
      return pause == null
          ? 'ما في فسحة مسجلة ليوم $day.'
          : 'الفسحة يوم $day من ${kTime(value(pause, 'starts_at'))} إلى ${kTime(value(pause, 'ends_at'))}.';
    }
    if (lessons.isEmpty) return 'ما في حصص مسجلة لـ$name يوم $day.';
    if (subject != null) {
      final matches = lessons.where((e) => periodName(e) == subject);
      return matches.isEmpty
          ? '$subject ما موجودة في جدول $name يوم $day.'
          : 'مواعيد $subject يوم $day:\n${matches.map(_lesson).join('\n')}';
    }
    if (_has(q, ['أول', 'الأول', 'الأولى', 'أولها', 'البداية', 'متين يبدأ'])) {
      return 'أول حصة لـ$name يوم $day: ${_lesson(lessons.first)}.';
    }
    if (_has(q, [
      'آخر',
      'الأخيرة',
      'الاخير',
      'آخرها',
      'متين يخلص',
      'متى ينتهي',
    ])) {
      return 'آخر حصة لـ$name يوم $day: ${_lesson(lessons.last)}.';
    }
    if (_has(q, ['القادمة', 'الجايه', 'الجاي', 'التالية']) &&
        isoDay(when) == isoDay(now)) {
      final clock =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final next =
          lessons
              .where((e) => value(e, 'starts_at').compareTo(clock) >= 0)
              .firstOrNull;
      return next == null
          ? 'ما في حصة قادمة مسجلة اليوم.'
          : 'الحصة القادمة لـ$name: ${_lesson(next)}.';
    }
    if (_has(q, ['عدد', 'كم', 'كم عدد']) &&
        !_has(q, ['كم الساعة', 'الساعة كم'])) {
      return 'عدد حصص $name يوم $day: ${count(lessons.length)}، بدون الفسحة.';
    }
    return 'جدول $name يوم $day:\n${lessons.map(_lesson).join('\n')}';
  }

  String _lesson(Record e) {
    final room = value(e, 'room');
    return '${periodName(e)} · ${kTime(value(e, 'starts_at'))} إلى ${kTime(value(e, 'ends_at'))}${room.isEmpty ? '' : ' · $room'}';
  }

  String _attendance(String q, String name, DateTime? when) {
    final a = rows(student['attendance']);
    if (when != null) {
      final date = isoDay(when);
      final entry =
          a.where((e) => value(e, 'date').startsWith(date)).firstOrNull;
      return entry == null
          ? 'ما في تسجيل حضور لـ$name يوم ${shortDate(date)}. ده ما معناه غياب.'
          : '$name، ${shortDate(date)}: ${statusLabel(value(entry, 'status'))}.';
    }
    if (a.isEmpty) return 'ما في سجل حضور لـ$name في السجل المتاح.';
    int total(String status) =>
        a.where((e) => value(e, 'status') == status).length;
    final sorted =
        a
            .map((e) => value(e, 'date'))
            .where((d) => DateTime.tryParse(d) != null)
            .toList()
          ..sort();
    final period =
        sorted.isEmpty
            ? ''
            : ' من ${shortDate(sorted.first)} إلى ${shortDate(sorted.last)}';
    if (_has(q, ['غياب', 'الغياب', 'غاب', 'غابت']) && _has(q, ['كم', 'عدد'])) {
      return 'في سجل $name$period: غياب دون عذر ${count(total('absent'))}، وغياب بعذر ${count(total('excused'))}.';
    }
    final rate = (total('present') + total('late')) / a.length * 100;
    return 'الحضور المسجّل لـ$name: ${pct(rate)} من ${count(a.length)} سجل$period.\n${[
      for (final s in ['present', 'late', 'excused', 'absent']) '${statusLabel(s)}: ${count(total(s))}',
    ].join(' · ')}';
  }

  String _results(String q, String name, String? subject, DateTime? when) {
    final grades = evaluated(rows(student['grades']));
    final g =
        grades
            .where(
              (e) =>
                  (subject == null || value(e, 'subject_name') == subject) &&
                  (when == null ||
                      value(
                        e,
                        'graded_at',
                        value(e, 'created_at'),
                      ).startsWith(isoDay(when))),
            )
            .toList();
    if (g.isEmpty && when != null) {
      return 'ما في نتيجة منشورة ومؤرخة لـ$name يوم ${shortDate(isoDay(when))}${subject == null ? '' : ' في $subject'}.';
    }
    if (g.isEmpty) {
      return subject == null
          ? 'ما في درجات منشورة لـ$name في السجل المتاح.'
          : 'ما في درجات منشورة لـ$name في $subject.';
    }
    final ranked =
        g.toList()..sort((a, b) => percentage(b).compareTo(percentage(a)));
    String score(Record e) =>
        '${value(e, 'subject_name')} (${pct(percentage(e))})';
    if (_has(q, ['أعلى', 'الاعلى', 'افضل'])) {
      return 'أعلى نتيجة لـ$name: ${score(ranked.first)}.';
    }
    if (_has(q, ['أقل', 'الاقل', 'أضعف'])) {
      return 'أقل نتيجة لـ$name: ${score(ranked.last)}.';
    }
    if (_has(q, ['آخر', 'احدث', 'الأخيرة'])) {
      final dated =
          g
              .where(
                (e) =>
                    DateTime.tryParse(
                      value(e, 'graded_at', value(e, 'created_at')),
                    ) !=
                    null,
              )
              .toList()
            ..sort(
              (a, b) => DateTime.parse(
                value(b, 'graded_at', value(b, 'created_at')),
              ).compareTo(
                DateTime.parse(value(a, 'graded_at', value(a, 'created_at'))),
              ),
            );
      if (dated.isNotEmpty) {
        final recent = dated.first;
        return 'آخر نتيجة مؤرخة لـ$name: ${score(recent)}، ${shortDate(value(recent, 'graded_at', value(recent, 'created_at')))}.';
      }
      return 'النتائج المنشورة لـ$name ما فيها تاريخ يحدد آخر نتيجة.';
    }
    if (subject != null) {
      return '$subject لـ$name: ${pct(average(g))} من ${count(g.length)} نتيجة منشورة.';
    }
    return 'المعدل العام: ${pct(average(g))} لـ$name من ${count(g.length)} نتائج منشورة.\nأعلى نتيجة: ${score(ranked.first)}.';
  }

  String _fees(String q, String name) {
    if (!canSeeFees(student)) return 'عرض رسوم $name غير متاح لهذا الحساب.';
    final f = student['fees'] as Record?;
    if (f == null) return 'ما في رسوم مسجلة لـ$name.';
    if (_has(q, ['ايصال', 'الإيصال', 'اخر دفعه', 'اخر دفعة'])) {
      final payments =
          rows(f['payments'])
              .where((e) => DateTime.tryParse(value(e, 'created_at')) != null)
              .toList()
            ..sort(
              (a, b) => DateTime.parse(
                value(b, 'created_at'),
              ).compareTo(DateTime.parse(value(a, 'created_at'))),
            );
      if (payments.isEmpty) return 'ما في دفعة مؤرخة لـ$name في السجل المتاح.';
      final p = payments.first;
      return 'آخر دفعة مسجلة لـ$name: ${money(amount(p, 'amount'))} يوم ${shortDate(value(p, 'created_at'))}. تقدر تفتح إيصالها من تبويب الرسوم.';
    }
    if (_has(q, ['المدفوع', 'مدفوع', 'دفعت', 'دفعنا'])) {
      return 'المدفوع لـ$name: ${money(amount(f, 'total_paid'))}.';
    }
    final balance = remaining(f);
    return balance == 0
        ? 'رسوم $name مسدّدة بالكامل حسب السجل المحلي. المدفوع: ${money(amount(f, 'total_paid'))}.'
        : 'المتبقي من رسوم $name: ${money(balance)}. المدفوع: ${money(amount(f, 'total_paid'))}.';
  }
}

class Helper extends StatefulWidget {
  const Helper({
    super.key,
    required this.student,
    required this.now,
    this.picker,
  });
  final Record student;
  final Widget? picker;
  final DateTime now;
  @override
  State<Helper> createState() => _HelperState();
}

class _ChatThread {
  _ChatThread(Record student, DateTime now)
    : brain = LocalAssistant(student, now);
  final LocalAssistant brain;
  final messages = <({bool mine, String text})>[];
}

class _HelperState extends State<Helper> with SingleTickerProviderStateMixin {
  late final AnimationController _sendMotion;

  @override
  void initState() {
    super.initState();
    _sendMotion = AnimationController(
      vsync: this,
      value: 1,
      duration: const Duration(milliseconds: 300),
    );
  }

  bool? _reduced;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced && _reduced == false) _sendMotion.value = 1;
    _reduced = reduced;
  }

  final _draft = TextEditingController();
  final _scroll = ScrollController(keepScrollOffset: false);
  final _threads = <String, _ChatThread>{};
  _ChatThread get _thread => _threads.putIfAbsent(
    value(widget.student, 'student_number', studentName(widget.student)),
    () => _ChatThread(widget.student, widget.now),
  );

  @override
  void didUpdateWidget(covariant Helper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.student != oldWidget.student) {
      _draft.clear();
      _sendMotion.value = 1;
      _showNewest();
    }
  }

  void _showNewest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients && _scroll.offset != 0) {
        _scroll.jumpTo(0);
      }
    });
  }

  void _send() {
    final input = _draft.text.trim();
    if (input.isEmpty) return;
    final thread = _thread;
    final reply = thread.brain.reply(input);
    _draft.clear();
    setState(
      () => thread.messages.addAll([
        (mine: true, text: input),
        (mine: false, text: reply),
      ]),
    );
    if (_reduced != true) _sendMotion.forward(from: 0);
    _showNewest();
  }

  @override
  void dispose() {
    _draft.dispose();
    _scroll.dispose();
    _sendMotion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    final messages = [
      (
        mine: false,
        text:
            'مرحبًا! أنا مساعد العمرابي. اسألني عن جدول ${studentName(widget.student).split(' ').first} أو الحضور أو النتائج أو الرسوم.\nمثلًا: «شنو أول حصة اليوم؟»',
      ),
      ..._thread.messages,
    ];
    return Secondary(
      title: 'المساعد',
      subtitle: studentName(widget.student),
      action: widget.picker,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
            child: Text(
              'يعتمد على بيانات هذه الجلسة',
              style: t.textTheme.bodySmall?.copyWith(color: inkMuted(context)),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: ListView.builder(
              key: PageStorageKey(value(widget.student, 'student_number')),
              controller: _scroll,
              reverse: messages.length > 1,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final ordinal = messages.length - 1 - index;
                final m = messages[ordinal];
                final newPair = messages.length > 1 && index < 2;
                return PortalReveal(
                  key: ValueKey('chat-bubble-motion-$ordinal'),
                  animation: newPair ? _sendMotion : kAlwaysCompleteAnimation,
                  start: m.mine ? 0 : .23,
                  end: m.mine ? .75 : 1,
                  dx: m.mine ? 9 : -9,
                  dy: 4,
                  minimumOpacity: .55,
                  child: LayoutBuilder(
                    builder:
                        (context, limits) => Align(
                          alignment:
                              m.mine
                                  ? AlignmentDirectional.centerEnd
                                  : AlignmentDirectional.centerStart,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: limits.maxWidth * .86,
                            ),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    m.mine
                                        ? const Color(0xff7a1022)
                                        : c.surface,
                                border:
                                    m.mine
                                        ? null
                                        : Border.all(color: c.outlineVariant),
                                borderRadius: BorderRadiusDirectional.only(
                                  topStart: const Radius.circular(17),
                                  topEnd: const Radius.circular(17),
                                  bottomStart: Radius.circular(m.mine ? 17 : 4),
                                  bottomEnd: Radius.circular(m.mine ? 4 : 17),
                                ),
                              ),
                              child: Semantics(
                                liveRegion: !m.mine && index == 0,
                                label: m.mine ? 'أنت' : 'المساعد',
                                child: Text(
                                  m.text,
                                  style: t.textTheme.bodyMedium?.copyWith(
                                    color: m.mine ? Colors.white : c.onSurface,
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
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 12, 9),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('chat-composer'),
                    controller: _draft,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    maxLength: 240,
                    buildCounter:
                        (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) => null,
                    decoration: const InputDecoration(
                      hintText: 'اكتب رسالتك',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _draft,
                  builder:
                      (_, input, _) => IconButton.filled(
                        key: const Key('chat-send'),
                        tooltip: 'إرسال',
                        onPressed: input.text.trim().isEmpty ? null : _send,
                        icon: const Icon(Icons.send),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
