import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const previewPhotoChannel = MethodChannel('sd.alumrabi.parent/photos');

class ChildPortrait extends StatelessWidget {
  const ChildPortrait({super.key, required this.size, this.bytes});
  final double size;
  final Uint8List? bytes;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipOval(
      child:
          bytes == null
              ? const CustomPaint(painter: _LocalAvatar())
              : Image.memory(
                bytes!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder:
                    (_, _, _) => const CustomPaint(painter: _LocalAvatar()),
              ),
    ),
  );
}

class _LocalAvatar extends CustomPainter {
  const _LocalAvatar();
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 64, size.height / 64);
    final area = const Rect.fromLTWH(0, 0, 64, 64);
    c.drawRect(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffdec0ae), Color(0xffac7287)],
        ).createShader(area),
    );
    final shade =
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff644252), Color(0xff382331)],
          ).createShader(area);
    c.drawCircle(const Offset(32, 24), 10, shade);
    c.drawPath(
      Path()
        ..moveTo(12, 64)
        ..lineTo(12, 57)
        ..cubicTo(12, 48, 20, 40, 32, 40)
        ..cubicTo(44, 40, 52, 48, 52, 57)
        ..lineTo(52, 64)
        ..close(),
      shade,
    );
    c.drawCircle(
      const Offset(32, 32),
      31.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .9
        ..color = const Color(0xaaf7d8cb),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_LocalAvatar oldDelegate) => false;
}
