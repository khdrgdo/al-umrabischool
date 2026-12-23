import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'data.dart';

const schoolOrigin = 'https://al-umrabischool.lovable.app';
const _dataOrigin =
    'https://c--8b91830b-7424-4960-81c7-67e94cdfd28d-prod.lovable.cloud';
// This is the published, unprivileged project key from the school's Android client.
// It identifies the client project, not the guardian and not a server credential.
const _publishableKey = 'sb_publishable_Cfv0pugkUHNlXrkWNX45JQ_ebr24viE';
const _liveGuardianAccess = bool.fromEnvironment(
  'ALUMRABI_LIVE_GUARDIAN_APPROVED',
);

enum SchoolIssue {
  unavailable('تعذّر الاتصال بالمدرسة. تأكّد من الاتصال وحاول مرة أخرى.'),
  notReady('الدخول غير متاح حتى تجهّز إدارة المدرسة هذه النسخة.'),
  invalid('تحقّق من معرّف الحساب وكلمة المرور.'),
  blocked('الحساب موقوف أو غير مفعل. راجع إدارة المدرسة.'),
  expired('انتهت الجلسة. سجّل الدخول من جديد.'),
  activation('تعذّر التفعيل. تحقّق من الرمز أو اطلب رمزًا جديدًا من المدرسة.'),
  reportInvalid('اكتب وصفًا من ٥ إلى ٥٠٠ حرف.'),
  reportLimited('بلغت الحد اليومي للبلاغات. حاول غدًا.'),
  reportUnavailable(
    'تعذّر تأكيد وصول البلاغ. راجع المدرسة قبل إرسال نسخة أخرى.',
  ),
  limited('محاولات كثيرة. جرّب مرة أخرى لاحقًا.'),
  unexpected('تعذّر قراءة البيانات من المدرسة. حاول مرة أخرى لاحقًا.');

  const SchoolIssue(this.message);
  final String message;
}

class SchoolFailure implements Exception {
  const SchoolFailure(this.issue);
  final SchoolIssue issue;
}

class SchoolSession {
  const SchoolSession(this.accessToken, this.refreshToken);
  final String accessToken, refreshToken;
}

abstract interface class SchoolGateway {
  Future<SchoolSession> signIn(String account, String password);
  Future<SchoolSession> renew(SchoolSession session);
  Future<Record> dashboard(SchoolSession session);
  Future<Record> contacts();
  Future<void> activate(String account, String code, String password);
  Future<void> markRead(SchoolSession session, List<String> ids);
  Future<void> signOut(SchoolSession session);
  bool get sendsReports;
  Future<void> submitReport(
    SchoolSession session,
    String category,
    String body,
  );
}

typedef SchoolRequest =
    Future<({int status, Record body})> Function(
      Uri uri, {
      required String method,
      required Map<String, String> headers,
      Record? payload,
    });

class ConnectedSchool implements SchoolGateway {
  const ConnectedSchool({
    this.request = schoolHttp,
    this.live = _liveGuardianAccess,
  });
  final SchoolRequest request;
  final bool live;
  void _requireLive() {
    if (!live) throw const SchoolFailure(SchoolIssue.notReady);
  }

  Future<({int status, Record body})> _api(
    String path, {
    Record? payload,
    SchoolSession? session,
  }) => request(
    Uri.parse('$_dataOrigin$path'),
    method: 'POST',
    headers: {
      'apikey': _publishableKey,
      if (session != null) 'Authorization': 'Bearer ${session.accessToken}',
    },
    payload: payload ?? const {},
  );
  SchoolSession _tokens(Record body) {
    final access = value(body, 'access_token'),
        refresh = value(body, 'refresh_token');
    if (access.isEmpty || refresh.isEmpty) {
      throw const SchoolFailure(SchoolIssue.unexpected);
    }
    return SchoolSession(access, refresh);
  }

  @override
  Future<SchoolSession> signIn(String account, String password) async {
    _requireLive();
    final r = await _api(
      '/auth/v1/token?grant_type=password',
      payload: {
        'email': '${account.trim().toLowerCase()}@parents.alumrabi.invalid',
        'password': password,
      },
    );
    if (r.status == 429) throw const SchoolFailure(SchoolIssue.limited);
    if (r.status >= 400 && r.status < 500) {
      throw const SchoolFailure(SchoolIssue.invalid);
    }
    _success(r.status);
    return _tokens(r.body);
  }

