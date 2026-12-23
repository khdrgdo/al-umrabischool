import 'dart:convert';
import 'package:flutter/services.dart';
import 'data.dart';
import 'device_settings.dart';
import 'school_gateway.dart';

/// Local data provider for a private installation. Implement SchoolGateway to
/// change data sources; the widgets never authenticate against embedded accounts.
class PrivateSchool implements SchoolGateway {
  PrivateSchool({Record? seed, this.device = const PortalDevice()})
    : _seed = seed;
  final PortalDevice device;
  final Record? _seed;
  final _active = <SchoolSession>{};
  static const cases = <String, String>{
    'FAMILY-410': 'family',
    'FAMILY-411': 'one',
    'FAMILY-412': 'unlinked',
    'FAMILY-413': 'suspended',
    'FAMILY-414': 'graduate',
    'FAMILY-415': 'transferred',
    'FAMILY-416': 'unposted',
    'FAMILY-417': 'limited',
    'FAMILY-418': 'offline',
    'FAMILY-419': 'notificationsOff',
  };
  static const passphrase = 'Visit17Family';
  Future<Record>? _records;
  final read = <String, Set<String>>{};
  Future<Record> get source =>
      _records ??=
          _seed != null
              ? Future.value(_seed)
              : rootBundle
                  .loadString('assets/records.json')
                  .then((x) => jsonDecode(x) as Record);
  @override
  Future<SchoolSession> signIn(String account, String password) async {
    final code = account.trim().toUpperCase(), state = cases[code];
    if (state == null || password != passphrase) {
      throw const SchoolFailure(SchoolIssue.invalid);
    }
    final s = SchoolSession(state, state);
    _active.add(s);
    return s;
  }

  @override
  Future<SchoolSession> renew(SchoolSession session) async {
    if (!_active.contains(session)) {
      throw const SchoolFailure(SchoolIssue.expired);
    }
    return session;
  }

  @override
  Future<Record> dashboard(SchoolSession session) async {
    final state = session.accessToken;
    if (!_active.contains(session)) {
      throw const SchoolFailure(SchoolIssue.expired);
    }
    if (state == 'suspended') throw const SchoolFailure(SchoolIssue.blocked);
    final data = await source;
    final scope = 'guardian-$state';
    try {
      final fromDevice = await device.profile(scope);
      read.putIfAbsent(state, () => {}).addAll(fromDevice.read);
    } on DeviceSettingIssue {
      /* Main checks lock state before presenting records. */
    }
    final kids = rows(data['children']);
    final son = kids.firstWhere(
      (x) => x['relation'] == 'ابن' && rows(x['grades']).isNotEmpty,
      orElse: () => kids.first,
    );
    final daughter = kids.firstWhere(
      (x) => x['relation'] == 'ابنة',
      orElse: () => kids.first,
    );
    final roster = switch (state) {
      'one' => [daughter],
      'unlinked' => <Record>[],
      'graduate' => [
        {...son, 'status': 'graduated'},
      ],
      'transferred' => [
        {...daughter, 'status': 'transferred'},
      ],
      'unposted' => [
        {
          ...daughter,
          'grades': <Record>[],
          'attendance': <Record>[],
          'schedule': <Record>[],
          'subjects': <Record>[],
          'fees': null,
        },
      ],
      'limited' => [
        {...daughter, 'can_view_fees': false, 'receives_notifications': false},
      ],
      _ => kids,
    };
    final notices = [
      for (final n in rows(data['announcements']))
        if (n['targeted'] != true ||
            roster.any(
              (kid) =>
                  kid['id'] == n['student_id'] &&
                  kid['receives_notifications'] == true &&
                  kid['status'] == 'active',
            ))
          {
            ...n,
            'read_at':
                read[state]?.contains(value(n, 'id')) == true
                    ? 'read'
                    : n['read_at'],
          },
    ];
    final obj = validateGuardianDashboard({
      ...data,
      'guardian': {
        ...data['guardian'] as Record,
        'id': scope,
        'account_code': cases.entries.firstWhere((e) => e.value == state).key,
      },
      'children': roster,
      'announcements': notices,
    });
    return {
      ...obj,
      'notice_mode':
          state == 'offline'
              ? 'offline'
              : state == 'notificationsOff'
              ? 'disabled'
              : 'inbox',
    };
  }

  @override
  Future<Record> contacts() async => (await source)['school'] as Record;
  @override
  Future<void> activate(String account, String code, String password) async =>
      throw const SchoolFailure(SchoolIssue.activation);
  @override
  Future<void> markRead(SchoolSession session, List<String> ids) async {
    final d = await dashboard(session);
    if (d['notice_mode'] == 'offline') {
      throw const SchoolFailure(SchoolIssue.unavailable);
    }
    final allowed = rows(d['announcements']).map((e) => value(e, 'id')).toSet();
    final filtered = ids.where(allowed.contains).toSet().toList();
    if (!await device.saveReads('guardian-${session.accessToken}', filtered)) {
      throw const SchoolFailure(SchoolIssue.unavailable);
    }
    read.putIfAbsent(session.accessToken, () => {}).addAll(filtered);
  }

  @override
  bool get sendsReports => false;

  @override
  Future<void> submitReport(
    SchoolSession session,
    String category,
    String body,
  ) async => throw const SchoolFailure(SchoolIssue.reportUnavailable);

  @override
  Future<void> signOut(SchoolSession session) async {
    _active.remove(session);
  }
}
