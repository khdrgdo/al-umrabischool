part of 'main.dart';

typedef DeviceLockEdit =
    Future<String> Function(
      String operation, {
      String? pin,
      String? current,
      bool? enabled,
    });
typedef _Unlock = Future<String> Function({String? pin, bool biometric});

Widget _settingsCard(
  BuildContext c,
  String title,
  List<Widget> rows, {
  String? detail,
  bool featured = false,
}) => _WarmPanel(
  rose: featured,
  wave: false,
  corner: 20,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [_heading(c, title, sub: detail), _rowsWarm(c, rows)],
  ),
);

class _AccountSettings extends StatefulWidget {
  const _AccountSettings({
    required this.guardian,
    required this.mode,
    required this.changeMode,
    required this.profile,
    required this.adjustLock,
    required this.changeBadge,
    required this.lastLoaded,
    required this.signOut,
    required this.showContacts,
    required this.connected,
  });
  final Record guardian;
  final ThemeMode mode;
  final ValueChanged<ThemeMode> changeMode;
  final ValueNotifier<DeviceProfile> profile;
  final DeviceLockEdit adjustLock;
  final Future<void> Function(bool) changeBadge;
  final DateTime? lastLoaded;
  final VoidCallback signOut, showContacts;
  final bool connected;
  @override
  State<_AccountSettings> createState() => _AccountSettingsState();
}

