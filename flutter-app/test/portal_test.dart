import 'dart:io';
import 'dart:convert';
import 'dart:ui' show ImageByteFormat;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parent_flutter/data.dart';
import 'package:parent_flutter/main.dart';
import 'package:parent_flutter/device_settings.dart';
import 'package:parent_flutter/private_school.dart';
import 'package:parent_flutter/school_gateway.dart';
import 'package:parent_flutter/local_chat.dart';
import 'package:parent_flutter/preview_photos.dart';

final boundary = GlobalKey();
late Record fixture;
Future<void> setup(
  WidgetTester t, {
  ThemeMode theme = ThemeMode.light,
  Size size = const Size(390, 844),
  double scale = 1,
  bool splash = false,
  SchoolGateway? gateway,
  DateTime Function()? now,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(
    RepaintBoundary(
      key: boundary,
      child: AlumrabiApp(
        gateway: gateway ?? PrivateSchool(seed: fixture),
        initialMode: theme,
        clock: now ?? () => DateTime(2026, 12, 22, 8, 30),
        showSplash: splash,
      ),
    ),
  );
  if (!splash) await t.pumpAndSettle();
}

Future<void> press(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

Future<void> login(
  WidgetTester t, {
  String code = 'FAMILY-410',
  String phrase = 'Visit17Family',
}) async {
  await t.enterText(find.byKey(const Key('account')), code);
  await t.enterText(find.byKey(const Key('password')), phrase);
  await press(t, find.byKey(const Key('login-submit')));
}

Future<void> tab(WidgetTester t, int n) =>
    press(t, find.byKey(ValueKey('tab-$n')));
Future<void> choose(WidgetTester t, int n) async {
  await t.longPress(find.byKey(const ValueKey('tab-0')));
  await t.pumpAndSettle();
  final target = find.byKey(ValueKey('student-option-$n'));
  if (target.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      target,
      85,
      scrollable:
          find
              .descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(Scrollable),
              )
              .first,
    );
  }
  await press(t, target);
}

Future<void> capture(WidgetTester t, String name, {bool settle = true}) async {
  final dir = Platform.environment['ALUMRABI_SCREENSHOTS'];
  if (dir == null) return;
  if (settle) await t.pumpAndSettle();
  await t.runAsync(() async {
    final obj =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final im = await obj.toImage(pixelRatio: 1.125);
    final data = (await im.toByteData(format: ImageByteFormat.png))!;
    await File('$dir/$name.png').writeAsBytes(data.buffer.asUint8List());
    im.dispose();
  });
}

