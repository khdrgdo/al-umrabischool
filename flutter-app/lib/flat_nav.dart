import 'dart:math' as math;
import 'package:flutter/material.dart';

const portalTabDuration = Duration(milliseconds: 670);

double _bound(double x) => x.clamp(0.0, 1.0).toDouble();
double _smooth(double x) {
  final p = _bound(x);
  return p * p * (3 - 2 * p);
}

double _out(double x) => 1 - math.pow(1 - _bound(x), 3).toDouble();
double _pop(double x) {
  final p = _bound(x);
  return p == 1
      ? 1
      : 1 - math.exp(-6 * p) * (math.cos(8 * p) + .4 * math.sin(8 * p));
}

/// Samples the approved flat-pill motion. Logical index 0 is Home in RTL.
/// No rendered object moves between slots: the bars are stationary and local
/// outgoing/incoming discs animate around their own icon centers.
({double fill, double raise, double twist, double scale}) flatNavFrame(
  int from,
  int to,
  int i,
  double t, {
  required bool rtl,
}) {
  t = _bound(t);
  if (from == to) {
    return i == to
        ? (fill: 1, raise: 1, twist: 0, scale: 1)
        : (fill: 0, raise: 0, twist: 0, scale: .28);
  }
  double d = 0, l = 0, w = 0;
  if (i == from) {
    d = 1 - _smooth(t / .38);
    l = 1 - _out(t / .56);
    w = 6 * math.sin(math.pi * _bound(t / .62));
  } else if (i == to) {
    d = _pop((t - .32) / .62);
    l = _pop((t - .25) / .70).clamp(0.0, 1.11).toDouble();
    w =
        15 *
        math.sin(math.pi * _bound((t - .22) / .61)) *
        ((rtl ? to > from : to < from) ? -1 : 1);
  }
  return (
    fill: _bound(d),
    raise: l,
    twist: w * math.pi / 180,
    scale: .28 + .72 * d,
  );
}

/// Match the title/body fade and offset envelope of the review video.
({double opacity, Offset offset}) flatTabPageFrame(
  double progress, {
  required bool incoming,
  required double side,
}) {
  final p = _smooth((progress - .17) / .79);
  final k = incoming ? 1 - p : p;
  final opacity = incoming ? _smooth((p - .38) / .62) : 1 - _smooth(p / .61);
  return (
    opacity: opacity,
    offset: Offset(side * (incoming ? 9 : 8) * k, (incoming ? 4 : 3) * k),
  );
}