class _AccountSettingsState extends State<_AccountSettings> {
  late ThemeMode mode = widget.mode;
  void lockDialog(String purpose) => showDialog<void>(
    context: context,
    builder: (c) => _PinSettingsDialog(purpose, widget.adjustLock),
  );
  void showPrivacy() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const _LocalPrivacy()));
  void passwordHelp() => showDialog<void>(
    context: context,
    builder:
        (c) => AlertDialog(
          backgroundColor: _WarmTone(c).paper,
          title: const Text('كلمة مرور المدرسة'),
          content: const Text(
            'تغيير أو إعادة تعيين كلمة المرور يحتاج الاتصال بنظام المدرسة. اطلب من الإدارة رمز تفعيل للحساب إذا نسيت كلمة المرور. قفل هذا التطبيق منفصل عن كلمة مرور المدرسة.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('إغلاق'),
            ),
          ],
        ),
  );
  @override
  Widget build(BuildContext c) {
    final tone = _WarmTone(c),
        guardian = widget.guardian,
        last = widget.lastLoaded;
    return ValueListenableBuilder<DeviceProfile>(
      valueListenable: widget.profile,
      builder:
          (c, settings, _) => Secondary(
            title: 'الإعدادات وحسابي',
            subtitle: 'بوابة أولياء الأمور',
            body: _WarmPageList(
              [
                _WarmPanel(
                  rose: true,
                  wave: false,
                  corner: 20,
                  child: Row(
                    children: [
                      KCircle(
                        Icons.person_outline_rounded,
                        size: 49,
                        hint: 'ولي الأمر',
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _warmText(
                              c,
                              value(guardian, 'full_name', 'ولي الأمر'),
                              size: 20,
                              weight: 700,
                            ),
                            const SizedBox(height: 2),
                            _warmText(
                              c,
                              'حساب ولي الأمر',
                              size: 12,
                              color: tone.quiet,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                _settingsCard(c, 'الحساب', [
                  if (value(guardian, 'account_code').isNotEmpty)
                    _surfaceRow(
                      c,
                      'معرّف الحساب',
                      subtitle:
                          '\u2066${value(guardian, 'account_code')}\u2069',
                      icon: Icons.badge_outlined,
                    ),
                  if (value(guardian, 'phone').isNotEmpty)
                    _surfaceRow(
                      c,
                      'هاتف التواصل',
                      subtitle: '\u2066${value(guardian, 'phone')}\u2069',
                      icon: Icons.phone_outlined,
                    ),
                  _surfaceRow(
                    c,
                    'حالة الحساب',
                    end:
                        value(guardian, 'status') == 'active'
                            ? 'مفعّل'
                            : 'غير متاح',
                    icon: Icons.verified_user_outlined,
                  ),
                ]),
                _WarmPanel(
                  wave: false,
                  corner: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _heading(
                        c,
                        'المظهر',
                        sub: 'يُحفظ اختيارك على هذا الجهاز',
                      ),
                      Wrap(
                        spacing: 7,
                        runSpacing: 6,
                        children: [
                          for (final (m, title) in [
                            (ThemeMode.system, 'حسب الجهاز'),
                            (ThemeMode.light, 'فاتح'),
                            (ThemeMode.dark, 'داكن'),
                          ])
                            ChoiceChip(
                              key: ValueKey('settings-theme-${m.name}'),
                              label: Text(title),
                              selected: mode == m,
                              onSelected: (_) {
                                setState(() => mode = m);
                                widget.changeMode(m);
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                _settingsCard(c, 'الأمان', [
                  _surfaceRow(
                    c,
                    'كلمة مرور المدرسة',
                    subtitle: 'التغيير وإعادة التعيين عبر إدارة المدرسة',
                    icon: Icons.key_outlined,
                    onTap: passwordHelp,
                    key: const Key('settings-password-help'),
                  ),
                  if (!settings.ready)
                    _surfaceRow(
                      c,
                      'قفل التطبيق',
                      subtitle: 'غير متاح على هذا الجهاز',
                      icon: Icons.lock_outline,
                    )
                  else ...[
                    SwitchListTile(
                      key: const Key('settings-pin'),
                      title: const Text('قفل التطبيق برمز'),
                      subtitle: const Text(
                        'يُطلب عند الدخول إلى الحساب أو العودة إلى التطبيق',
                      ),
                      value: settings.pin,
                      onChanged: (on) => lockDialog(on ? 'enable' : 'remove'),
                    ),
                    if (settings.pin)
                      _surfaceRow(
                        c,
                        'تغيير رمز القفل',
                        icon: Icons.pin_outlined,
                        onTap: () => lockDialog('change'),
                      ),
                    if (settings.pin && settings.biometricAvailable)
                      SwitchListTile(
                        key: const Key('settings-biometric'),
                        title: const Text('الفتح بالبصمة أو القياس الحيوي'),
                        subtitle: const Text('يبقى رمز التطبيق خيارًا بديلًا'),
                        value: settings.biometric,
                        onChanged: (on) => lockDialog(on ? 'bioOn' : 'bioOff'),
                      ),
                    if (settings.pin && !settings.biometricAvailable)
                      _surfaceRow(
                        c,
                        'القياس الحيوي غير متاح',
                        subtitle: 'يمكنك فتح التطبيق بالرمز على هذا الجهاز.',
                        icon: Icons.fingerprint_rounded,
                      ),
                  ],
                ]),
                _settingsCard(c, 'الإعلانات والإشعارات', [
                  SwitchListTile(
                    key: const Key('settings-unread'),
                    title: const Text('علامة الإعلانات غير المقروءة'),
                    subtitle: const Text(
                      'تظهر بجوار «المزيد» وفي قائمة الخدمات',
                    ),
                    value: settings.badge,
                    onChanged: settings.ready ? widget.changeBadge : null,
                  ),
                  _surfaceRow(
                    c,
                    'إشعارات الجهاز',
                    subtitle:
                        'غير متصلة بالنظام. الإعلانات متاحة داخل التطبيق.',
                    icon: Icons.notifications_off_outlined,
                  ),
                ]),
                _settingsCard(c, 'التطبيق والخصوصية', [
                  _surfaceRow(
                    c,
                    'الإصدار',
                    end: '\u20661.4.0 (18)\u2069',
                    icon: Icons.info_outline,
                  ),
                  _surfaceRow(
                    c,
                    'آخر تحميل على هذا الجهاز',
                    subtitle:
                        last == null
                            ? 'لم يتم التحميل بعد'
                            : '${fullDate(isoDay(last))}، \u2066${count(last.hour).padLeft(2, '٠')}:${count(last.minute).padLeft(2, '٠')}\u2069',
                    icon: Icons.schedule_rounded,
                  ),
                  _surfaceRow(
                    c,
                    'مزامنة المدرسة',
                    subtitle:
                        widget.connected
                            ? 'تُحدّث من حساب المدرسة'
                            : 'نسخة تجريبية غير متصلة',
                    icon:
                        widget.connected
                            ? Icons.cloud_outlined
                            : Icons.cloud_off_outlined,
                  ),
                  _surfaceRow(
                    c,
                    'خصوصية البيانات على الجهاز',
                    icon: Icons.shield_outlined,
                    onTap: showPrivacy,
                  ),
                  _surfaceRow(
                    c,
                    'تواصل مع المدرسة',
                    icon: Icons.chat_outlined,
                    onTap: widget.showContacts,
                  ),
                ]),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: tone.red),
                  onPressed: widget.signOut,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('تسجيل الخروج'),
                ),
              ],
              keyName: 'account-settings',
              bottomSpace: 22,
            ),
          ),
    );
  }
}

class _LocalPrivacy extends StatelessWidget {
  const _LocalPrivacy();
  @override
  Widget build(BuildContext c) => Secondary(
    title: 'خصوصية البيانات على الجهاز',
    body: _WarmPageList([
      const _QuietNotice(
        'تظل البيانات على الجهاز',
        'لا يتصل التطبيق بنظام المدرسة في هذه النسخة. الصور لا تُرسل ولا تدخل في النسخ الاحتياطية للتطبيق.',
        Icons.shield_outlined,
      ),
      _settingsCard(c, 'ما الذي يُحفظ؟', [
        _surfaceRow(
          c,
          'صور الأبناء',
          subtitle:
              'نسخة مصغّرة ومشفّرة داخل التطبيق، مرتبطة بهذا الحساب. يمكنك حذفها من «صور الأبناء».',
          icon: Icons.photo_outlined,
        ),
        _surfaceRow(
          c,
          'الإعدادات والإعلانات',
          subtitle:
              'اختيار المظهر وتفضيل العلامة وحالة القراءة تُحفظ على هذا الجهاز.',
          icon: Icons.settings_outlined,
        ),
        _surfaceRow(
          c,
          'قفل التطبيق',
          subtitle: 'الرمز منفصل عن حساب المدرسة. تحقق البصمة يتم عبر أندرويد.',
          icon: Icons.lock_outline,
        ),
        _surfaceRow(
          c,
          'البلاغات',
          subtitle: 'لا تكتب بيانات حساسة أو كلمة مرور في البلاغ.',
          icon: Icons.flag_outlined,
        ),
      ]),
    ], keyName: 'local-privacy'),
  );
}

class _SchoolHelp extends StatelessWidget {
  const _SchoolHelp(this.school);
  final Record school;
  @override
  Widget build(BuildContext c) => Secondary(
    title: 'تواصل مع المدرسة',
    subtitle: value(school, 'name', 'مؤسسة العمرابي'),
    body: _WarmPageList([
      const _QuietNotice(
        'إدارة المدرسة',
        'استخدم القنوات الرسمية عندما تتوفر. راجع الإدارة لتفعيل الحساب أو تصحيح البيانات.',
        Icons.contact_support_outlined,
      ),
      if (_schoolContact(school, true) == null &&
          _schoolContact(school, false) == null)
        const _QuietNotice(
          'قنوات التواصل غير متاحة الآن',
          'لم تُضف المدرسة روابط رسمية في هذه النسخة.',
          Icons.info_outline_rounded,
        )
      else
        _WarmPanel(wave: false, corner: 20, child: _ContactButtons(school)),
    ], keyName: 'contact-school'),
  );
}

class _SchoolReport extends StatefulWidget {
  const _SchoolReport(this.send);
  final Future<void> Function(String category, String body)? send;
  @override
  State<_SchoolReport> createState() => _SchoolReportState();
}

class _SchoolReportState extends State<_SchoolReport> {
  final note = TextEditingController();
  static const labels = {
    'bug': 'مشكلة',
    'question': 'سؤال',
    'suggestion': 'اقتراح',
  };
  String type = 'bug';
  String? error;
  bool sending = false, received = false;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final send = widget.send;
    if (send == null || sending || received) return;
    final text = note.text.trim();
    if (text.runes.length < 5 || text.runes.length > 500) {
      setState(() => error = SchoolIssue.reportInvalid.message);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await send(type, text);
      if (!mounted) return;
      note.clear();
      setState(() => received = true);
    } on SchoolFailure catch (e) {
      if (mounted) setState(() => error = e.issue.message);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  void preview() {
    final text = note.text.trim();
    if (text.isEmpty) {
      setState(() => error = 'اكتب وصفًا مختصرًا أولًا.');
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (c) => Secondary(
              title: 'مسودة غير مرسلة',
              body: _WarmPageList([
                const _QuietNotice(
                  'لم يُرسل شيء',
                  'خدمة إرسال البلاغات غير متصلة بعد. المسودة هنا للمراجعة فقط.',
                  Icons.info_outline_rounded,
                ),
                _WarmPanel(
                  wave: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _heading(c, labels[type]!),
                      _warmText(c, text, size: 15),
                    ],
                  ),
                ),
              ], keyName: 'report-preview'),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) => Secondary(
    title: 'الإبلاغ عن مشكلة',
    body: _WarmPageList([
      if (received)
        const _QuietNotice(
          'استلمت المدرسة البلاغ',
          'أُضيف البلاغ إلى قائمة مراجعة الإدارة.',
          Icons.check_circle_outline,
        )
      else if (widget.send == null)
        const _QuietNotice(
          'إنشاء مسودة فقط',
          'إرسال البلاغ للمدرسة غير متاح الآن. لا تُدرج بيانات طالب أو كلمات مرور.',
          Icons.flag_outlined,
        ),
      if (!received)
        _WarmPanel(
          wave: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _heading(c, 'نوع البلاغ'),
              if (widget.send != null)
                const Text(
                  'يصل البلاغ لإدارة المدرسة. لا تكتب كلمة مرور أو بيانات حساسة.',
                ),
              Wrap(
                spacing: 7,
                runSpacing: 5,
                children: [
                  for (final s in labels.keys)
                    ChoiceChip(
                      label: Text(labels[s]!),
                      selected: type == s,
                      onSelected:
                          sending ? null : (_) => setState(() => type = s),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('report-note'),
                controller: note,
                enabled: !sending,
                enableIMEPersonalizedLearning: false,
                maxLength: 500,
                minLines: 3,
                maxLines: 6,
                onChanged: (_) {
                  if (error != null) setState(() => error = null);
                },
                decoration: InputDecoration(
                  labelText: 'وصف مختصر',
                  errorText: error,
                ),
              ),
              FilledButton.icon(
                key: Key(
                  widget.send == null ? 'report-preview-action' : 'report-send',
                ),
                onPressed:
                    sending
                        ? null
                        : widget.send == null
                        ? preview
                        : submit,
                icon: Icon(
                  widget.send == null
                      ? Icons.article_outlined
                      : Icons.send_outlined,
                ),
                label: Text(
                  sending
                      ? 'جارٍ الإرسال…'
                      : widget.send == null
                      ? 'مراجعة المسودة'
                      : 'إرسال البلاغ للمدرسة',
                ),
              ),
            ],
          ),
        ),
    ], keyName: 'school-report'),
  );
}

class _PinField extends StatelessWidget {
  const _PinField(
    this.input,
    this.label, {
    super.key,
    this.onSubmit,
    this.enabled = true,
  });
  final TextEditingController input;
  final String label;
  final VoidCallback? onSubmit;
  final bool enabled;
  @override
  Widget build(BuildContext c) => TextField(
    controller: input,
    enabled: enabled,
    obscureText: true,
    enableSuggestions: false,
    autocorrect: false,
    enableIMEPersonalizedLearning: false,
    keyboardType: TextInputType.number,
    textDirection: TextDirection.ltr,
    textInputAction:
        onSubmit == null ? TextInputAction.next : TextInputAction.done,
    onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
    inputFormatters: [
      FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹]')),
      LengthLimitingTextInputFormatter(4),
    ],
    decoration: InputDecoration(labelText: label),
  );
}

class _PinSettingsDialog extends StatefulWidget {
  const _PinSettingsDialog(this.purpose, this.adjust);
  final String purpose;
  final DeviceLockEdit adjust;
  @override
  State<_PinSettingsDialog> createState() => _PinSettingsDialogState();
}

class _PinSettingsDialogState extends State<_PinSettingsDialog> {
  final current = TextEditingController(),
      first = TextEditingController(),
      again = TextEditingController();
  bool busy = false;
  String? error;
  bool get needsNew => widget.purpose == 'enable' || widget.purpose == 'change';
  bool get needsCurrent => widget.purpose != 'enable';
  String get title => switch (widget.purpose) {
    'enable' => 'تعيين رمز قفل التطبيق',
    'change' => 'تغيير رمز قفل التطبيق',
    'remove' => 'إيقاف قفل التطبيق',
    'bioOn' => 'تفعيل الفتح بالبصمة',
    'bioOff' => 'إيقاف الفتح بالبصمة',
    _ => 'قفل التطبيق',
  };
  @override
  void dispose() {
    current.dispose();
    first.dispose();
    again.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    final old = localPinAscii(current.text),
        next = localPinAscii(first.text),
        check = localPinAscii(again.text);
    if ((needsCurrent && old.length != 4) || (needsNew && next.length != 4)) {
      setState(() => error = lockFeedback('invalid'));
      return;
    }
    if (needsNew && next != check) {
      setState(() => error = 'الرمزان غير متطابقين.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    final status = switch (widget.purpose) {
      'enable' || 'change' => await widget.adjust(
        'setPin',
        pin: next,
        current: needsCurrent ? old : null,
      ),
      'remove' => await widget.adjust('removePin', pin: old),
      _ => await widget.adjust(
        'setBiometric',
        pin: old,
        enabled: widget.purpose == 'bioOn',
      ),
    };
    if (!mounted) return;
    current.clear();
    first.clear();
    again.clear();
    if (status == 'ok') {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      busy = false;
      error = lockFeedback(status);
    });
  }

  @override
  Widget build(BuildContext c) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      backgroundColor: _WarmTone(c).paper,
      scrollable: true,
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.purpose == 'enable')
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'اختر أربعة أرقام مختلفة عن كلمة مرور المدرسة. احفظ الرمز لأن إعادة تعيينه غير متاحة من شاشة القفل.',
              ),
            ),
          if (needsCurrent)
            _PinField(
              current,
              'الرمز الحالي',
              key: const Key('pin-current'),
              enabled: !busy,
              onSubmit: needsNew ? null : submit,
            ),
          if (needsCurrent && needsNew) const SizedBox(height: 9),
          if (needsNew) ...[
            _PinField(
              first,
              'الرمز الجديد',
              key: const Key('pin-new'),
              enabled: !busy,
            ),
            const SizedBox(height: 9),
            _PinField(
              again,
              'تأكيد الرمز',
              key: const Key('pin-confirm'),
              onSubmit: submit,
              enabled: !busy,
            ),
          ],
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Semantics(
                liveRegion: true,
                child: _warmText(c, error!, color: _WarmTone(c).red),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(c).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          key: const Key('pin-save'),
          onPressed: busy ? null : submit,
          child: Text(busy ? 'جارٍ التحقق…' : 'تأكيد'),
        ),
      ],
    ),
  );
}

// The lock sits above every application route. Its own overlay lets editable
// text handle the keyboard without exposing the guarded route's Navigator.
class _GateOverlay extends StatefulWidget {
  const _GateOverlay({required this.child});
  final Widget child;
  @override
  State<_GateOverlay> createState() => _GateOverlayState();
}

class _GateOverlayState extends State<_GateOverlay> {
  late final OverlayEntry entry = OverlayEntry(builder: (_) => widget.child);

  @override
  void didUpdateWidget(_GateOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    entry.markNeedsBuild();
  }

  @override
  void dispose() {
    entry.remove();
    entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [entry]);
}

class _ProtectedLogout extends StatefulWidget {
  const _ProtectedLogout({required this.signOut});
  final VoidCallback signOut;
  @override
  State<_ProtectedLogout> createState() => _ProtectedLogoutState();
}

class _ProtectedLogoutState extends State<_ProtectedLogout> {
  bool confirm = false;
  @override
  Widget build(BuildContext c) =>
      confirm
          ? Column(
            children: [
              const Text('ستحتاج إلى رقم الحساب وكلمة المرور للدخول مرة أخرى.'),
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => setState(() => confirm = false),
                    child: const Text('إلغاء'),
                  ),
                  TextButton(
                    onPressed: widget.signOut,
                    child: const Text('تأكيد تسجيل الخروج'),
                  ),
                ],
              ),
            ],
          )
          : TextButton(
            onPressed: () => setState(() => confirm = true),
            child: const Text('تسجيل الخروج'),
          );
}

