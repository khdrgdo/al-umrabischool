import 'dart:math' as math;
import 'dart:async';
import 'package:collection/collection.dart';
import 'school_gateway.dart';
import 'private_school.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'data.dart';
import 'device_settings.dart';
import 'style.dart';
import 'legacy.dart';
import 'local_chat.dart';
import 'portal_motion.dart';
import 'flat_nav.dart';
import 'preview_photos.dart';
part 'warm15.dart';
part 'school_views.dart';
part 'account18.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  const live = bool.fromEnvironment('ALUMRABI_LIVE_GUARDIAN_APPROVED');
  runApp(
    AlumrabiApp(gateway: live ? const ConnectedSchool() : PrivateSchool()),
  );
}

SystemUiOverlayStyle bars(BuildContext c, {bool brand = false}) {
  final dark = Theme.of(c).brightness == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: brand || dark ? Brightness.light : Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
    systemNavigationBarIconBrightness:
        dark ? Brightness.light : Brightness.dark,
  );
}

class AlumrabiApp extends StatefulWidget {
  const AlumrabiApp({
    super.key,
    required this.gateway,
    this.initialMode = ThemeMode.dark,
    this.clock,
    this.showSplash = true,
    this.device = const PortalDevice(),
  });
  final SchoolGateway gateway;
  final ThemeMode initialMode;
  final DateTime Function()? clock;
  final bool showSplash;
  final PortalDevice device;
  @override
  State<AlumrabiApp> createState() => _AlumrabiAppState();
}

