import 'dart:math' as math;
import 'package:intl/intl.dart';

typedef Record = Map<String, dynamic>;
List<Record> rows(Object? data) => (data as List? ?? const []).cast<Record>();
String value(Record record, String key, [String fallback = '']) =>
    (record[key]?.toString().trim().isNotEmpty ?? false)
        ? record[key].toString()
        : fallback;
num amount(Record record, String key) => record[key] as num? ?? 0;
num remaining(Record fees) =>
    fees['balance'] as num? ??
    math.max(
      0,
      amount(fees, 'total_due') -
          amount(fees, 'total_discounts') -
          amount(fees, 'total_paid'),
    );
bool canSeeFees(Record student) => student['can_view_fees'] == true;
String groupName(Record student) =>
    '${value(student, 'grade_name')} · ${value(student, 'section_name')}'
        .replaceAll(' — ', '، ');
String studentName(Record student) => value(student, 'full_name');
const weekdays = [
  'الأحد',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
];
const months = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];
String isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String arabDigits(Object n) => n.toString().replaceAllMapped(
  RegExp(r'[0-9]'),
  (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)],
);
String schoolDecimal(num n) =>
    arabDigits(NumberFormat('0.##', 'en').format(n)).replaceAll('.', '٫');
String detailedPercent(num n) => '${schoolDecimal(n)}٪';
String count(num n) => arabDigits(n.round());
String pct(num n) => '${count(n)}٪';
String money(num n) =>
    '${arabDigits(NumberFormat('#,##0.##', 'en').format(n)).replaceAll(',', '٬').replaceAll('.', '٫')} ج.س';
String shortDate(String raw) {
  final d = DateTime.tryParse(raw);
  return d == null ? 'غير محدد' : '${count(d.day)} ${months[d.month - 1]}';
}

String fullDate(String raw) {
  final d = DateTime.tryParse(raw);
  return d == null ? 'غير محدد' : '${shortDate(raw)} ${count(d.year)}';
}

String periodName(Record entry) =>
    entry['is_break'] == true
        ? value(entry, 'label', 'استراحة')
        : value(entry, 'subject', 'حصة');
String periodKey(Record r) =>
    '${value(r, 'starts_at')}|${value(r, 'ends_at')}|${amount(r, 'period_order')}|${r['is_break']}';
List<Record> dayPeriods(Record s, int day) =>
    rows(s['schedule']).where((e) => e['weekday'] == day).toList()
      ..sort((a, b) => periodKey(a).compareTo(periodKey(b)));
List<Record> weekSlots(Record s) {
  final map = {for (final e in rows(s['schedule'])) periodKey(e): e};
  return map.values.toList()
    ..sort((a, b) => periodKey(a).compareTo(periodKey(b)));
}

String statusLabel(String status) => switch (status) {
  'present' => 'حضور',
  'absent' => 'غياب',
  'late' => 'تأخر',
  'excused' => 'غياب بعذر',
  _ => 'بلا سجل',
};
String methodLabel(String method) => switch (method.toLowerCase()) {
  'cash' => 'نقدًا',
  'bank' || 'bank_transfer' || 'transfer' => 'تحويل مصرفي',
  'check' || 'cheque' => 'شيك',
  'card' => 'بطاقة',
  'online' || 'electronic' || 'mobile_money' => 'دفع إلكتروني',
  _ => 'غير محددة',
};
List<Record> evaluated(Iterable<Record> grades) =>
    grades
        .where(
          (g) =>
              g['score'] is num &&
              g['is_absent'] != true &&
              amount(g, 'max_score') > 0,
        )
        .toList();
num percentage(Record g) =>
    (amount(g, 'score') * 100 / amount(g, 'max_score')).clamp(0, 100);
num average(List<Record> grades) =>
    grades.map(percentage).reduce((a, b) => a + b) / grades.length;
List<({String date, num percent})> trend(Iterable<Record> grades) {
  final byDate = <String, List<Record>>{};
  for (final g in evaluated(grades)) {
    final d = DateTime.tryParse(value(g, 'graded_at', value(g, 'created_at')));
    if (d != null) byDate.putIfAbsent(isoDay(d), () => []).add(g);
  }
  final sorted = byDate.keys.toList()..sort();
  return [
    for (final d in sorted.skip(math.max(0, sorted.length - 6)))
      (date: d, percent: average(byDate[d]!)),
  ];
}