  @override
  Future<SchoolSession> renew(SchoolSession session) async {
    _requireLive();
    final r = await _api(
      '/auth/v1/token?grant_type=refresh_token',
      payload: {'refresh_token': session.refreshToken},
    );
    if (r.status == 400 || r.status == 401 || r.status == 403) {
      throw const SchoolFailure(SchoolIssue.expired);
    }
    _success(r.status);
    return _tokens(r.body);
  }

  @override
  Future<Record> dashboard(SchoolSession session) async {
    _requireLive();
    final r = await _api(
      '/rest/v1/rpc/parent_get_dashboard_data',
      session: session,
    );
    if (r.status == 401) throw const SchoolFailure(SchoolIssue.expired);
    if (r.status == 403) throw const SchoolFailure(SchoolIssue.blocked);
    _success(r.status);
    return validateGuardianDashboard(r.body);
  }

  @override
  Future<Record> contacts() async {
    final r = await request(
      Uri.parse('$schoolOrigin/api/public/school-contact'),
      method: 'GET',
      headers: const {},
    );
    _success(r.status);
    return {
      'name': value(r.body, 'name'),
      'whatsapp_number': value(r.body, 'whatsapp_number'),
      'facebook_url': value(r.body, 'facebook_url'),
    };
  }

  @override
  Future<void> activate(String account, String code, String password) async {
    _requireLive();
    final r = await request(
      Uri.parse('$schoolOrigin/api/public/parent-auth'),
      method: 'POST',
      headers: const {},
      payload: {
        'account_code': account.trim().toUpperCase(),
        'activation_code': code.trim(),
        'password': password,
      },
    );
    if (r.status == 429) throw const SchoolFailure(SchoolIssue.limited);
    if (r.status >= 400 && r.status < 500) {
      throw const SchoolFailure(SchoolIssue.activation);
    }
    _success(r.status);
    if (r.body['ok'] != true) throw const SchoolFailure(SchoolIssue.unexpected);
  }

  @override
  Future<void> markRead(SchoolSession session, List<String> ids) async {
    if (ids.isEmpty) return;
    _requireLive();
    final r = await _api(
      '/rest/v1/rpc/parent_mark_announcements_read',
      session: session,
      payload: {'p_ids': ids.toSet().take(100).toList()},
    );
    if (r.status == 401) throw const SchoolFailure(SchoolIssue.expired);
    if (r.status == 403) throw const SchoolFailure(SchoolIssue.blocked);
    _success(r.status);
  }

  @override
  bool get sendsReports => live;

  @override
  Future<void> submitReport(
    SchoolSession session,
    String category,
    String body,
  ) async {
    _requireLive();
    final text = body.trim();
    if (!{'bug', 'question', 'suggestion'}.contains(category) ||
        text.runes.length < 5 ||
        text.runes.length > 500) {
      throw const SchoolFailure(SchoolIssue.reportInvalid);
    }
    ({int status, Record body}) r;
    try {
      r = await _api(
        '/rest/v1/rpc/parent_submit_report',
        session: session,
        payload: {
          'p_category': category,
          'p_body': text,
          'p_student_id': null,
          'p_app_version': const String.fromEnvironment(
            'ALUMRABI_APP_VERSION',
            defaultValue: '1.4.1',
          ),
          'p_device': null,
        },
      );
    } on SchoolFailure {
      throw const SchoolFailure(SchoolIssue.reportUnavailable);
    }
    if (r.status == 401) throw const SchoolFailure(SchoolIssue.expired);
    if (r.status == 403 || r.body['error'] == 'NOT_ALLOWED') {
      throw const SchoolFailure(SchoolIssue.blocked);
    }
    if (r.status == 429 || r.body['error'] == 'RATE_LIMITED') {
      throw const SchoolFailure(SchoolIssue.reportLimited);
    }
    if (r.body['error'] == 'INVALID') {
      throw const SchoolFailure(SchoolIssue.reportInvalid);
    }
    if (r.status != 200 ||
        r.body['ok'] != true ||
        value(r.body, 'id').isEmpty) {
      throw const SchoolFailure(SchoolIssue.reportUnavailable);
    }
  }

  @override
  Future<void> signOut(SchoolSession session) async {
    if (!live) return;
    await _api('/auth/v1/logout?scope=local', session: session);
  }
}

void _success(int status) {
  if (status == 429) throw const SchoolFailure(SchoolIssue.limited);
  if (status < 200 || status >= 300) {
    throw const SchoolFailure(SchoolIssue.unavailable);
  }
}