class _AlumrabiAppState extends State<AlumrabiApp>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late bool animateLaunch = widget.showSplash;
  late ThemeMode mode = widget.initialMode;
  SchoolSession? session;
  Record? data;
  Record publicContacts = const {};
  SchoolIssue? loginIssue;
  bool refreshing = false, covered = false, locked = false, background = false;
  bool unlockBusy = false;
  static const _lockGrace = Duration(minutes: 5);
  final _uptime = Stopwatch()..start();
  Duration? _backgroundAt;
  Duration get _elapsed =>
      widget.clock == null
          ? _uptime.elapsed
          : widget.clock!().difference(DateTime.utc(2026));
  bool get persistSession =>
      widget.gateway is ConnectedSchool &&
      (widget.gateway as ConnectedSchool).live;
  late bool restoring = persistSession;
  bool restoreFailed = false;
  bool signingOut = false;
  final profile = ValueNotifier<DeviceProfile>(unavailableDevice);
  DateTime? lastLoaded;
  String? get scope =>
      data == null ? null : value(data!['guardian'] as Record, 'id');
  Future<void> loadTheme() async {
    final saved = await widget.device.theme();
    if (mounted && saved != null) setState(() => mode = saved);
  }

  Future<void> changeMode(ThemeMode selected) async {
    setState(() => mode = selected);
    final ok = await widget.device.themeSet(selected);
    if (mounted && !ok) {
      messages.currentState?.showSnackBar(
        const SnackBar(
          content: Text(
            'تم تغيير المظهر لهذه الجلسة. لم تُحفظ الإعدادات على الجهاز.',
          ),
        ),
      );
    }
  }

  DateTime stamp() =>
      widget.clock?.call() ??
      DateTime.now().toUtc().add(const Duration(hours: 2));
  Future<String> adjustLock(
    String operation, {
    String? pin,
    String? current,
    bool? enabled,
  }) async {
    final g = scope;
    if (g == null || locked || covered) return 'error';
    final turn = epoch;
    final status = await widget.device.lockAction(
      operation,
      g,
      pin: pin,
      current: current,
      enabled: enabled,
    );
    if (status == 'ok' && mounted && epoch == turn) {
      try {
        final result = await widget.device.profile(g);
        if (mounted && epoch == turn) {
          profile.value = result;
          if (background && result.pin && covered) {
            setState(() => locked = true);
          }
        }
      } on DeviceSettingIssue {
        if (mounted && epoch == turn) {
          forget(revoke: true, issue: SchoolIssue.unexpected);
        }
        return 'error';
      }
    }
    return status;
  }

  Future<void> changeBadge(bool enabled) async {
    final g = scope;
    if (g == null || locked || covered) return;
    final turn = epoch;
    try {
      if (!await widget.device.badgeSet(g, enabled)) {
        throw const DeviceSettingIssue();
      }
      final next = await widget.device.profile(g);
      if (mounted && epoch == turn) profile.value = next;
    } on DeviceSettingIssue {
      if (mounted && epoch == turn) {
        messages.currentState?.showSnackBar(
          const SnackBar(content: Text('تعذّر حفظ تفضيل الإعلانات.')),
        );
      }
    }
  }

  Future<String> unlock({String? pin, bool biometric = false}) async {
    final g = scope;
    if (g == null || !locked || background || unlockBusy) return 'error';
    final turn = epoch;
    unlockBusy = true;
    try {
      final answer = await widget.device.lockAction(
        biometric ? 'verifyBiometric' : 'verifyPin',
        g,
        pin: pin,
      );
      if (!mounted || epoch != turn || background) return 'cancelled';
      if (answer == 'ok') {
        setState(() => locked = false);
        await refresh();
      }
      return answer;
    } finally {
      unlockBusy = false;
    }
  }

  static Record protectionFields(Record source) => {
    ...source,
    'announcements': [
      for (final n in rows(source['announcements'])) {...n}..remove('read_at'),
    ],
  };
  int epoch = 0;
  final GlobalKey authScene = GlobalKey(), authMark = GlobalKey();
  final nav = GlobalKey<NavigatorState>();
  final messages = GlobalKey<ScaffoldMessengerState>();
  Rect? markStart;
  late final AnimationController entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1190),
  );
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(loadContacts());
    unawaited(loadTheme());
    if (persistSession) unawaited(restore());
  }

  Future<void> restore() async {
    if (!mounted) return;
    setState(() {
      restoring = true;
      restoreFailed = false;
    });
    final turn = ++epoch;
    try {
      final saved = await widget.device.savedSession();
      if (saved == null || !mounted || turn != epoch) return;
      final local = await widget.device.profile(saved.scope);
      final token = await widget.gateway.renew(
        SchoolSession('', saved.refresh),
      );
      if (!mounted || turn != epoch) return;
      // The refresh token may rotate even if the dashboard then fails offline.
      await widget.device.saveSession(saved.scope, token.refreshToken);
      final d = await widget.gateway.dashboard(token);
      if (!mounted || turn != epoch) return;
      if (value(d['guardian'] as Record, 'id') != saved.scope) {
        forget(revoke: false, issue: SchoolIssue.expired);
        return;
      }
      profile.value = local;
      setState(() {
        session = token;
        data = d;
        lastLoaded = stamp();
        locked = local.pin; // A new process has no trusted elapsed time.
        covered = locked || background;
        animateLaunch = false;
      });
      entry.value = 1;
    } on SchoolFailure catch (e) {
      if (!mounted || turn != epoch) return;
      if (e.issue == SchoolIssue.expired || e.issue == SchoolIssue.blocked) {
        forget(issue: e.issue);
      } else {
        setState(() => restoreFailed = true);
      }
    } catch (_) {
      if (mounted && turn == epoch) setState(() => restoreFailed = true);
    } finally {
      if (mounted && turn == epoch) setState(() => restoring = false);
    }
  }

  Future<void> confirmHiddenLogout() async {
    if (signingOut) return;
    final context = nav.currentContext;
    if (context == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (c) => AlertDialog(
            title: const Text('تسجيل الخروج؟'),
            content: const Text(
              'ستحتاج إلى رقم الحساب وكلمة المرور للدخول مرة أخرى.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('تسجيل الخروج'),
              ),
            ],
          ),
    );
    if (confirmed == true && mounted) await finishLogout();
  }

  Future<void> finishLogout() async {
    if (signingOut) return;
    signingOut = true;
    try {
      if (persistSession) await widget.device.clearSession();
      if (mounted) forget(revoke: true, clearSaved: false);
    } catch (_) {
      if (mounted) {
        messages.currentState?.showSnackBar(
          const SnackBar(
            content: Text('تعذّر حذف الجلسة من هذا الجهاز. حاول مرة أخرى.'),
          ),
        );
      }
    } finally {
      signingOut = false;
    }
  }

  Future<void> loadContacts() async {
    try {
      final d = await widget.gateway.contacts();
      if (mounted) setState(() => publicContacts = d);
    } on SchoolFailure {
      /* No unverified contact destination. */
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    entry.dispose();
    profile.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (!background) _backgroundAt = _elapsed;
      background = true;
      if (data != null) {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {
          covered = true;
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      final left = _backgroundAt;
      _backgroundAt = null;
      background = false;
      if (data != null && covered) {
        final away = left == null ? _lockGrace : _elapsed - left;
        if (profile.value.pin && (away >= _lockGrace || away.isNegative)) {
          setState(() => locked = true);
        }
        if (!locked) unawaited(refresh());
      }
    }
  }

  void forget({
    SchoolIssue? issue,
    bool revoke = false,
    bool clearSaved = true,
  }) {
    final previous = session;
    final priorScope = scope;
    epoch++;
    if (persistSession && clearSaved) {
      unawaited(widget.device.clearSession().catchError((Object _) {}));
    }
    if (priorScope != null && unlockBusy) {
      unawaited(widget.device.lockAction('cancelBiometric', priorScope));
    }
    profile.value = unavailableDevice;
    nav.currentState?.popUntil((r) => r.isFirst);
    entry.value = 0;
    if (mounted) {
      setState(() {
        session = null;
        restoring = false;
        restoreFailed = false;
        data = null;
        markStart = null;
        refreshing = false;
        covered = false;
        locked = false;
        lastLoaded = null;
        loginIssue = issue;
      });
    }
    if (revoke && previous != null) {
      unawaited(widget.gateway.signOut(previous).catchError((Object _) {}));
    }
  }

  Future<void> refresh() async {
    if (session == null || refreshing || locked || background) return;
    final turn = epoch;
    setState(() => refreshing = true);
    try {
      Record updated;
      try {
        updated = await widget.gateway.dashboard(session!);
      } on SchoolFailure catch (e) {
        if (e.issue != SchoolIssue.expired) rethrow;
        final next = await widget.gateway.renew(session!);
        if (!mounted || turn != epoch) return;
        final currentScope = scope;
        if (persistSession && currentScope != null && !signingOut) {
          await widget.device.saveSession(currentScope, next.refreshToken);
        }
        if (!mounted || turn != epoch || signingOut) return;
        session = next;
        updated = await widget.gateway.dashboard(next);
      }
      if (mounted && turn == epoch) {
        final prior = data;
        if (prior != null &&
            value(prior['guardian'] as Record, 'id') !=
                value(updated['guardian'] as Record, 'id')) {
          forget(issue: SchoolIssue.expired, revoke: true);
          return;
        }
        if (prior != null &&
            !const DeepCollectionEquality().equals(
              protectionFields(prior),
              protectionFields(updated),
            )) {
          nav.currentState?.popUntil((r) => r.isFirst);
        }
        setState(() {
          data = updated;
          refreshing = false;
          lastLoaded = stamp();
          covered = locked || background;
        });
      }
    } on SchoolFailure catch (e) {
      if (!mounted || turn != epoch) return;
      if (e.issue == SchoolIssue.blocked || e.issue == SchoolIssue.expired) {
        forget(issue: e.issue);
      } else {
        setState(() => refreshing = false);
      }
      if (!covered &&
          (e.issue == SchoolIssue.unavailable ||
              e.issue == SchoolIssue.unexpected)) {
        messages.currentState?.showSnackBar(
          SnackBar(content: Text(e.issue.message)),
        );
      }
    } catch (_) {
      if (mounted && turn == epoch) setState(() => refreshing = false);
    }
  }

  Future<void> submitReport(String category, String body) async {
    final previous = session;
    final turn = epoch;
    if (previous == null || locked || covered) {
      throw const SchoolFailure(SchoolIssue.expired);
    }
    try {
      await widget.gateway.submitReport(previous, category, body);
    } on SchoolFailure catch (e) {
      if (e.issue != SchoolIssue.expired) rethrow;
      // Retry only after an explicit HTTP 401, never on an ambiguous timeout.
      await refresh();
      final next = session;
      if (next == null ||
          identical(previous, next) ||
          epoch != turn ||
          locked ||
          covered) {
        rethrow;
      }
      await widget.gateway.submitReport(next, category, body);
    }
  }

  Future<void> readNotices(List<String> ids) async {
    final s = session;
    if (s == null) throw const SchoolFailure(SchoolIssue.expired);
    try {
      await widget.gateway.markRead(s, ids);
    } on SchoolFailure catch (e) {
      if (e.issue == SchoolIssue.blocked) forget(issue: e.issue);
      rethrow;
    }
  }

  Future<void> signIn(BuildContext c, String account, String password) async {
    final turn = ++epoch;
    SchoolSession? token;
    Record d;
    DeviceProfile local;
    try {
      token = await widget.gateway.signIn(account, password);
      d = await widget.gateway.dashboard(token);
      final guardianScope = value(d['guardian'] as Record, 'id');
      local = await widget.device.profile(guardianScope);
      if (persistSession && mounted && turn == epoch) {
        try {
          await widget.device.saveSession(guardianScope, token.refreshToken);
        } catch (_) {
          throw const DeviceSettingIssue();
        }
      }
    } on DeviceSettingIssue {
      if (token != null) {
        unawaited(widget.gateway.signOut(token).catchError((Object _) {}));
      }
      throw const SchoolFailure(SchoolIssue.unexpected);
    } on SchoolFailure {
      if (token != null) {
        unawaited(widget.gateway.signOut(token).catchError((Object _) {}));
      }
      rethrow;
    }
    // Fail closed if native settings cannot establish whether this account has a local lock.
    if (!mounted || !c.mounted || turn != epoch) {
      unawaited(widget.gateway.signOut(token).catchError((Object _) {}));
      return;
    }
    final root = authScene.currentContext?.findRenderObject(),
        mark = authMark.currentContext?.findRenderObject();
    if (root is RenderBox && mark is RenderBox && mark.hasSize) {
      markStart =
          root.globalToLocal(mark.localToGlobal(Offset.zero)) & mark.size;
    }
    profile.value = local;
    setState(() {
      data = d;
      lastLoaded = stamp();
      locked = local.pin;
      covered = locked || background;
      session = token;
      animateLaunch = false;
      loginIssue = null;
    });
    if (locked || MediaQuery.disableAnimationsOf(c)) {
      entry.value = 1;
    } else {
      entry.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'تطبيق العمرابي',
    navigatorKey: nav,
    scaffoldMessengerKey: messages,
    debugShowCheckedModeBanner: false,
    locale: const Locale('ar', 'SD'),
    supportedLocales: const [Locale('ar', 'SD'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: schoolTheme(Brightness.light),
    darkTheme: schoolTheme(Brightness.dark),
    themeMode: mode,
    builder:
        (c, child) => Stack(
          fit: StackFit.expand,
          children: [
            if (child != null)
              ExcludeSemantics(
                excluding: covered,
                child: ExcludeFocus(
                  excluding: covered,
                  child: IgnorePointer(ignoring: covered, child: child),
                ),
              ),
            if (covered && locked)
              _GateOverlay(
                child: _DeviceGate(
                  hasBiometric:
                      profile.value.biometric &&
                      profile.value.biometricAvailable,
                  unlock: unlock,
                  signOut: finishLogout,
                ),
              )
            else if (covered)
              Material(
                color: _WarmTone(c).ground,
                child: SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(23),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (refreshing) const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(
                            refreshing
                                ? 'جارٍ التحقق من الحساب'
                                : 'تعذّر تحديث الحساب. أعد المحاولة للمتابعة.',
                            textAlign: TextAlign.center,
                          ),
                          if (!refreshing)
                            FilledButton(
                              onPressed: refresh,
                              child: const Text('إعادة المحاولة'),
                            ),
                          _ProtectedLogout(signOut: finishLogout),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
    home: Builder(
      builder: (c) {
        if (restoring || restoreFailed) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (restoring) const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      restoring
                          ? 'جارٍ استعادة حسابك'
                          : 'تعذّر استعادة الحساب الآن. تحقّق من الاتصال.',
                    ),
                    if (restoreFailed) ...[
                      FilledButton(
                        onPressed: restore,
                        child: const Text('إعادة المحاولة'),
                      ),
                      TextButton(
                        onPressed: confirmHiddenLogout,
                        child: const Text('تسجيل الخروج'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }
        final dashboard = data;
        final loggedIn = dashboard != null;
        final reduced = MediaQuery.disableAnimationsOf(c);
        return AnimatedBuilder(
          animation: entry,
          builder: (c, _) {
            final t = loggedIn ? (reduced ? 1.0 : entry.value) : 0.0;
            final r = markStart;
            final logo = _authEase(t, .02, .60),
                markAlpha = 1 - _authEase(t, .39, .67);
            return Stack(
              key: authScene,
              fit: StackFit.expand,
              children: [
                if (loggedIn)
                  ExcludeSemantics(
                    excluding: t < 1,
                    child: IgnorePointer(
                      ignoring: t < 1,
                      child: Portal(
                        key: ValueKey(
                          value(dashboard['guardian'] as Record, 'id'),
                        ),
                        data: dashboard,
                        now:
                            widget.clock?.call() ??
                            DateTime.now().toUtc().add(
                              const Duration(hours: 2),
                            ),
                        mode: mode,
                        entry: entry,
                        changeMode: changeMode,
                        profile: profile,
                        adjustLock: adjustLock,
                        changeBadge: changeBadge,
                        lastLoaded: lastLoaded,
                        contacts: publicContacts,
                        signOut: finishLogout,
                        refresh: refresh,
                        readNotices: readNotices,
                        sendReport:
                            widget.gateway.sendsReports ? submitReport : null,
                      ),
                    ),
                  ),
                if (!loggedIn || t < 1)
                  ExcludeSemantics(
                    excluding: loggedIn,
                    child: IgnorePointer(
                      ignoring: loggedIn,
                      child: Opacity(
                        opacity: loggedIn ? 1 - _authEase(t, .02, .33) : 1,
                        child: Login(
                          key: const Key('school-login'),
                          animateLaunch: animateLaunch,
                          hideMark: loggedIn && r != null,
                          markKey: authMark,
                          externalIssue: loginIssue,
                          school: publicContacts,
                          onActivate: widget.gateway.activate,
                          allowActivation: widget.gateway is! PrivateSchool,
                          onLogin: (id, pw) => signIn(c, id, pw),
                        ),
                      ),
                    ),
                  ),
                if (loggedIn && t < 1 && r != null && markAlpha > 0)
                  Positioned(
                    left: r.left + r.width * .29 * logo,
                    top: r.top - r.height * .65 * logo,
                    width: r.width * (1 - .58 * logo),
                    height: r.height * (1 - .58 * logo),
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: Opacity(
                          opacity: markAlpha,
                          child: _LoginMark(
                            key: const Key('auth-handoff-mark'),
                            size: r.width * (1 - .58 * logo),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    ),
  );
}

class Login extends StatefulWidget {
  const Login({
    super.key,
    required this.onLogin,
    required this.onActivate,
    this.allowActivation = true,
    this.animateLaunch = false,
    this.markKey,
    this.hideMark = false,
    this.school = const {},
    this.externalIssue,
  });
  final GlobalKey? markKey;
  final bool hideMark, animateLaunch, allowActivation;
  final Record school;
  final SchoolIssue? externalIssue;
  final Future<void> Function(String account, String password) onLogin;
  final Future<void> Function(String account, String code, String password)
  onActivate;
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> with SingleTickerProviderStateMixin {
  late final AnimationController _launch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1720),
    value: widget.animateLaunch ? 0 : 1,
  );
  bool _started = false;
  bool get _settled => _launch.value == 1;
  double _phase(double time, double begin, double end) => Curves.easeInOutCubic
      .transform(((time - begin) / (end - begin)).clamp(0.0, 1.0));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _launch.value = 1;
      } else if (widget.animateLaunch) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _launch.forward();
        });
      }
    }
  }

  Widget _emerge(Widget child) => AnimatedBuilder(
    animation: _launch,
    child: child,
    builder: (c, k) {
      final t = _phase(_launch.value, .56, .98);
      return ExcludeSemantics(
        excluding: !_settled,
        child: IgnorePointer(
          ignoring: !_settled,
          child: Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 14 * (1 - t)),
              child: k,
            ),
          ),
        ),
      );
    },
  );

  final account = TextEditingController(),
      password = TextEditingController(),
      code = TextEditingController(),
      confirm = TextEditingController();
  bool activation = false, show = false, busy = false;
  String? error, info;
  late bool showExternal = widget.externalIssue != null;
  @override
  void dispose() {
    _launch.dispose();
    for (final x in [account, password, code, confirm]) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> signIn() async {
    if (busy) return;
    final id = account.text.trim(), pw = password.text, otp = code.text.trim();
    if (id.isEmpty || pw.isEmpty || id.length > 140 || pw.length > 512) {
      setState(() => error = 'أدخل معرّف الحساب وكلمة المرور.');
      return;
    }
    if (activation && (otp.isEmpty || pw.length < 8 || pw != confirm.text)) {
      setState(
        () => error = 'تحقّق من الرمز وتطابق كلمة المرور (٨ أحرف على الأقل).',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
      info = null;
      showExternal = false;
    });
    try {
      if (activation) {
        await widget.onActivate(id, otp, pw);
        if (mounted) {
          switchMode();
          setState(
            () => info = 'تم التفعيل. سجّل الدخول بكلمة المرور الجديدة.',
          );
        }
      } else {
        await widget.onLogin(id, pw);
        if (mounted) password.clear();
      }
    } on SchoolFailure catch (e) {
      if (mounted) setState(() => error = e.issue.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void switchMode() {
    FocusScope.of(context).unfocus();
    setState(() {
      activation = !activation;
      error = null;
      info = null;
      showExternal = false;
      password.clear();
      code.clear();
      confirm.clear();
    });
  }

  Widget field(
    String key,
    TextEditingController ctrl,
    String label, {
    String? hint,
    bool secret = false,
    bool done = false,
    bool toggle = false,
  }) => TextField(
    key: Key(key),
    controller: ctrl,
    enabled: !busy,
    enableIMEPersonalizedLearning: false,
    autofillHints:
        !widget.allowActivation
            ? null
            : key == 'account'
            ? [AutofillHints.username]
            : key == 'password'
            ? [activation ? AutofillHints.newPassword : AutofillHints.password]
            : null,
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.right,
    autocorrect: false,
    enableSuggestions: false,
    obscureText: secret && !show,
    textInputAction: done ? TextInputAction.done : TextInputAction.next,
    onSubmitted: done ? (_) => signIn() : null,
    onChanged: (_) {
      if (error != null || showExternal) {
        setState(() {
          error = null;
          showExternal = false;
        });
      }
    },
    decoration: _warmInput(
      context,
      label,
      hint: hint,
      label: false,
      suffix:
          toggle
              ? IconButton(
                tooltip: show ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور',
                icon: Icon(
                  show
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => show = !show),
              )
              : null,
    ),
  );
  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c);
    final duration =
        MediaQuery.disableAnimationsOf(c)
            ? Duration.zero
            : const Duration(milliseconds: 290);
    Widget labeled(String title, Widget input) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _warmText(c, title, size: 12, weight: 700),
          const SizedBox(height: 4),
          input,
        ],
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: bars(c).copyWith(
        systemNavigationBarIconBrightness:
            tone.dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: tone.paper,
        body: DecoratedBox(
          decoration: BoxDecoration(
            color: _launch.value == 0 ? _portalInk : tone.ground,
          ),
          child: AnimatedBuilder(
            animation: _launch,
            builder:
                (context, content) => CustomPaint(
                  painter: _LoginBackdrop(_launch.value, dark: tone.dark),
                  child: content,
                ),
            child: SafeArea(
              child: LayoutBuilder(
                builder:
                    (c, b) => SingleChildScrollView(
                      key: const Key('login-scroll'),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: b.maxHeight - 22,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AnimatedBuilder(
                              animation: _launch,
                              builder: (c, _) {
                                final v = MediaQuery.sizeOf(c);
                                final safe = MediaQuery.paddingOf(context);
                                final height = v.height < 660 ? 132.0 : 178.0;
                                final finalTile = v.width < 360 ? 65.0 : 82.0;
                                final move = _phase(_launch.value, .12, .72);
                                final title = _phase(_launch.value, .20, .83);
                                final dx = (v.width / 2) - (24 + finalTile / 2);
                                final dy =
                                    (v.height / 2) -
                                    (safe.top + 10 + height / 2);
                                return SizedBox(
                                  height: height,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Opacity(
                                          opacity: _phase(
                                            _launch.value,
                                            .10,
                                            .32,
                                          ),
                                          child: Transform.translate(
                                            offset: Offset(
                                              -dx * .42 * (1 - title),
                                              (dy + 64) * (1 - title),
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                _warmText(
                                                  c,
                                                  'بوابة أولياء الأمور',
                                                  size: 13,
                                                  weight: 500,
                                                  color: tone.quiet,
                                                ),
                                                _warmText(
                                                  c,
                                                  'مؤسسة العمرابي',
                                                  size: 27,
                                                  weight: 700,
                                                  color: tone.ink,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Transform.translate(
                                        offset: Offset(
                                          dx * (1 - move),
                                          dy * (1 - move),
                                        ),
                                        child: Transform.scale(
                                          scale:
                                              1 +
                                              (116 / finalTile - 1) *
                                                  (1 - move),
                                          child: Opacity(
                                            opacity: widget.hideMark ? 0 : 1,
                                            child: KeyedSubtree(
                                              key: widget.markKey,
                                              child: _LoginMark(
                                                key: const Key(
                                                  'launch-mark-position',
                                                ),
                                                size: finalTile,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            _emerge(
                              Column(
                                key: const Key('launch-form-stage'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AnimatedSize(
                                    duration: duration,
                                    alignment: Alignment.topCenter,
                                    curve: portalSpring,
                                    child: SizedBox(
                                      height: activation ? 12 : 21,
                                    ),
                                  ),
                                  _warmText(
                                    c,
                                    activation
                                        ? 'تفعيل حساب ولي الأمر'
                                        : 'تسجيل الدخول',
                                    size: 24,
                                    weight: 700,
                                  ),
                                  _warmText(
                                    c,
                                    activation
                                        ? 'استخدم رمز التفعيل من إدارة المدرسة لربط حسابك بأبنائك المسجّلين.'
                                        : 'ادخل بحساب ولي الأمر لمتابعة أبنائك.',
                                    size: 13,
                                    color: tone.quiet,
                                  ),
                                  const SizedBox(height: 12),
                                  labeled(
                                    'معرّف حساب ولي الأمر',
                                    field(
                                      'account',
                                      account,
                                      'معرّف حساب ولي الأمر',
                                      hint:
                                          activation
                                              ? 'المعرّف الذي تسلّمته من المدرسة'
                                              : 'معرّف حسابك',
                                    ),
                                  ),
                                  if (activation)
                                    labeled(
                                      'رمز تفعيل المدرسة',
                                      field(
                                        'activation-code',
                                        code,
                                        'رمز تفعيل المدرسة',
                                        hint: 'XXXX-XXXX-XXXX-XXXX',
                                      ),
                                    ),
                                  labeled(
                                    activation
                                        ? 'كلمة المرور الجديدة'
                                        : 'كلمة المرور',
                                    field(
                                      'password',
                                      password,
                                      'كلمة المرور',
                                      hint:
                                          activation
                                              ? '٨ أحرف على الأقل'
                                              : 'كلمة المرور',
                                      secret: true,
                                      toggle: true,
                                      done: !activation,
                                    ),
                                  ),
                                  if (activation)
                                    labeled(
                                      'تأكيد كلمة المرور',
                                      field(
                                        'confirm',
                                        confirm,
                                        'تأكيد كلمة المرور',
                                        secret: true,
                                        done: true,
                                      ),
                                    ),
                                  if (info != null)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Text(info!),
                                    ),
                                  if (error != null ||
                                      (showExternal &&
                                          widget.externalIssue != null))
                                    Semantics(
                                      liveRegion: true,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 9,
                                        ),
                                        child: _warmText(
                                          c,
                                          error ??
                                              widget.externalIssue!.message,
                                          weight: 700,
                                          color: tone.red,
                                        ),
                                      ),
                                    ),
                                  FilledButton(
                                    key: const Key('login-submit'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _burg,
                                      foregroundColor: _creamInk,
                                      minimumSize: const Size.fromHeight(48),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed: busy ? null : signIn,
                                    child: _warmText(
                                      c,
                                      busy
                                          ? 'جارٍ التحقق…'
                                          : activation
                                          ? 'تفعيل الحساب'
                                          : 'دخول',
                                      size: 15,
                                      weight: 700,
                                      color: _creamInk,
                                    ),
                                  ),
                                  if (widget.allowActivation)
                                    TextButton(
                                      key: const Key('activation-toggle'),
                                      onPressed: busy ? null : switchMode,
                                      child: _warmText(
                                        c,
                                        activation
                                            ? 'حسابك مفعّل؟ العودة لتسجيل الدخول'
                                            : 'أول مرة أو نسيت كلمة المرور؟ فعّل حسابك',
                                        size: 12,
                                        weight: 600,
                                        color: tone.red,
                                        align: TextAlign.center,
                                      ),
                                    ),
                                  if (!activation)
                                    _ContactButtons(widget.school),
                                  const SizedBox(height: 8),
                                ],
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
      ),
    );
  }
}

class _LoginMark extends StatelessWidget {
  const _LoginMark({super.key, required this.size});
  final double size;
  @override
  Widget build(BuildContext c) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xffefdec9),
        borderRadius: BorderRadius.circular(size * .26),
        border: Border.all(color: const Color(0xfff7ead6)),
      ),
      child: Center(
        child: Mark(
          size: size * .63,
          plain: true,
          ink: const Color(0xff722841),
        ),
      ),
    ),
  );
}

class _LoginBackdrop extends CustomPainter {
  const _LoginBackdrop(this.value, {this.dark = true});
  final bool dark;
  final double value;
  @override
  void paint(Canvas canvas, Size s) {
    final fade = Curves.easeOut.transform((value / .45).clamp(0.0, 1.0));
    if (fade > 0) {
      canvas.saveLayer(
        Offset.zero & s,
        Paint()..color = Color.fromRGBO(255, 255, 255, fade),
      );
      _WineGround(dark: dark).paint(canvas, s);
      canvas.restore();
    }
    final wash = math.sin(math.pi * value).clamp(0.0, 1.0);
    if (wash > 0) {
      final oval = Rect.fromCenter(
        center: Offset(
          s.width * (.28 - .38 * value),
          s.height * (.39 - .30 * value),
        ),
        width: s.width * 1.7,
        height: s.height * .82,
      );
      canvas.drawOval(
        oval,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Color.fromRGBO(103, 39, 63, wash * .20),
              const Color(0x00110c12),
            ],
          ).createShader(oval),
      );
      canvas.drawOval(
        oval,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..color = Color.fromRGBO(190, 96, 131, wash * .30),
      );
    }
  }

  @override
  bool shouldRepaint(_LoginBackdrop oldDelegate) =>
      oldDelegate.value != value || oldDelegate.dark != dark;
}

class Portal extends StatefulWidget {
  const Portal({
    super.key,
    required this.data,
    required this.now,
    required this.mode,
    required this.changeMode,
    required this.signOut,
    required this.refresh,
    required this.readNotices,
    this.sendReport,
    required this.entry,
    required this.profile,
    required this.adjustLock,
    required this.changeBadge,
    required this.lastLoaded,
    required this.contacts,
  });
  final ValueNotifier<DeviceProfile> profile;
  final DeviceLockEdit adjustLock;
  final Future<void> Function(bool) changeBadge;
  final DateTime? lastLoaded;
  final Record contacts;
  final Record data;
  final DateTime now;
  final ThemeMode mode;
  final ValueChanged<ThemeMode> changeMode;
  final VoidCallback signOut;
  final Future<void> Function(String category, String body)? sendReport;
  final Future<void> Function() refresh;
  final Future<void> Function(List<String>) readNotices;
  final Animation<double> entry;
  @override
  State<Portal> createState() => _PortalState();
}

class _PortalState extends State<Portal> {
  int child = 0, tab = 0, previousTab = 0;
  String? detail;
  final childState = ValueNotifier<int>(0);
  final read = <String>{};
  final pages = PageStorageBucket();
  GlobalKey scheduleSource = GlobalKey(),
      assistantSource = GlobalKey(),
      moreScheduleSource = GlobalKey();
  final scene = GlobalKey();
  final conversations = <String, _WarmThread>{};
  Rect? origin;
  final photos = <String, Uint8List>{};
  bool photosBusy = false;
  String _photoId(Record child) => value(child, 'id');
  String get localScope => value(widget.data['guardian'] as Record, 'id');
  int photoRead = 0;
  @override
  void initState() {
    super.initState();
    unawaited(_loadPhotos());
  }

  Future<void> _loadPhotos() async {
    final ids = students.map(_photoId).toList();
    if (ids.isEmpty || photosBusy) return;
    final turn = ++photoRead;
    try {
      final loaded = await previewPhotoChannel
          .invokeMapMethod<String, Uint8List>('read', {
            'scope': localScope,
            'students': ids,
          });
      if (mounted && photoRead == turn && loaded != null) {
        final current = students.map(_photoId).toSet();
        setState(
          () => photos.addEntries(
            loaded.entries.where((e) => current.contains(e.key)),
          ),
        );
      }
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  Future<void> _changePhoto(Record child, {bool remove = false}) async {
    if (photosBusy) return;
    setState(() => photosBusy = true);
    photoRead++;
    final id = _photoId(child);
    final args = {'scope': localScope, 'student': id};
    try {
      if (remove) {
        final ok = await previewPhotoChannel.invokeMethod<bool>('remove', args);
        if (ok != true) throw PlatformException(code: 'delete_failed');
        if (mounted) setState(() => photos.remove(id));
      } else {
        final bytes = await previewPhotoChannel.invokeMethod<Uint8List>(
          'choose',
          args,
        );
        if (mounted &&
            bytes != null &&
            students.any((k) => _photoId(k) == id)) {
          setState(() => photos[id] = bytes);
        }
      }
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر تحديث الصورة. جرّب صورة أخرى.')),
        );
      }
    } on MissingPluginException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اختيار الصور متاح في تطبيق أندرويد.')),
        );
      }
    } finally {
      if (mounted) setState(() => photosBusy = false);
    }
  }

  List<Record> get students => rows(widget.data['children']);
  Record get student => students[child];
  @override
  void didUpdateWidget(Portal old) {
    super.didUpdateWidget(old);
    if (identical(old.data, widget.data)) return;
    final prior = rows(old.data['children']);
    final priorId = child < prior.length ? value(prior[child], 'id') : '';
    final next = students.indexWhere((s) => value(s, 'id') == priorId);
    child = next < 0 ? 0 : next;
    if (next < 0) {
      detail = null;
      origin = null;
    }
    final available = students.map((s) => value(s, 'id')).toSet();
    photos.removeWhere((id, _) => !available.contains(id));
    if (!setEquals(available, prior.map(_photoId).toSet())) {
      unawaited(_loadPhotos());
    }
    read.retainAll(
      rows(widget.data['announcements']).map((e) => value(e, 'id')).toSet(),
    );
    if (childState.value != child) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) childState.value = child;
      });
    }
  }

  @override
  void dispose() {
    childState.dispose();
    super.dispose();
  }

  void choose(int i) {
    if (i != child) {
      setState(() => child = i);
      childState.value = i;
    }
  }

  void selectTab(int i) {
    if (i != tab || detail != null) {
      setState(() {
        if (i == 0) scheduleSource = GlobalKey();
        if (i == 4) {
          assistantSource = GlobalKey();
          moreScheduleSource = GlobalKey();
        }
        previousTab = tab;
        tab = i;
        detail = null;
        origin = null;
      });
    }
  }

  void openDetail(String type, GlobalKey key) {
    final a = key.currentContext?.findRenderObject();
    final b = scene.currentContext?.findRenderObject();
    Rect? rect;
    if (a is RenderBox && b is RenderBox && a.hasSize && b.hasSize) {
      rect = b.globalToLocal(a.localToGlobal(Offset.zero)) & a.size;
    }
    setState(() {
      detail = type;
      origin = rect;
    });
  }

  Future<void> switchStudent() async {
    if (students.length < 2) return;
    final tone = _WarmTone(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final n = await Navigator.of(context).push<int>(
      PageRouteBuilder<int>(
        opaque: false,
        barrierDismissible: true,
        barrierLabel: 'إغلاق',
        barrierColor: const Color(0x9829131e),
        transitionDuration:
            reduced ? Duration.zero : const Duration(milliseconds: 410),
        reverseTransitionDuration:
            reduced ? Duration.zero : const Duration(milliseconds: 240),
        pageBuilder:
            (c, _, __) => Align(
              alignment: Alignment.bottomCenter,
              child: Material(
                color: tone.paper,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(27),
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(c).height * .76,
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 13),
                      children: [
                        Center(
                          child: Container(
                            width: 34,
                            height: 4,
                            decoration: BoxDecoration(
                              color: tone.line,
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                        ),
                        const SizedBox(height: 11),
                        _heading(
                          c,
                          'اختر الطالب',
                          sub: '${count(students.length)} أبناء مرتبطون بحسابك',
                          trailing: IconButton(
                            tooltip: 'إغلاق',
                            onPressed: () => Navigator.pop(c),
                            icon: Icon(Icons.close, color: tone.red),
                          ),
                        ),
                        for (final (i, s) in students.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: ListTile(
                              key: ValueKey('student-option-$i'),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              selected: i == child,
                              selectedTileColor: tone.blush,
                              leading: CircleAvatar(
                                backgroundColor:
                                    i == child
                                        ? const Color(0xff8c2c43)
                                        : tone.blush,
                                child: _warmText(
                                  c,
                                  studentName(s).characters.first,
                                  size: 16,
                                  color: i == child ? _creamInk : tone.ink,
                                  weight: 700,
                                ),
                              ),
                              title: _warmText(
                                c,
                                studentName(s),
                                size: 13,
                                weight: 700,
                              ),
                              subtitle: _warmText(
                                c,
                                value(s, 'grade_name'),
                                size: 11,
                                color: tone.quiet,
                              ),
                              trailing:
                                  i == child
                                      ? Icon(
                                        Icons.check_rounded,
                                        color: tone.red,
                                      )
                                      : null,
                              onTap: () => Navigator.pop(c, i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        transitionsBuilder:
            (c, a, _, w) => AnimatedBuilder(
              animation: a,
              child: w,
              builder: (c, w) {
                if (reduced) return w!;
                final t = _sheetProgress(a.value);
                return FractionalTranslation(
                  translation: Offset(0, (1 - t) * .54),
                  child: w,
                );
              },
            ),
      ),
    );
    if (n != null && mounted && n >= 0 && n < students.length) choose(n);
  }

  double _sheetProgress(double t) {
    if (t >= 1) return 1;
    final p = SpringSimulation(
      const SpringDescription(mass: 1, stiffness: 325, damping: 23),
      0,
      1,
      0,
    );
    return p.x(.62 * t) / (p.x(.62));
  }

  Future<T?> push<T>(Widget w) =>
      Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => w));
  void timetable() =>
      openDetail('schedule', tab == 4 ? moreScheduleSource : scheduleSource);
  void announcements({bool calendar = false}) => push(
    KAnnouncements(
      data: widget.data,
      read: read,
      initialCalendar: calendar,
      refresh: widget.refresh,
      markServer: widget.readNotices,
      marked: () {
        if (mounted) setState(() {});
      },
    ),
  );
  Widget pickerButton() => KCircle(
    Icons.group_outlined,
    key: const Key('route-student-picker'),
    hint: 'تبديل الطالب',
    size: 48,
    onTap: switchStudent,
  );
  void subjects() => push(
    ValueListenableBuilder<int>(
      valueListenable: childState,
      builder:
          (context, i, _) =>
              students.isEmpty || i >= students.length
                  ? const SizedBox.shrink()
                  : _SchoolSubjects(
                    student: students[i],
                    picker: students.length > 1 ? pickerButton() : null,
                  ),
    ),
  );
  void helper() => openDetail('assistant', assistantSource);
  void receipt(Record payment) => push(
    _PaymentDetails(
      student: student,
      payment: payment,
      school: value(widget.data['school'] as Record, 'name'),
    ),
  );
  void settings() => push(
    _AccountSettings(
      guardian: widget.data['guardian'] as Record,
      mode: widget.mode,
      changeMode: widget.changeMode,
      profile: widget.profile,
      adjustLock: widget.adjustLock,
      changeBadge: widget.changeBadge,
      lastLoaded: widget.lastLoaded,
      signOut: logout,
      showContacts: contacts,
      connected: widget.sendReport != null,
    ),
  );
  void contacts() => push(_SchoolHelp(widget.contacts));
  void report() => push(_SchoolReport(widget.sendReport));
  int get unreadCount =>
      rows(widget.data['announcements'])
          .where((e) => e['read_at'] == null && !read.contains(value(e, 'id')))
          .length;
  Future<void> logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (c) => AlertDialog(
            backgroundColor: _WarmTone(c).paper,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: _warmText(c, 'تسجيل الخروج؟', size: 20, weight: 700),
            content: const Text(
              'ستحتاج إلى رقم الحساب وكلمة المرور للدخول مرة أخرى.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('تسجيل الخروج'),
              ),
            ],
          ),
    );
    if (ok == true && mounted) widget.signOut();
  }

  @override
  Widget build(BuildContext c) {
    final m = detail;
    final tone = _WarmTone(c);
    if (students.isEmpty) {
      return Secondary(
        title: 'حساب ولي الأمر',
        body: _WarmPageList([
          _QuietNotice(
            'لا يوجد طالب مرتبط',
            'تراجع إدارة المدرسة الربط بعد التحقق من صلة ولي الأمر. لا يمكن إضافة طالب من الهاتف.',
            Icons.group_outlined,
          ),
          OutlinedButton(
            onPressed: settings,
            child: const Text('الإعدادات وحسابي'),
          ),
          OutlinedButton(
            onPressed: widget.refresh,
            child: const Text('إعادة التحقق'),
          ),
          TextButton(onPressed: logout, child: const Text('تسجيل الخروج')),
        ]),
      );
    }
    final s = student;
    final reduced = MediaQuery.disableAnimationsOf(c);
    final title = switch (m) {
      'schedule' => 'الجدول',
      'assistant' => 'المساعد',
      _ =>
        [
          widget.now.hour < 12 ? 'صباح الخير' : 'مساء الخير',
          'النتائج',
          'الحضور',
          'الرسوم',
          'المزيد',
        ][tab],
    };
    final subtitle =
        tab == 0 && m == null
            ? 'أهلًا بك في مؤسسة العمرابي'
            : tab == 4 && m == null
            ? 'مؤسسة العمرابي'
            : studentName(s);
    final active = switch (m) {
      'schedule' => tab,
      'assistant' => 4,
      _ => tab,
    };
    final content = switch (m) {
      'schedule' => _CompactSchedule(
        s,
        widget.now,
        key: const Key('warm-schedule-route'),
      ),
      'assistant' => _WarmChat(
        student: s,
        now: widget.now,
        key: const Key('warm-assistant-route'),
        conversations: conversations,
      ),
      _ => switch (tab) {
        0 => _WarmHome(
          data: widget.data,
          students: students,
          index: child,
          date: widget.now,
          select: choose,
          schedule: timetable,
          announce: announcements,
          source: scheduleSource,
          photos: photos,
          entry: widget.entry,
        ),
        1 => _DetailedResults(s, subjects),
        2 => _WarmAttendance(
          s,
          widget.now,
          key: ValueKey('warm-calendar-$child'),
        ),
        3 => _WarmFees(s, receipt),
        _ => ValueListenableBuilder<DeviceProfile>(
          valueListenable: widget.profile,
          builder:
              (c, p, _) => _WarmMore(
                guardian: widget.data['guardian'] as Record,
                children: students,
                photos: photos,
                photosBusy: photosBusy,
                changePhoto: (k) => _changePhoto(k),
                removePhoto: (k) => _changePhoto(k, remove: true),
                settings: settings,
                assistantSource: assistantSource,
                scheduleSource: moreScheduleSource,
                entries: [
                  (
                    icon: Icons.calendar_month_outlined,
                    name: 'الجدول الدراسي',
                    tap: timetable,
                  ),
                  (
                    icon: Icons.menu_book_outlined,
                    name: 'المواد الدراسية',
                    tap: subjects,
                  ),
                  (
                    icon: Icons.campaign_outlined,
                    name: 'الإعلانات',
                    tap: announcements,
                  ),
                  (
                    icon: Icons.event_outlined,
                    name: 'التقويم المدرسي',
                    tap: () => announcements(calendar: true),
                  ),
                  (
                    icon: Icons.auto_awesome_outlined,
                    name: 'المساعد',
                    tap: helper,
                  ),
                  (
                    icon: Icons.chat_outlined,
                    name: 'تواصل مع المدرسة',
                    tap: contacts,
                  ),
                  (
                    icon: Icons.flag_outlined,
                    name: 'الإبلاغ عن مشكلة',
                    tap: report,
                  ),
                ],
                unread: p.badge ? unreadCount : 0,
              ),
        ),
      },
    };
    void back() => setState(() {
      if (tab == 0) scheduleSource = GlobalKey();
      if (tab == 4) {
        assistantSource = GlobalKey();
        moreScheduleSource = GlobalKey();
      }
      detail = null;
      origin = null;
    });
    final routeKey = '${m ?? tab}';
    final rtl = Directionality.of(c) == TextDirection.rtl;
    final side = (tab >= previousTab ? 1.0 : -1.0) * (rtl ? -1 : 1);
    Widget tabMotion(Widget w, Animation<double> a) => AnimatedBuilder(
      animation: a,
      child: w,
      builder: (c, w) {
        final incoming = a.status != AnimationStatus.reverse;
        final frame = flatTabPageFrame(
          incoming ? a.value : 1 - a.value,
          incoming: incoming,
          side: incoming ? side : -side,
        );
        return IgnorePointer(
          ignoring: !incoming,
          child: Opacity(
            opacity: frame.opacity,
            child: Transform.translate(offset: frame.offset, child: w),
          ),
        );
      },
    );
    return PopScope(
      canPop: m == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && m != null) back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: bars(c),
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          body: DecoratedBox(
            decoration: BoxDecoration(color: tone.ground),
            child: CustomPaint(
              painter: _WineGround(dark: tone.dark),
              child: Column(
                children: [
                  Expanded(
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        children: [
                          AnimatedSwitcher(
                            duration:
                                reduced ? Duration.zero : portalTabDuration,
                            transitionBuilder: tabMotion,
                            child: KeyedSubtree(
                              key: ValueKey(routeKey),
                              child: _AuthStage(
                                entry: widget.entry,
                                begin: .19,
                                end: .66,
                                dy: 8,
                                child: _WarmHeader(
                                  title: title,
                                  sub: subtitle,
                                  avatar:
                                      tab == 0 && m == null
                                          ? studentName(s).characters.first
                                          : null,
                                  icon:
                                      tab == 0
                                          ? null
                                          : FloatingPortalNav.icons[tab],
                                  onBack: m != null ? back : null,
                                  action:
                                      (tab == 4 && m == null) ||
                                              students.length < 2
                                          ? null
                                          : _WarmPickerButton(
                                            students,
                                            child,
                                            switchStudent,
                                            key: const Key(
                                              'route-student-picker',
                                            ),
                                          ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            key: scene,
                            child: PageStorage(
                              bucket: pages,
                              child: AnimatedSwitcher(
                                duration:
                                    reduced
                                        ? Duration.zero
                                        : origin != null
                                        ? const Duration(milliseconds: 460)
                                        : portalTabDuration,
                                layoutBuilder:
                                    (current, old) => Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        for (final e in old)
                                          IgnorePointer(child: e),
                                        if (current != null) current,
                                      ],
                                    ),
                                transitionBuilder: (w, a) {
                                  final aKey = w.key as ValueKey<String>;
                                  final ownOrigin =
                                      aKey.value == routeKey ? origin : null;
                                  if (ownOrigin == null) return tabMotion(w, a);
                                  return AnimatedBuilder(
                                    animation: a,
                                    child: w,
                                    builder: (c, w) {
                                      final t = a.value;
                                      final incoming =
                                          a.status != AnimationStatus.reverse;
                                      final anchor = ownOrigin;
                                      final progress = portalSpring.transform(
                                        (reduced || !incoming)
                                            ? 1
                                            : t.clamp(0.0, 1.0),
                                      );
                                      return Opacity(
                                        opacity:
                                            incoming
                                                ? (0.38 + .62 * progress).clamp(
                                                  0.0,
                                                  1.0,
                                                )
                                                : t * .72,
                                        child: ClipRRect(
                                          clipper: _ContainerFlight(
                                            anchor,
                                            progress,
                                          ),
                                          child: Transform.translate(
                                            offset: Offset(
                                              0,
                                              6 * (1 - progress),
                                            ),
                                            child: w,
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                                child: KeyedSubtree(
                                  key: ValueKey(routeKey),
                                  child: RefreshIndicator(
                                    key: const Key('portal-pull-refresh'),
                                    onRefresh: widget.refresh,
                                    child: content,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _AuthStage(
                    entry: widget.entry,
                    begin: .67,
                    end: 1,
                    dy: 17,
                    child: ValueListenableBuilder<DeviceProfile>(
                      valueListenable: widget.profile,
                      builder:
                          (c, p, _) => FloatingPortalNav(
                            active,
                            selectTab,
                            switchStudent,
                            moreUnread: p.badge ? unreadCount : 0,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Secondary extends StatelessWidget {
  const Secondary({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.action,
  });
  final String title;
  final Widget body;
  final String? subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final tone = _WarmTone(context);
    final canBack = Navigator.canPop(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: bars(context),
      child: Scaffold(
        backgroundColor: tone.ground,
        body: CustomPaint(
          painter: _WineGround(dark: tone.dark),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(17, 8, 17, 8),
                  child: _WarmPanel(
                    corner: 16,
                    wave: false,
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        if (canBack)
                          IconButton(
                            tooltip: 'رجوع',
                            onPressed: () => Navigator.maybePop(context),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _warmText(
                                  context,
                                  title,
                                  size: 19,
                                  weight: 700,
                                ),
                                if (subtitle != null)
                                  _warmText(
                                    context,
                                    subtitle!,
                                    size: 12,
                                    color: tone.quiet,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (action != null) action!,
                      ],
                    ),
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class KAnnouncements extends StatefulWidget {
  const KAnnouncements({
    super.key,
    required this.data,
    required this.read,
    required this.marked,
    required this.refresh,
    required this.markServer,
    this.initialCalendar = false,
  });
  final Record data;
  final Set<String> read;
  final VoidCallback marked;
  final Future<void> Function() refresh;
  final Future<void> Function(List<String>) markServer;
  final bool initialCalendar;
  @override
  State<KAnnouncements> createState() => _KAnnouncementsState();
}

class _KAnnouncementsState extends State<KAnnouncements> {
  late bool events = widget.initialCalendar;
  bool busy = false;
  bool isRead(Record row) =>
      row['read_at'] != null || widget.read.contains(value(row, 'id'));
  bool get offline => widget.data['notice_mode'] == 'offline';
  Future<void> mark(List<Record> records) async {
    if (busy || offline) return;
    final ids =
        records
            .where((e) => !isRead(e))
            .map((e) => value(e, 'id'))
            .where((x) => x.isNotEmpty)
            .toSet()
            .toList();
    if (ids.isEmpty) return;
    setState(() => busy = true);
    try {
      await widget.markServer(ids);
      if (mounted) {
        setState(() => widget.read.addAll(ids));
        widget.marked();
      }
    } on SchoolFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.issue.message)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c);
    final news =
        rows(widget.data['announcements']).toList()..sort(
          (a, b) =>
              value(b, 'published_at').compareTo(value(a, 'published_at')),
        );
    final days =
        rows(widget.data['events']).toList()..sort(
          (a, b) => value(a, 'starts_on').compareTo(value(b, 'starts_on')),
        );
    final list = events ? days : news;
    final unread = news.where((e) => !isRead(e)).length;
    final status = widget.data['notice_mode'];
    return Secondary(
      title: 'الإعلانات والتقويم',
      subtitle:
          events
              ? 'مواعيد المدرسة'
              : unread == 0
              ? 'لا توجد رسائل غير مقروءة'
              : '${count(unread)} غير مقروءة',
      action: IconButton(
        tooltip: 'تحديث',
        onPressed: offline ? null : widget.refresh,
        icon: const Icon(Icons.refresh_rounded),
      ),
      body: _WarmPageList([
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final item in [(false, 'الإعلانات'), (true, 'التقويم')])
              ChoiceChip(
                label: Text(item.$2),
                selected: events == item.$1,
                onSelected: (_) => setState(() => events = item.$1),
              ),
            if (!events && unread > 0 && !offline)
              TextButton.icon(
                key: const Key('notice-mark-all'),
                onPressed: busy ? null : () => mark(news),
                icon: const Icon(Icons.done_all_rounded),
                label: const Text('قراءة الكل'),
              ),
          ],
        ),
        if (!events && status == 'offline')
          const _QuietNotice(
            'الاتصال غير متاح',
            'يمكنك قراءة الإعلانات المعروضة ولكن لا يمكن حفظ حالة القراءة الآن.',
            Icons.wifi_off_rounded,
          ),
        if (!events && status == 'disabled')
          const _QuietNotice(
            'إشعارات الجهاز متوقفة',
            'تظل الإعلانات متاحة في هذه الصفحة.',
            Icons.notifications_off_outlined,
          ),
        if (list.isEmpty)
          _QuietNotice(
            events ? 'لا توجد مواعيد' : 'لا توجد إعلانات',
            events
                ? 'ستظهر هنا المواعيد التي تنشرها المدرسة.'
                : 'ستظهر هنا رسائل المدرسة عند نشرها.',
            events ? Icons.event_outlined : Icons.campaign_outlined,
          ),
        for (final e in list)
          _WarmPanel(
            wave: false,
            corner: 17,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 7,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      events
                          ? Icons.event_outlined
                          : isRead(e)
                          ? Icons.mark_email_read_outlined
                          : Icons.mark_email_unread_outlined,
                      color: tone.red,
                      size: 17,
                    ),
                    _warmText(
                      c,
                      kDate(
                        value(e, events ? 'starts_on' : 'published_at'),
                        year: true,
                      ),
                      size: 11,
                      color: tone.quiet,
                    ),
                    if (!events && !isRead(e))
                      _warmText(c, 'غير مقروء', size: 11, color: tone.red),
                    if (!events &&
                        {
                          'high',
                          'important',
                          'urgent',
                        }.contains(value(e, 'priority')))
                      _warmText(c, 'مهم', size: 11, color: tone.red),
                  ],
                ),
                const SizedBox(height: 7),
                _warmText(c, value(e, 'title'), size: 16, weight: 700),
                const SizedBox(height: 4),
                _warmText(
                  c,
                  value(e, events ? 'description' : 'body'),
                  size: 13,
                  color: tone.quiet,
                ),
                if (!events && !isRead(e) && !offline)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: ValueKey('notice-read-${value(e, 'id')}'),
                      onPressed: busy ? null : () => mark([e]),
                      child: const Text('تحديد كمقروء'),
                    ),
                  ),
              ],
            ),
          ),
      ], keyName: 'school-notice-list'),
    );
  }
}