class _DeviceGate extends StatefulWidget {
  const _DeviceGate({
    required this.hasBiometric,
    required this.unlock,
    required this.signOut,
  });
  final bool hasBiometric;
  final _Unlock unlock;
  final VoidCallback signOut;
  @override
  State<_DeviceGate> createState() => _DeviceGateState();
}

class _DeviceGateState extends State<_DeviceGate> {
  final pin = TextEditingController();
  String? error;
  bool busy = false;
  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  Future<void> submit({bool bio = false}) async {
    if (busy) return;
    final typed = localPinAscii(pin.text);
    if (!bio && typed.length != 4) {
      setState(() => error = lockFeedback('invalid'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    final result = await widget.unlock(pin: bio ? null : typed, biometric: bio);
    if (!mounted) return;
    pin.clear();
    setState(() {
      busy = false;
      error = result == 'ok' ? null : lockFeedback(result);
    });
  }

  @override
  Widget build(BuildContext c) => Material(
    color: _WarmTone(c).ground,
    child: CustomPaint(
      painter: _WineGround(dark: _WarmTone(c).dark),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: _WarmPanel(
                rose: true,
                wave: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _LoginMark(size: 57),
                    ),
                    const SizedBox(height: 15),
                    _heading(
                      c,
                      'التطبيق مقفل',
                      sub: 'أدخل رمز القفل المحلي للمتابعة إلى حسابك.',
                    ),
                    _PinField(
                      pin,
                      'رمز التطبيق',
                      key: const Key('unlock-pin'),
                      enabled: !busy,
                      onSubmit: submit,
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 9),
                        child: Semantics(
                          liveRegion: true,
                          child: _warmText(c, error!, color: _WarmTone(c).red),
                        ),
                      ),
                    const SizedBox(height: 10),
                    FilledButton(
                      key: const Key('unlock-submit'),
                      onPressed: busy ? null : submit,
                      child: Text(busy ? 'جارٍ التحقق…' : 'فتح التطبيق'),
                    ),
                    if (widget.hasBiometric)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _WarmTone(c).red,
                        ),
                        onPressed: busy ? null : () => submit(bio: true),
                        icon: const Icon(Icons.fingerprint_rounded),
                        label: const Text('الفتح بالبصمة'),
                      ),
                    _ProtectedLogout(signOut: widget.signOut),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
