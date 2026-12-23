import 'package:flutter/material.dart';

const burgundy = Color(0xffa11a2e);
const burgundyLight = Color(0xffe8899a);
const headerGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xff6b0f1f), Color(0xff7a1022), burgundy],
);

Color inkMuted(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xffb4a9a6)
        : const Color(0xff6b6462);
Color redInk(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? burgundyLight
        : const Color(0xff7a1022);
Color redWash(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xff2a171b)
        : const Color(0xfffbf1f2);
Color teal(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xff5fc4c4)
        : const Color(0xff1f7a7a);
Color tealBg(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xff123232)
        : const Color(0xffe2f1f1);
Color indigo(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xff9fa9e8)
        : const Color(0xff3f4c9a);
Color indigoBg(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xff1f2340)
        : const Color(0xffe8eaf6);
Color gold(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xffe3b24a)
        : const Color(0xff9a6b00);
Color goldBg(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xff33270e)
        : const Color(0xfffbf1d4);
Color good(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xff6fcb9a)
        : const Color(0xff1b6b45);
Color goodBg(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xff143021)
        : const Color(0xffe5f1ea);
Color caution(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xffe5b454)
        : const Color(0xff8a5700);
Color cautionBg(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark
        ? const Color(0xff33270e)
        : const Color(0xfff9efd8);

ThemeData schoolTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  const white = Colors.white;
  Color pair(int l, int d) => Color(dark ? d : l);
  final paper = pair(0xfffff8ee, 0xff1b131a),
      canvas = pair(0xfff5eade, 0xff110c12),
      wash = pair(0xfff0ded5, 0xff2a1c27);
  final ink = pair(0xff40202a, 0xffffecde),
      secondary = pair(0xff684252, 0xffcab4bc);
  final color = ColorScheme.fromSeed(
    seedColor: burgundy,
    brightness: brightness,
  ).copyWith(
    primary: burgundy,
    onPrimary: white,
    primaryContainer: pair(0xfff6e3e6, 0xff3d1c22),
    onPrimaryContainer: pair(0xff7a1022, 0xffe8899a),
    secondary: ink,
    onSecondary: canvas,
    secondaryContainer: wash,
    onSecondaryContainer: ink,
    surface: paper,
    surfaceContainer: wash,
    surfaceContainerHigh: paper,
    onSurface: ink,
    onSurfaceVariant: secondary,
    outline: pair(0xffaa808a, 0xff846977),
    outlineVariant: pair(0xffd9bbb8, 0xff51414d),
    error: pair(0xff7a1022, 0xffe8899a),
    onError: white,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: color,
    fontFamily: 'PlexArabic',
    scaffoldBackgroundColor: canvas,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
  TextStyle s(double size, double line, FontWeight weight) =>
      TextStyle(fontSize: size, height: line / size, fontWeight: weight);
  return base.copyWith(
    textTheme: base.textTheme
        .copyWith(
          displaySmall: s(28, 38, FontWeight.w700),
          headlineMedium: s(24, 34, FontWeight.w700),
          headlineSmall: s(20, 30, FontWeight.w700),
          titleLarge: s(18, 28, FontWeight.w700),
          titleMedium: s(16, 26, FontWeight.w600),
          titleSmall: s(14, 22, FontWeight.w600),
          bodyLarge: s(16, 26, FontWeight.w400),
          bodyMedium: s(14, 23, FontWeight.w400),
          bodySmall: s(12, 19, FontWeight.w400),
          labelLarge: s(14, 20, FontWeight.w500),
          labelMedium: s(12, 18, FontWeight.w500),
          labelSmall: s(12, 16, FontWeight.w500),
        )
        .apply(fontFamily: 'PlexArabic', bodyColor: ink, displayColor: ink),
    dividerTheme: DividerThemeData(
      color: color.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: canvas,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      toolbarHeight: 58,
      titleSpacing: 16,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: paper,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color.outline),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: color.onPrimaryContainer),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}

class Mark extends StatelessWidget {
  const Mark({
    super.key,
    this.size = 40,
    this.plain = false,
    this.ink = Colors.white,
  });
  final double size;
  final bool plain;
  final Color ink;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: plain ? Colors.transparent : burgundy,
      borderRadius: BorderRadius.circular(9),
    ),
    child: SizedBox.square(
      dimension: size,
      child: Padding(
        padding: EdgeInsets.all(plain ? 0 : size * .20),
        child: CustomPaint(painter: _MarkPainter(ink)),
      ),
    ),
  );
}

// The original Android vector path, scaled without changing the school's mark.
class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.ink);
  final Color ink;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 824, size.height / 840);
    canvas.translate(-100, -65);
    final p =
        Path()
          ..moveTo(512, 95)
          ..quadraticBezierTo(522, 165, 598, 180)
          ..quadraticBezierTo(522, 195, 512, 265)
          ..quadraticBezierTo(502, 195, 425, 180)
          ..quadraticBezierTo(502, 165, 512, 95)
          ..close()
          ..moveTo(464, 322)
          ..lineTo(512, 277)
          ..lineTo(560, 322)
          ..lineTo(560, 840)
          ..lineTo(512, 877)
          ..lineTo(464, 840)
          ..close()
          ..moveTo(198, 505)
          ..lineTo(432, 627)
          ..lineTo(450, 838)
          ..lineTo(146, 737)
          ..close()
          ..moveTo(150, 765)
          ..lineTo(475, 858)
          ..lineTo(137, 814)
          ..close()
          ..moveTo(826, 505)
          ..lineTo(592, 627)
          ..lineTo(574, 838)
          ..lineTo(878, 737)
          ..close()
          ..moveTo(874, 765)
          ..lineTo(549, 858)
          ..lineTo(887, 814)
          ..close();
    canvas.drawPath(p, Paint()..color = ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.ink != ink;
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Material(
      color: c.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class Section extends StatelessWidget {
  const Section(this.title, {super.key, this.note});
  final String title;
  final String? note;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (note != null)
          Text(
            note!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    ),
  );
}

class EmptyBlock extends StatelessWidget {
  const EmptyBlock(
    this.title,
    this.detail, {
    super.key,
    this.icon = Icons.info_outline,
  });
  final String title, detail;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Panel(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 3),
              Text(detail),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget ltr(String text, {TextStyle? style}) => Text(
  text,
  style: style,
  textDirection: TextDirection.ltr,
  textAlign: TextAlign.start,
);
Duration motion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
Widget pageList(List<Widget> items, {Key? key}) => ListView(
  key: key,
  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
  children: items,
);