Record validateGuardianDashboard(Record payload) {
  final error = value(payload, 'error');
  if ({
    'ACCOUNT_SUSPENDED',
    'ACCOUNT_INACTIVE',
    'NOT_REGISTERED',
  }.contains(error)) {
    throw const SchoolFailure(SchoolIssue.blocked);
  }
  if (error.isNotEmpty) throw const SchoolFailure(SchoolIssue.unexpected);
  final g = payload['guardian'];
  if (g is! Record || value(g, 'id').isEmpty || payload['children'] is! List) {
    throw const SchoolFailure(SchoolIssue.unexpected);
  }
  if (value(g, 'status') != 'active') {
    throw const SchoolFailure(SchoolIssue.blocked);
  }
  final unique = <String>{};
  final children = <Record>[];
  for (final item in payload['children'] as List) {
    if (item is! Record) throw const SchoolFailure(SchoolIssue.unexpected);
    final id = value(item, 'id');
    if (id.isEmpty || !unique.add(id)) {
      throw const SchoolFailure(SchoolIssue.unexpected);
    }
    final status = value(item, 'status');
    final historical = {
      'graduated',
      'transferred',
      'withdrawn',
      'inactive',
      'suspended',
      'archived',
    }.contains(status);
    // Known production statuses only. Unknown/missing status never exposes records by default.
    if (status != 'active' && !historical) continue;
    children.add({
      ...item,
      'can_view_fees': item['can_view_fees'] == true && !historical,
      'receives_notifications':
          item['receives_notifications'] == true && !historical,
      'grades': recordsOrEmpty(item['grades']),
      'attendance': recordsOrEmpty(item['attendance']),
      'schedule': historical ? <Record>[] : recordsOrEmpty(item['schedule']),
      'subjects': recordsOrEmpty(item['subjects']),
      if (item['can_view_fees'] != true || historical) 'fees': null,
    });
  }
  final seenNotices = <String>{};
  return {
    'guardian': {
      'id': value(g, 'id'),
      'full_name': value(g, 'full_name'),
      'account_code': value(g, 'account_code'),
      'phone': value(g, 'phone'),
      'status': 'active',
    },
    'school':
        payload['school'] is Record
            ? payload['school']
            : const <String, dynamic>{},
    'children': children,
    'announcements': [
      for (final n in recordsOrEmpty(payload['announcements']))
        if (value(n, 'id').isNotEmpty &&
            seenNotices.add(value(n, 'id')) &&
            // The server (parent_get_dashboard_data, migration 0018) already
            // returns only notices that match this guardian's own children.
            // It does not send student_id, so require at least one linked
            // child with notifications on instead of matching a child id.
            (n['targeted'] != true ||
                children.any((c) => c['receives_notifications'] == true)))
          n,
    ],
    'events': recordsOrEmpty(payload['events']),
  };
}

List<Record> recordsOrEmpty(Object? value) =>
    value is List ? value.whereType<Record>().toList() : <Record>[];

Future<({int status, Record body})> schoolHttp(
  Uri uri, {
  required String method,
  required Map<String, String> headers,
  Record? payload,
}) async {
  final allowed = {Uri.parse(schoolOrigin).host, Uri.parse(_dataOrigin).host};
  if (uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort ||
      !allowed.contains(uri.host)) {
    throw const SchoolFailure(SchoolIssue.unexpected);
  }
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final req = await client
        .openUrl(method, uri)
        .timeout(const Duration(seconds: 12));
    req.followRedirects = false;
    req.headers.set(HttpHeaders.acceptHeader, 'application/json');
    req.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    headers.forEach((key, v) => req.headers.set(key, v));
    if (payload != null) {
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(payload)));
    }
    final res = await req.close().timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      return (status: res.statusCode, body: const <String, dynamic>{});
    }
    final bytes = await res
        .fold<List<int>>(<int>[], (all, next) {
          if (all.length + next.length > 4 * 1024 * 1024) {
            throw const SchoolFailure(SchoolIssue.unexpected);
          }
          return all..addAll(next);
        })
        .timeout(const Duration(seconds: 18));
    if (bytes.isEmpty) {
      return (status: res.statusCode, body: const <String, dynamic>{});
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    return (
      status: res.statusCode,
      body:
          decoded is Record
              ? decoded
              : decoded is List
              ? <String, dynamic>{'_list': decoded}
              : const <String, dynamic>{},
    );
  } on SchoolFailure {
    rethrow;
  } on FormatException {
    throw const SchoolFailure(SchoolIssue.unexpected);
  } on TimeoutException {
    throw const SchoolFailure(SchoolIssue.unavailable);
  } on IOException {
    throw const SchoolFailure(SchoolIssue.unavailable);
  } finally {
    client.close(force: true);
  }
}