Future<void> chat(WidgetTester t, String text) async {
  await t.enterText(find.byKey(const Key('chat-composer')), text);
  await press(t, find.byKey(const Key('chat-send')));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => mockChannel(portalDeviceChannel, FakeDevice().call));
  setUpAll(() async {
    fixture =
        jsonDecode(File('assets/records.json').readAsStringSync()) as Record;
    final font = FontLoader('PlexArabic');
    for (final face in ['regular', 'medium', 'semibold', 'bold']) {
      font.addFont(rootBundle.load('assets/fonts/plex_arabic_$face.ttf'));
    }
    await font.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final brands = FontLoader(
      'packages/font_awesome_flutter/FontAwesomeBrands',
    );
    brands.addFont(
      rootBundle.load(
        'packages/font_awesome_flutter/lib/fonts/fa-brands-400.ttf',
      ),
    );
    await brands.load();
  });
  testWidgets(
    'flat RTL disc withdraws then the destination lifts in both directions',
    (t) async {
      await setup(t, theme: ThemeMode.dark, size: const Size(390, 792));
      await login(t);
      await choose(t, 2);
      final home = find.byKey(const ValueKey('flat-icon-0'));
      final attendance = find.byKey(const ValueKey('flat-icon-2'));
      final pill = find.byKey(const Key('flat-floating-pill'));
      final expectedRect = t.getRect(pill);
      expect(t.getCenter(home).dx, greaterThan(t.getCenter(attendance).dx));
      final settleDelta = t.getCenter(attendance).dy - t.getCenter(home).dy;
      expect(settleDelta, closeTo(14, .1));
      Future<void> sample(int from, int to, String name) async {
        final a = find.byKey(ValueKey('flat-icon-$from')),
            b = find.byKey(ValueKey('flat-icon-$to'));
        final beforeA = t.getCenter(a), beforeB = t.getCenter(b);
        await t.tap(find.byKey(ValueKey('tab-$to')));
        await t.pump();
        var firstB = -1;
        for (int f = 0; f <= 41; f++) {
          if (f > 0) await t.pump(const Duration(microseconds: 16667));
          expect(t.getRect(pill), expectedRect, reason: 'bar frame $f');
          expect(
            t.getCenter(a).dx,
            closeTo(beforeA.dx, .01),
            reason: 'outgoing slot $f',
          );
          expect(
            t.getCenter(b).dx,
            closeTo(beforeB.dx, .01),
            reason: 'destination slot $f',
          );
          final old = find.byKey(ValueKey('flat-disc-$from')),
              next = find.byKey(ValueKey('flat-disc-$to'));
          if (next.evaluate().isNotEmpty && firstB < 0) firstB = f;
          if (f < 12) expect(next, findsNothing, reason: 'incoming too early');
          if (f >= 16) {
            expect(old, findsNothing, reason: 'outgoing stayed too long');
          }
          if (f >= 28) {
            expect(
              t.getCenter(b).dy,
              lessThan(beforeB.dy - 10),
              reason: 'icon did not lift',
            );
          }
          if ([0, 8, 14, 22, 41].contains(f)) {
            await capture(t, 'motion-$name-$f', settle: false);
          }
        }
        expect(firstB, inInclusiveRange(12, 15));
        expect(t.getCenter(a).dy, closeTo(beforeA.dy + 14, .15));
        expect(t.getCenter(b).dy, closeTo(beforeB.dy - 14, .15));
      }

      await sample(0, 2, 'home-attendance');
      await sample(2, 0, 'attendance-home');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'launch direction 3 moves the original mark into the login and enables the form',
    (t) async {
      await setup(
        t,
        theme: ThemeMode.dark,
        size: const Size(390, 792),
        splash: true,
      );
      final mark = find.byKey(const Key('launch-mark-position'));
      final start = t.getCenter(mark);
      expect(start.dx, closeTo(195, 1));
      expect(start.dy, closeTo(396, 1));
      await capture(t, 'startup-00', settle: false);
      await t.pump();
      await t.pump(const Duration(milliseconds: 875));
      final middle = t.getCenter(mark);
      expect(middle.dx, lessThan(start.dx));
      expect(middle.dy, lessThan(start.dy));
      await capture(t, 'startup-01', settle: false);
      await t.pumpAndSettle();
      expect(t.getCenter(mark).dx, closeTo(65, 1));
      await capture(t, 'startup-02');
      await login(t);
      expect(find.byKey(const Key('hero-pager')), findsOneWidget);
    },
  );

  testWidgets('portrait persists across reconstruction but stays scoped', (
    t,
  ) async {
    final requests = <String>[];
    final saved = <String, Map<String, Uint8List>>{};
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAEElEQVR4nGNYZhEMRAwQCgAitgTFrlRSZwAAAABJRU5ErkJggg==',
    );
    mockChannel(previewPhotoChannel, (call) async {
      final args = call.arguments as Map;
      final scope = args['scope'] as String;
      final photos = saved.putIfAbsent(scope, () => {});
      requests.add('${call.method}:$scope');
      if (call.method == 'read') {
        return {
          for (final id in args['students'] as List)
            if (photos.containsKey(id)) id: photos[id],
        };
      }
      if (call.method == 'choose') {
        return photos[args['student'] as String] = bytes;
      }
      if (call.method == 'remove') {
        photos.remove(args['student']);
        return true;
      }
      throw MissingPluginException();
    });
    await setup(t, theme: ThemeMode.dark);
    await login(t);
    await tab(t, 4);
    await visitFinder(t, find.text('صور الأبناء'));
    await press(t, find.text('فاطمة عبد الرحمن حسن'));
    await tab(t, 0);
    await choose(t, 1);
    final avatar = find.byKey(const ValueKey('card-photo-AUM-002'));
    expect(t.widget<ChildPortrait>(avatar).bytes, bytes);
    final originalScope = saved.keys.single;
    await t.pumpWidget(const SizedBox());
    await setup(t);
    await login(t, code: 'FAMILY-411');
    expect(requests.last, isNot('read:$originalScope'));
    expect(avatar, findsOneWidget);
    expect(t.widget<ChildPortrait>(avatar).bytes, isNull);
    expect(
      t
          .widgetList<ChildPortrait>(find.byType(ChildPortrait))
          .every((x) => x.bytes == null),
      isTrue,
    );
    await t.pumpWidget(const SizedBox());
    await setup(t);
    await login(t);
    expect(requests.last, 'read:$originalScope');
    await choose(t, 1);
    expect(t.widget<ChildPortrait>(avatar).bytes, bytes);
    await tab(t, 4);
    await visitFinder(t, find.text('صور الأبناء'));
    await press(t, find.byTooltip('إزالة الصورة'));
    expect(requests.last, 'remove:$originalScope');
    expect(saved[originalScope], isEmpty);
    await t.pumpWidget(const SizedBox());
    await setup(t);
    await login(t);
    await choose(t, 1);
    expect(t.widget<ChildPortrait>(avatar).bytes, isNull);
  });

  testWidgets('settings theme, unread preference and reads persist', (t) async {
    final local = FakeDevice();
    mockChannel(portalDeviceChannel, local.call);
    await setup(t);
    await login(t);
    await tab(t, 4);
    await capture(t, '18-more-light');
    expect(find.byKey(const Key('more-unread-indicator')), findsOneWidget);
    await openSettings(t);
    expect(find.textContaining('FAMILY-410'), findsOneWidget);
    await capture(t, '19-settings-light');
    await press(t, find.byKey(const Key('settings-theme-dark')));
    expect(local.theme, 'dark');
    expect(
      t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await visitSetting(t, const Key('settings-unread'));
    expect(local.badge.values.single, isFalse);
    await capture(t, '20-settings-dark');
    await press(t, find.byTooltip('رجوع'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('more-unread-indicator')), findsNothing);
    await press(t, find.text('الإعلانات'));
    await press(t, find.byKey(const Key('notice-mark-all')));
    expect(local.reads.values.single, isNotEmpty);
    await t.pumpWidget(const SizedBox());
    await setup(t);
    expect(
      t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await login(t);
    await tab(t, 4);
    await openSettings(t);
    await visitSetting(t, const Key('settings-unread'));
    expect(local.badge.values.single, isTrue);
    await press(t, find.byTooltip('رجوع'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('more-unread-indicator')), findsNothing);
    await press(t, find.text('الإعلانات'));
    expect(find.text('لا توجد رسائل غير مقروءة'), findsOneWidget);
  });

  testWidgets('PIN enrollment, resume gating, cancellation and PIN fallback', (
    t,
  ) async {
    final local = FakeDevice()..biometricAvailable = true;
    mockChannel(portalDeviceChannel, local.call);
    var now = DateTime(2026, 12, 22, 8, 30);
    await setup(t, now: () => now);
    await login(t);
    await tab(t, 4);
    await openSettings(t);
    await visitSetting(t, const Key('settings-pin'));
    await capture(t, '21-pin-setup');
    await t.enterText(find.byKey(const Key('pin-new')), '٤٢٦٩');
    await t.enterText(find.byKey(const Key('pin-confirm')), '4268');
    await press(t, find.byKey(const Key('pin-save')));
    expect(find.text('الرمزان غير متطابقين.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('pin-confirm')), '4269');
    await press(t, find.byKey(const Key('pin-save')));
    expect(local.pins.values.single, '4269');
    await visitSetting(t, const Key('settings-biometric'));
    await t.enterText(find.byKey(const Key('pin-current')), '4269');
    await press(t, find.byKey(const Key('pin-save')));
    expect(local.biometrics.values.single, isTrue);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    now = now.add(const Duration(minutes: 2));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text('التطبيق مقفل'), findsNothing);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    now = now.add(const Duration(minutes: 5));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text('التطبيق مقفل'), findsOneWidget);
    await capture(t, '22-pin-gate');
    await press(t, find.text('الفتح بالبصمة'));
    expect(find.textContaining('يمكنك استخدام الرمز'), findsOneWidget);
    await t.enterText(find.byKey(const Key('unlock-pin')), '0000');
    await press(t, find.byKey(const Key('unlock-submit')));
    expect(find.text('الرمز غير صحيح.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('unlock-pin')), '4269');
    await press(t, find.byKey(const Key('unlock-submit')));
    expect(find.text('التطبيق مقفل'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await setup(t);
    await login(t);
    expect(find.text('التطبيق مقفل'), findsOneWidget);
    await press(t, find.text('تسجيل الخروج'));
    await press(t, find.text('تأكيد تسجيل الخروج'));
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    await login(t, code: 'FAMILY-411');
    expect(find.text('التطبيق مقفل'), findsNothing);
  });

  testWidgets(
    'school help and report draft remain local at narrow large type',
    (t) async {
      mockChannel(portalDeviceChannel, FakeDevice().call);
      await setup(
        t,
        theme: ThemeMode.dark,
        size: const Size(320, 650),
        scale: 1.4,
      );
      await login(t);
      await tab(t, 4);
      await openSettings(t);
      await capture(t, '23-settings-dark-narrow');
      await visitSetting(t, const Key('settings-password-help'));
      expect(
        find.textContaining('يحتاج الاتصال بنظام المدرسة'),
        findsOneWidget,
      );
      await press(t, find.text('إغلاق'));
      await press(t, find.byTooltip('رجوع'));
      await t.pumpAndSettle();
      await visitFinder(t, find.text('تواصل مع المدرسة'));
      await capture(t, '24-contact-dark-narrow');
      await press(t, find.byTooltip('رجوع'));
      await t.pumpAndSettle();
      await visitFinder(t, find.text('الإبلاغ عن مشكلة'));
      await capture(t, '25-report-dark-narrow');
      await press(t, find.text('اقتراح'));
      await t.enterText(
        find.byKey(const Key('report-note')),
        'اقتراح لترتيب الجدول',
      );
      await press(t, find.byKey(const Key('report-preview-action')));
      expect(find.text('لم يُرسل شيء'), findsOneWidget);
      expect(find.text('اقتراح لترتيب الجدول'), findsOneWidget);
      await capture(t, '26-report-preview-dark-narrow');
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'connected report waits for school receipt, refreshes, and restores session',
    (t) async {
      final device = FakeDevice();
      mockChannel(portalDeviceChannel, device.call);
      final data = await PrivateSchool(seed: fixture).source;
      final dashboard = {
        ...data,
        'guardian': {
          ...data['guardian'] as Record,
          'id': 'fixture-family',
          'status': 'active',
        },
      };
      var loaded = 0, sent = 0, signIns = 0, renewals = 0;
      final gateway = ConnectedSchool(
        live: true,
        request: (uri, {required method, required headers, payload}) async {
          if (uri.path.endsWith('school-contact')) {
            return (
              status: 200,
              body: {
                ...data['school'] as Record,
                'whatsapp_number': '15550100000',
                'facebook_url': 'https://www.facebook.com/synthetic-school',
              },
            );
          }
          if (uri.path.endsWith('/token')) {
            if (uri.queryParameters['grant_type'] == 'refresh_token') {
              expect(payload, {'refresh_token': 'fixture-refresh'});
              renewals++;
            } else {
              signIns++;
            }
            return (
              status: 200,
              body: {
                'access_token': 'fixture-access',
                'refresh_token': 'fixture-refresh',
              },
            );
          }
          expect(headers['Authorization'], 'Bearer fixture-access');
          if (uri.path.endsWith('parent_get_dashboard_data')) {
            loaded++;
            return (status: 200, body: dashboard);
          }
          if (uri.path.endsWith('parent_submit_report')) {
            sent++;
            expect(payload, {
              'p_category': 'suggestion',
              'p_body': 'بلاغ تجريبي للتطبيق',
              'p_student_id': null,
              'p_app_version': '1.4.1',
              'p_device': null,
            });
            return sent == 1
                ? (status: 200, body: {'error': 'RATE_LIMITED'})
                : (status: 200, body: {'ok': true, 'id': 'fixture-report'});
          }
          return (status: 204, body: <String, dynamic>{});
        },
      );
      await setup(t, gateway: gateway);
      await login(t, code: '123456');
      expect(signIns, 1);
      expect(device.savedSession?['refresh'], 'fixture-refresh');
      await t.drag(
        find.byKey(const PageStorageKey('warm-home')),
        const Offset(0, 420),
      );
      await t.pumpAndSettle();
      expect(loaded, 2);
      await tab(t, 4);
      await visitFinder(t, find.text('تواصل مع المدرسة'));
      expect(find.byKey(const ValueKey('contact-whatsapp')), findsOneWidget);
      expect(find.byKey(const ValueKey('contact-facebook')), findsOneWidget);
      await capture(t, 'contact-brand-icons');
      await press(t, find.byTooltip('رجوع'));
      await visitFinder(t, find.text('الإبلاغ عن مشكلة'));
      await capture(t, 'report-connected');
      await press(t, find.text('اقتراح'));
      await t.enterText(
        find.byKey(const Key('report-note')),
        'بلاغ تجريبي للتطبيق',
      );
      await press(t, find.byKey(const Key('report-send')));
      expect(find.text(SchoolIssue.reportLimited.message), findsOneWidget);
      expect(find.text('استلمت المدرسة البلاغ'), findsNothing);
      expect(find.text('بلاغ تجريبي للتطبيق'), findsOneWidget);
      await press(t, find.byKey(const Key('report-send')));
      expect(find.text('استلمت المدرسة البلاغ'), findsOneWidget);
      expect(sent, 2);
      await capture(t, 'report-receipt-fixture');
      await t.pumpWidget(const SizedBox());
      await setup(t, gateway: gateway);
      expect(signIns, 1);
      expect(renewals, 1);
      expect(find.byKey(const Key('login-submit')), findsNothing);
      await tab(t, 4);
      await openSettings(t);
      await visitFinder(t, find.text('تسجيل الخروج'));
      await press(t, find.widgetWithText(FilledButton, 'تسجيل الخروج'));
      expect(device.savedSession, isNull);
      expect(find.byKey(const Key('login-submit')), findsOneWidget);
    },
  );

  testWidgets('no-child account can open settings', (t) async {
    mockChannel(portalDeviceChannel, FakeDevice().call);
    await setup(t);
    await login(t, code: 'FAMILY-412');
    await press(t, find.text('الإعدادات وحسابي'));
    expect(find.textContaining('FAMILY-412'), findsOneWidget);
  });

  testWidgets('unavailable native lock state keeps guardian data closed', (
    t,
  ) async {
    mockChannel(portalDeviceChannel, (call) async {
      if (call.method == 'profile') {
        throw PlatformException(code: 'local_settings');
      }
      return null;
    });
    await setup(t);
    await login(t);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(find.byKey(const Key('hero-pager')), findsNothing);
    expect(find.byKey(const Key('tab-0')), findsNothing);
  });

  test('four fictional fixture profiles, lock and schedule', () {
    final s = rows(fixture['children']);
    expect(s.map((x) => x['student_number']), [
      'AUM-001',
      'AUM-002',
      'AUM-003',
      'AUM-004',
    ]);
    expect(s.map((x) => rows(x['grades']).length), [0, 4, 3, 7]);
    expect(s.every((x) => rows(x['schedule']).length == 35), isTrue);
    expect(canSeeFees(s[2]), isFalse);
    expect((fixture['school'] as Record)['whatsapp_number'], isNull);
  });
  test(
    'assistant answers from the fixture without flipping domains on follow-up',
    () {
      final kids = rows(fixture['children']);
      final a = LocalAssistant(kids[1], DateTime(2026, 12, 22, 8));
      expect(a.reply('السلام عليكم'), startsWith('وعليكم السلام'));
      expect(a.reply('شنو أول حصة اليوم؟'), contains('العلوم'));
      expect(a.reply('طيب بكرة؟'), contains('الأربعاء'));
      expect(a.reply('وآخر حصة؟'), contains('الأربعاء'));
      expect(a.reply('حضور اليوم'), contains('ما في تسجيل حضور'));
      expect(a.reply('طيب امبارح؟'), contains('حضور.'));
      expect(a.reply('كيف النتائج'), contains('٨٠٪'));
      expect(a.reply('طيب العلوم؟'), contains('العلوم'));
      expect(a.reply('كم باقي من الرسوم؟'), contains('مسدّدة بالكامل'));
      expect(a.reply('من رئيس البلد؟'), startsWith('ما فهمت'));
      expect(
        LocalAssistant(kids[2], DateTime(2026, 12, 22)).reply('كم دفع؟'),
        contains('غير متاح'),
      );
    },
  );

  final hero = find.byKey(const Key('home-burgundy-student-surface'));
  Future<void> choosePicker(WidgetTester t, int index) async {
    await press(t, find.byKey(const Key('route-student-picker')));
    await press(t, find.byKey(ValueKey('student-option-$index')));
  }

  testWidgets('edge-to-edge auth, local activation blocked, offline sign-in', (
    t,
  ) async {
    await setup(t);
    expect(
      Directionality.of(t.element(find.byKey(const Key('account')))),
      TextDirection.rtl,
    );
    await capture(t, '01-login');
    expect(find.byKey(const Key('activation-toggle')), findsNothing);
    expect(find.byKey(const ValueKey('contact-whatsapp')), findsOneWidget);
    expect(find.byKey(const ValueKey('contact-facebook')), findsOneWidget);
    await press(t, find.byKey(const Key('login-submit')));
    expect(find.text('أدخل معرّف الحساب وكلمة المرور.'), findsOneWidget);
    await login(t, phrase: 'not valid');
    expect(find.text(SchoolIssue.invalid.message), findsOneWidget);
    await login(t);
    expect(hero, findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('swipe changes the fixture child and picker has all four', (
    t,
  ) async {
    await setup(t);
    await login(t);
    await choosePicker(t, 1);
    expect(find.text('فاطمة عبد الرحمن حسن'), findsOneWidget);
    await capture(t, '03-home');
    final gesture = await t.startGesture(
      t.getCenter(hero) + const Offset(-60, 0),
    );
    await gesture.moveBy(const Offset(150, 0));
    await t.pump(const Duration(milliseconds: 50));
    await capture(t, '04-home-swipe', settle: false);
    await gesture.moveBy(const Offset(150, 0));
    await gesture.up();
    await t.pumpAndSettle();
    expect(find.text('ملخص محمد'), findsOneWidget);
    await press(t, find.byKey(const Key('route-student-picker')));
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(ValueKey('student-option-$i')), findsOneWidget);
    }
    await capture(t, '05-picker');
    await press(t, find.byKey(const Key('student-option-1')));
    expect(find.text('ملخص فاطمة'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('schedule reveal, fixtures, calendar marks and receipt', (
    t,
  ) async {
    await setup(t);
    await login(t);
    await choosePicker(t, 1);
    final row = find.byKey(const Key('open-warm-schedule'));
    await t.ensureVisible(row);
    await t.tap(row);
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    expect(find.byKey(const Key('warm-schedule-route')), findsOneWidget);
    await capture(t, '06-schedule-motion', settle: false);
    await t.pumpAndSettle();
    expect(find.text('جدول الحصص'), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-period-0')), findsOneWidget);
    await press(t, find.byKey(const Key('schedule-week-view')));
    expect(find.text('الأسبوع الدراسي'), findsOneWidget);
    await press(t, find.byKey(const ValueKey('week-day-2')));
    await capture(t, '07-schedule');
    await tab(t, 1);
    expect(find.textContaining('العلوم'), findsOneWidget);
    await press(t, find.text('العلوم'));
    await capture(t, '08a-result-detail');
    await press(t, find.byTooltip('رجوع'));
    await t.pumpAndSettle();
    await capture(t, '08-results');
    await tab(t, 2);
    expect(find.text('لا يوجد سجل بعد'), findsOneWidget);
    await capture(t, '09-attendance');
    await press(t, find.byKey(const ValueKey('attendance-day-2026-12-21')));
    expect(find.text('لا يوجد سجل بعد'), findsNothing);
    await tab(t, 3);
    expect(find.text('الرسوم مسدّدة بالكامل'), findsOneWidget);
    await capture(t, '10-fees');
    final receipt = find.textContaining('REF-R-002');
    expect(receipt, findsOneWidget);
    await press(t, receipt);
    expect(find.textContaining('REF-R-002'), findsWidgets);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'chat stays local and separates the children and their fee permissions',
    (t) async {
      await setup(t);
      await login(t);
      await choosePicker(t, 1);
      await tab(t, 4);
      await capture(t, '11-more');
      await press(t, find.text('المساعد').last);
      await chat(t, 'شنو الحصة الجاية لفاطمة؟');
      expect(find.textContaining('الإنجليزية'), findsOneWidget);
      await capture(t, '12-assistant');
      await choosePicker(t, 2);
      expect(find.textContaining('الإنجليزية'), findsNothing);
      await chat(t, 'كم باقي من الرسوم؟');
      expect(find.textContaining('غير متاح لهذا الحساب'), findsOneWidget);
      await choosePicker(t, 1);
      expect(find.textContaining('الإنجليزية'), findsOneWidget);
      await tab(t, 3);
      await choosePicker(t, 2);
      expect(find.text('عرض الرسوم غير متاح لهذا الحساب'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'narrow large-text routes scroll without overflow and support dark mode',
    (t) async {
      await setup(
        t,
        theme: ThemeMode.dark,
        size: const Size(320, 650),
        scale: 1.25,
      );
      await login(t);
      await choosePicker(t, 1);
      await capture(t, '13-home-dark-narrow');
      await press(t, find.byKey(const Key('open-warm-schedule')));
      await press(t, find.byKey(const Key('schedule-week-view')));
      expect(find.text('الأسبوع الدراسي'), findsOneWidget);
      await press(t, find.byKey(const ValueKey('week-day-2')));
      await capture(t, '14-grid-dark-narrow');
      await tab(t, 2);
      await t.drag(
        find.byKey(const PageStorageKey('warm-attendance')),
        const Offset(0, -260),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  for (final (code, scenario) in [
    ('FAMILY-411', 'single'),
    ('FAMILY-412', 'unlinked'),
    ('FAMILY-413', 'suspended'),
    ('FAMILY-414', 'graduate'),
    ('FAMILY-415', 'transferred'),
    ('FAMILY-416', 'unposted'),
    ('FAMILY-417', 'limited'),
    ('FAMILY-418', 'offline'),
    ('FAMILY-419', 'disabled'),
  ]) {
    testWidgets('private account state: $scenario', (t) async {
      await setup(t);
      await login(t, code: code);
      if (scenario == 'suspended') {
        expect(find.text(SchoolIssue.blocked.message), findsOneWidget);
        expect(hero, findsNothing);
      } else if (scenario == 'unlinked') {
        expect(find.text('لا يوجد طالب مرتبط'), findsOneWidget);
        await capture(t, '15-unlinked');
      } else if (scenario == 'offline' || scenario == 'disabled') {
        await tab(t, 4);
        await press(t, find.text('الإعلانات'));
        expect(
          find.text(
            scenario == 'offline'
                ? 'الاتصال غير متاح'
                : 'إشعارات الجهاز متوقفة',
          ),
          findsOneWidget,
        );
        await capture(t, '16-notices-$scenario');
      } else {
        expect(find.byKey(const Key('route-student-picker')), findsNothing);
        if (scenario == 'limited') {
          await tab(t, 3);
          expect(find.text('عرض الرسوم غير متاح لهذا الحساب'), findsOneWidget);
        }
        if (scenario == 'unposted') {
          await tab(t, 1);
          expect(find.text('لا نتائج منشورة'), findsOneWidget);
        }
        if (scenario == 'graduate' || scenario == 'transferred') {
          await press(t, find.byKey(const Key('open-warm-schedule')));
          expect(find.textContaining('جدول'), findsWidgets);
          expect(find.byKey(const ValueKey('schedule-period-0')), findsNothing);
        }
      }
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'notice read and calendar remain available independently of push',
    (t) async {
      await setup(t);
      await login(t);
      await tab(t, 4);
      await press(t, find.text('الإعلانات'));
      await capture(t, '17-notices');
      expect(find.byKey(const Key('notice-mark-all')), findsOneWidget);
      await press(t, find.byKey(const Key('notice-mark-all')));
      expect(find.text('لا توجد رسائل غير مقروءة'), findsOneWidget);
      await press(t, find.text('التقويم'));
      await capture(t, '18-calendar');
      expect(find.text('مواعيد المدرسة'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  test(
    'connected contract does not send an auth request when disabled',
    () async {
      var hits = 0;
      final live = ConnectedSchool(
        live: false,
        request: (uri, {required method, required headers, payload}) async {
          hits++;
          return (status: 200, body: <String, dynamic>{});
        },
      );
      await expectLater(
        live.signIn('x', 'y'),
        throwsA(
          isA<SchoolFailure>().having(
            (e) => e.issue,
            'issue',
            SchoolIssue.notReady,
          ),
        ),
      );
      expect(hits, 0);
    },
  );
  testWidgets('logout clears scope before another household signs in', (
    t,
  ) async {
    await setup(t);
    await login(t, code: 'FAMILY-411');
    expect(find.text('فاطمة عبد الرحمن حسن'), findsOneWidget);
    await tab(t, 4);
    expect(find.text('تسجيل الخروج'), findsNothing);
    await openSettings(t);
    await visitFinder(t, find.text('تسجيل الخروج'));
    await press(t, find.widgetWithText(FilledButton, 'تسجيل الخروج'));
    expect(find.text('فاطمة عبد الرحمن حسن'), findsNothing);
    await login(t, code: 'FAMILY-412');
    expect(find.text('لا يوجد طالب مرتبط'), findsOneWidget);
    expect(find.text('فاطمة عبد الرحمن حسن'), findsNothing);
  });

  testWidgets(
    'auth handoff carries the actual logo upward before home settles',
    (t) async {
      await setup(t, theme: ThemeMode.dark);
      final markCenter = t.getCenter(
        find.byKey(const Key('launch-mark-position')),
      );
      await capture(t, '19-auth-before');
      await t.enterText(find.byKey(const Key('account')), 'FAMILY-410');
      await t.enterText(find.byKey(const Key('password')), 'Visit17Family');
      await t.tap(find.byKey(const Key('login-submit')));
      await t.pump();
      await t.pump();
      final moving = find.byKey(const Key('auth-handoff-mark'));
      expect(moving, findsOneWidget);
      final first = t.getRect(moving);
      expect(first.center.dy, closeTo(markCenter.dy, 2));
      await t.pump(const Duration(milliseconds: 390));
      final middle = t.getRect(moving);
      expect(middle.height, lessThan(first.height));
      expect(middle.center.dy, lessThan(first.center.dy));
      await capture(t, '20-auth-handoff', settle: false);
      await t.pumpAndSettle();
      expect(moving, findsNothing);
      expect(hero, findsOneWidget);
      await capture(t, '21-auth-after');
    },
  );
  testWidgets('reduced motion skips launch and auth movement', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await setup(t, splash: true);
    expect(
      t.getCenter(find.byKey(const Key('launch-mark-position'))).dx,
      closeTo(65, 1),
    );
    await login(t);
    expect(find.byKey(const Key('auth-handoff-mark')), findsNothing);
    expect(hero, findsOneWidget);
  });
  testWidgets(
    'selector is one line at default, two useful rows at large print, and scrollbar clears dock',
    (t) async {
      await setup(t);
      await login(t);
      await choosePicker(t, 1);
      await press(t, find.byKey(const Key('open-warm-schedule')));
      final sunday = find.byKey(const ValueKey('schedule-day-0'));
      final thursday = find.byKey(const ValueKey('schedule-day-4'));
      expect(t.getTopLeft(sunday).dy, closeTo(t.getTopLeft(thursday).dy, .5));
      t.view.physicalSize = const Size(320, 650);
      t.platformDispatcher.textScaleFactorTestValue = 1.4;
      await t.pumpAndSettle();
      expect(t.getTopLeft(sunday).dy, lessThan(t.getTopLeft(thursday).dy));
      await capture(t, '22-schedule-large-selector');
      final list = find.byKey(const PageStorageKey('warm-schedule'));
      final scroll = find.descendant(
        of: list,
        matching: find.byType(Scrollable),
      );
      final last = find.byKey(const ValueKey('schedule-period-6'));
      await t.scrollUntilVisible(last, 145, scrollable: scroll);
      await t.drag(list, const Offset(0, -205));
      await t.pumpAndSettle();
      expect(
        t.getBottomLeft(last).dy,
        lessThan(
          t.getTopLeft(find.byKey(const Key('flat-floating-pill'))).dy - 8,
        ),
      );
      await capture(t, '23-schedule-last-row-large');
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'configured status is accessible and missing contacts do not open anything',
    (t) async {
      await setup(t, size: const Size(320, 650), scale: 1.4);
      expect(find.byTooltip('قناة واتساب غير متاحة حاليًا'), findsOneWidget);
      expect(find.byTooltip('قناة فيسبوك غير متاحة حاليًا'), findsOneWidget);
      await press(t, find.byKey(const ValueKey('contact-whatsapp')));
      expect(find.text('لم يصل رابط رسمي لهذه القناة.'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('raw bundled fixture opens with exact offline inputs', (t) async {
    final school = PrivateSchool();
    final outcome = await t.runAsync(() async {
      final s = await school.signIn('FAMILY-410', 'Visit17Family');
      final data = await school.dashboard(s);
      final contact = await school.contacts();
      await school.signOut(s);
      return (rows(data['children']).length, contact['whatsapp_number']);
    });
    expect(outcome, (4, null));
  });
  testWidgets('results distinguish absent, missing score and withheld grades', (
    t,
  ) async {
    await setup(t);
    await login(t);
    await choosePicker(t, 3);
    await tab(t, 1);
    expect(find.text('مادة غير معتمدة'), findsNothing);
    await press(t, find.text('الجغرافيا'));
    expect(find.text('لا توجد درجة مسجّلة'), findsOneWidget);
    await press(t, find.byTooltip('رجوع'));
    await press(t, find.text('الرياضيات'));
    expect(find.text('غائب عن التقييم'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('attendance and fees light report text meets contrast target', (
    t,
  ) async {
    await setup(t);
    await login(t);
    await choosePicker(t, 1);
    for (final (tabNo, label) in [
      (2, 'نسبة الحضور المسجّل'),
      (3, 'المتبقي للسداد'),
    ]) {
      await tab(t, tabNo);
      final style = t.widget<Text>(find.text(label)).style!;
      final l = style.color!.computeLuminance(),
          background = const Color(0xfff4e5d9).computeLuminance();
      expect((background + .05) / (l + .05), greaterThan(4.5));
    }
  });
}

void mockChannel(
  MethodChannel channel,
  Future<Object?> Function(MethodCall) invoke,
) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, invoke);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

class FakeDevice {
  String? theme;
  Map<String, String>? savedSession;
  bool biometricAvailable = false;
  final pins = <String, String>{};
  final biometrics = <String, bool>{};
  final badge = <String, bool>{};
  final reads = <String, Set<String>>{};
  Future<Object?> call(MethodCall c) async {
    final args = c.arguments as Map? ?? {};
    final scope = args['scope'] as String? ?? '';
    switch (c.method) {
      case 'loadSession':
        return savedSession;
      case 'saveSession':
        savedSession = {'scope': scope, 'refresh': args['refresh'] as String};
        return true;
      case 'clearSession':
        savedSession = null;
        return true;
      case 'getTheme':
        return theme;
      case 'setTheme':
        theme = args['mode'] as String;
        return true;
      case 'profile':
        return {
          'ready': true,
          'pin': pins.containsKey(scope),
          'biometric': biometrics[scope] == true,
          'biometricAvailable': biometricAvailable,
          'badge': badge[scope] ?? true,
          'read': reads[scope]?.toList() ?? <String>[],
        };
      case 'setBadge':
        badge[scope] = args['enabled'] as bool;
        return true;
      case 'addReads':
        reads
            .putIfAbsent(scope, () => {})
            .addAll((args['ids'] as List).cast<String>());
        return true;
      case 'setPin':
        pins[scope] = args['pin'] as String;
        return 'ok';
      case 'setBiometric':
        if (args['pin'] != pins[scope]) return 'wrong';
        biometrics[scope] = args['enabled'] as bool;
        return 'ok';
      case 'verifyPin':
        return args['pin'] == pins[scope] ? 'ok' : 'wrong';
      case 'verifyBiometric':
        return 'cancelled';
      default:
        throw MissingPluginException();
    }
  }
}

Future<void> openSettings(WidgetTester t) =>
    visitSetting(t, const Key('open-account-settings'));
Future<void> visitSetting(WidgetTester t, Key key) async {
  return visitFinder(t, find.byKey(key));
}

Future<void> visitFinder(WidgetTester t, Finder target) async {
  if (target.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      target,
      145,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await press(t, target);
}