class PortalGlyph extends StatelessWidget {
  const PortalGlyph(
    this.icon, {
    super.key,
    this.size = 19,
    this.color = const Color(0xffdac9ce),
  });
  final IconData icon;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) =>
      _contains(icon)
          ? CustomPaint(
            size: Size.square(size),
            painter: _GlyphPainter(icon, color),
          )
          : Icon(icon, size: size, color: color);
  static bool _contains(IconData i) => const [
    Icons.home_outlined,
    Icons.bar_chart_rounded,
    Icons.event_available_outlined,
    Icons.calendar_month_outlined,
    Icons.event_note_outlined,
    Icons.event_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.more_horiz_rounded,
    Icons.campaign_outlined,
    Icons.chevron_left,
    Icons.chevron_right,
    Icons.keyboard_arrow_down_rounded,
    Icons.arrow_back_ios_new_rounded,
    Icons.person_outline_rounded,
    Icons.photo_camera_outlined,
    Icons.lock_outline,
  ].contains(i);
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.icon, this.color);
  final IconData icon;
  final Color color;
  @override
  void paint(Canvas g, Size size) {
    g.save();
    g.scale(size.width / 24, size.height / 24);
    final p =
        Paint()
          ..color = color
          ..strokeWidth = 1.55
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
    final solid = Paint()..color = color;
    void rect(double l, double t, double w, double h, double r) => g.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r)),
      p,
    );
    void line(double a, double b, double c, double d) =>
        g.drawLine(Offset(a, b), Offset(c, d), p);
    void draw(Path path) => g.drawPath(path, p);
    if (icon == Icons.home_outlined) {
      draw(
        Path()
          ..moveTo(3.25, 10.3)
          ..lineTo(10.65, 4)
          ..quadraticBezierTo(12, 2.9, 13.35, 4)
          ..lineTo(20.75, 10.3)
          ..moveTo(18.65, 8.8)
          ..lineTo(18.65, 18.4)
          ..quadraticBezierTo(18.65, 20.25, 16.9, 20.25)
          ..lineTo(14.2, 20.25)
          ..lineTo(14.2, 15.0)
          ..quadraticBezierTo(14.2, 14.1, 13.3, 14.1)
          ..lineTo(10.7, 14.1)
          ..quadraticBezierTo(9.8, 14.1, 9.8, 15)
          ..lineTo(9.8, 20.25)
          ..lineTo(7.1, 20.25)
          ..quadraticBezierTo(5.35, 20.25, 5.35, 18.4)
          ..lineTo(5.35, 8.8),
      );
    } else if (icon == Icons.bar_chart_rounded) {
      rect(3.5, 3.5, 17, 17, 4.25);
      line(8, 15.5, 8, 12.5);
      line(12, 15.5, 12, 9.5);
      line(16, 15.5, 16, 7.9);
    } else if (icon == Icons.account_balance_wallet_outlined) {
      rect(3.25, 5.5, 17.5, 13, 3.25);
      line(3.5, 10, 20.5, 10);
      line(7.5, 15, 11, 15);
    } else if (icon == Icons.more_horiz_rounded) {
      g.drawCircle(const Offset(12, 12), 8.3, p);
      for (final x in [8.3, 12.0, 15.7]) {
        g.drawCircle(Offset(x, 12), .91, solid);
      }
    } else if (icon == Icons.campaign_outlined) {
      draw(
        Path()
          ..moveTo(15.8, 6)
          ..lineTo(15.8, 18.4)
          ..quadraticBezierTo(15.8, 19.55, 14.7, 19.05)
          ..lineTo(6.95, 15.05)
          ..lineTo(5.3, 15.05)
          ..quadraticBezierTo(3, 15.05, 3, 12.75)
          ..lineTo(3, 11.55)
          ..quadraticBezierTo(3, 9.25, 5.3, 9.25)
          ..lineTo(6.95, 9.25)
          ..lineTo(14.7, 5.3)
          ..quadraticBezierTo(15.8, 4.8, 15.8, 6)
          ..close()
          ..moveTo(7.15, 9.5)
          ..lineTo(7.15, 14.7)
          ..moveTo(8.1, 15.6)
          ..lineTo(9.05, 19)
          ..quadraticBezierTo(9.45, 20.17, 10.6, 20.17)
          ..lineTo(11.35, 20.17),
      );
      line(18.8, 9.1, 20.6, 7.75);
      line(19.2, 12.3, 21.35, 12.3);
      line(18.8, 15.5, 20.6, 16.85);
    } else if (icon == Icons.person_outline_rounded) {
      g.drawCircle(const Offset(12, 7.4), 3.35, p);
      draw(
        Path()
          ..moveTo(4.4, 20)
          ..lineTo(4.4, 19.2)
          ..cubicTo(4.4, 12.25, 19.6, 12.25, 19.6, 19.2)
          ..lineTo(19.6, 20)
          ..close(),
      );
    } else if (icon == Icons.lock_outline) {
      rect(5, 10, 14, 11, 2.65);
      draw(
        Path()
          ..moveTo(8, 10)
          ..lineTo(8, 7)
          ..cubicTo(8, 2, 16, 2, 16, 7)
          ..lineTo(16, 10),
      );
      line(12, 14, 12, 17);
    } else if (icon == Icons.photo_camera_outlined) {
      draw(
        Path()
          ..moveTo(5, 6)
          ..lineTo(8, 6)
          ..lineTo(9.5, 4)
          ..lineTo(14.5, 4)
          ..lineTo(16, 6)
          ..lineTo(19, 6)
          ..quadraticBezierTo(21, 6, 21, 8)
          ..lineTo(21, 18)
          ..quadraticBezierTo(21, 20, 19, 20)
          ..lineTo(5, 20)
          ..quadraticBezierTo(3, 20, 3, 18)
          ..lineTo(3, 8)
          ..quadraticBezierTo(3, 6, 5, 6)
          ..close(),
      );
      g.drawCircle(const Offset(12, 12.75), 3.4, p);
    } else if (icon == Icons.keyboard_arrow_down_rounded) {
      draw(
        Path()
          ..moveTo(6.8, 9.7)
          ..lineTo(11.4, 14.3)
          ..quadraticBezierTo(12, 14.85, 12.6, 14.3)
          ..lineTo(17.2, 9.7),
      );
    } else if (icon == Icons.chevron_left ||
        icon == Icons.chevron_right ||
        icon == Icons.arrow_back_ios_new_rounded) {
      final mirror = icon == Icons.chevron_right;
      if (mirror) {
        g.translate(24, 0);
        g.scale(-1, 1);
      }
      draw(
        Path()
          ..moveTo(14.35, 6.75)
          ..lineTo(9.7, 11.4)
          ..quadraticBezierTo(9.15, 12, 9.7, 12.6)
          ..lineTo(14.35, 17.25),
      );
    } else {
      rect(3.5, 5.25, 17, 15.25, 3);
      line(7.75, 3.5, 7.75, 7.3);
      line(16.25, 3.5, 16.25, 7.3);
      line(3.75, 9.85, 20.25, 9.85);
      if (icon == Icons.event_available_outlined) {
        draw(
          Path()
            ..moveTo(9, 15.05)
            ..lineTo(10.95, 17)
            ..lineTo(15, 12.95),
        );
      } else {
        for (final x in [8.0, 12.0, 16.0]) {
          g.drawCircle(Offset(x, 13), .91, solid);
        }
        for (final x in [8.0, 12.0]) {
          g.drawCircle(Offset(x, 16.9), .91, solid);
        }
      }
    }
    g.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      icon != old.icon || color != old.color;
}

class FloatingPortalNav extends StatefulWidget {
  const FloatingPortalNav(
    this.tab,
    this.onTap,
    this.onHold, {
    super.key,
    this.moreUnread = 0,
  });
  final int moreUnread;
  final int tab;
  final ValueChanged<int> onTap;
  final VoidCallback onHold;
  static const names = ['الرئيسية', 'النتائج', 'الحضور', 'الرسوم', 'المزيد'];
  static const icons = [
    Icons.home_outlined,
    Icons.bar_chart_rounded,
    Icons.calendar_month_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.more_horiz_rounded,
  ];
  @override
  State<FloatingPortalNav> createState() => _FloatingPortalNavState();
}

class _FloatingPortalNavState extends State<FloatingPortalNav>
    with SingleTickerProviderStateMixin {
  late int from = widget.tab;
  late final AnimationController anim = AnimationController(
    vsync: this,
    duration: portalTabDuration,
    value: 1,
  );
  @override
  void didUpdateWidget(covariant FloatingPortalNav old) {
    super.didUpdateWidget(old);
    if (old.tab != widget.tab) {
      from = old.tab;
      if (MediaQuery.disableAnimationsOf(context)) {
        anim.value = 1;
      } else {
        anim.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final rtl = Directionality.of(c) == TextDirection.rtl;
    final dark = Theme.of(c).brightness == Brightness.dark;
    final activeInk = dark ? const Color(0xfffff0e9) : const Color(0xff5e1830);
    final quietInk = dark ? const Color(0xffcbb8c0) : const Color(0xff674653);
    final large = (MediaQuery.textScalerOf(c).scale(10.5) - 10.5).clamp(
      0.0,
      12.0,
    );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 15),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 9, 18, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SizedBox(
              height: 58 + large,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    key: const Key('flat-floating-pill'),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(29),
                      border: Border.all(
                        color:
                            dark
                                ? const Color(0x66a97c91)
                                : const Color(0xffd0a9ab),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors:
                            dark
                                ? const [Color(0xff281924), Color(0xff1a1018)]
                                : const [Color(0xfffcf0e4), Color(0xfff3e1d6)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              dark
                                  ? const Color(0x66080408)
                                  : const Color(0x22542236),
                          blurRadius: 12,
                          offset: Offset(0, 7),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        for (final (i, name) in FloatingPortalNav.names.indexed)
                          Expanded(
                            child: Semantics(
                              button: true,
                              label: name,
                              selected: i == widget.tab,
                              child: Material(
                                type: MaterialType.transparency,
                                child: InkWell(
                                  key: ValueKey('tab-$i'),
                                  borderRadius: BorderRadius.circular(22),
                                  onTap: () => widget.onTap(i),
                                  onLongPress: i == 0 ? widget.onHold : null,
                                  child: ExcludeSemantics(
                                    child: AnimatedBuilder(
                                      animation: anim,
                                      builder: (c, _) {
                                        final t =
                                            MediaQuery.disableAnimationsOf(c)
                                                ? 1.0
                                                : anim.value;
                                        final state = flatNavFrame(
                                          from,
                                          widget.tab,
                                          i,
                                          t,
                                          rtl: rtl,
                                        );
                                        final selected =
                                            (t > .54 ? widget.tab : from) == i;
                                        return Stack(
                                          clipBehavior: Clip.none,
                                          fit: StackFit.expand,
                                          children: [
                                            Positioned(
                                              top: 1 - 14 * state.raise,
                                              left: 0,
                                              right: 0,
                                              child: Center(
                                                child: SizedBox(
                                                  width: 37,
                                                  height: 37,
                                                  child: Stack(
                                                    alignment: Alignment.center,
                                                    children: [
                                                      if (state.fill > 0)
                                                        Opacity(
                                                          opacity: state.fill,
                                                          child: Transform.scale(
                                                            scale: state.scale,
                                                            child: Container(
                                                              key: ValueKey(
                                                                'flat-disc-$i',
                                                              ),
                                                              width: 37,
                                                              height: 37,
                                                              decoration: BoxDecoration(
                                                                shape:
                                                                    BoxShape
                                                                        .circle,
                                                                border: Border.all(
                                                                  color: const Color(
                                                                    0x5ec95369,
                                                                  ),
                                                                ),
                                                                gradient: const LinearGradient(
                                                                  begin:
                                                                      Alignment
                                                                          .topCenter,
                                                                  end:
                                                                      Alignment
                                                                          .bottomCenter,
                                                                  colors: [
                                                                    Color(
                                                                      0xff982342,
                                                                    ),
                                                                    Color(
                                                                      0xff720c2a,
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      Transform.rotate(
                                                        angle: state.twist,
                                                        child: PortalGlyph(
                                                          FloatingPortalNav
                                                              .icons[i],
                                                          key: ValueKey(
                                                            'flat-icon-$i',
                                                          ),
                                                          color:
                                                              state.fill > .35
                                                                  ? const Color(
                                                                    0xfffff0e9,
                                                                  )
                                                                  : quietInk,
                                                        ),
                                                      ),
                                                      if (i == 4 &&
                                                          widget.moreUnread > 0)
                                                        PositionedDirectional(
                                                          end: 0,
                                                          top: 2,
                                                          child: Semantics(
                                                            key: const Key(
                                                              'more-unread-indicator',
                                                            ),
                                                            label:
                                                                '${widget.moreUnread} إعلان غير مقروء',
                                                            child: DecoratedBox(
                                                              decoration: BoxDecoration(
                                                                shape:
                                                                    BoxShape
                                                                        .circle,
                                                                color:
                                                                    dark
                                                                        ? const Color(
                                                                          0xffffbac8,
                                                                        )
                                                                        : const Color(
                                                                          0xff912841,
                                                                        ),
                                                              ),
                                                              child:
                                                                  const SizedBox.square(
                                                                    dimension:
                                                                        7,
                                                                  ),
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              bottom: 5,
                                              left: 0,
                                              right: 0,
                                              child: Text(
                                                name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight:
                                                      selected
                                                          ? FontWeight.w600
                                                          : FontWeight.w500,
                                                  color:
                                                      selected
                                                          ? activeInk
                                                          : quietInk,
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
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
