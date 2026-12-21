import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

class TCordLogoMark extends StatelessWidget {
  const TCordLogoMark({
    super.key,
    this.width = 124,
    this.height = 90,
    this.markKey,
  });

  final double width;
  final double height;
  final Key? markKey;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        key: markKey ?? const ValueKey<String>('tcord-brand-mark'),
        painter: const _TCordLogoMarkPainter(),
      ),
    );
  }
}

class TCordLogoPaths {
  static final t = Path()
    ..moveTo(60, 40)
    ..lineTo(190, 40)
    ..lineTo(167, 66)
    ..lineTo(139, 66)
    ..lineTo(139, 108)
    ..lineTo(106, 145)
    ..lineTo(106, 66)
    ..lineTo(60, 66)
    ..close();

  static final c = Path()
    ..moveTo(281, 50)
    ..cubicTo(268, 41, 255, 37, 239, 37)
    ..cubicTo(198, 37, 168, 65, 168, 103)
    ..cubicTo(168, 141, 197, 170, 239, 170)
    ..cubicTo(257, 170, 274, 163, 289, 151)
    ..lineTo(267, 130)
    ..cubicTo(258, 138, 249, 143, 238, 143)
    ..cubicTo(216, 143, 198, 126, 198, 103)
    ..cubicTo(198, 81, 215, 64, 238, 64)
    ..cubicTo(249, 64, 258, 68, 267, 76)
    ..close();

  static Path createOrbit() {
    const center = Offset(160, 110);
    const angle = -0.48;
    final cosine = math.cos(angle);
    final sine = math.sin(angle);
    final ellipse = Path()
      ..addOval(Rect.fromCenter(center: center, width: 300, height: 76));
    return ellipse.transform(
      Float64List.fromList([
        cosine,
        sine,
        0,
        0,
        -sine,
        cosine,
        0,
        0,
        0,
        0,
        1,
        0,
        center.dx - cosine * center.dx + sine * center.dy,
        center.dy - sine * center.dx - cosine * center.dy,
        0,
        1,
      ]),
    );
  }
}

class _TCordLogoMarkPainter extends CustomPainter {
  const _TCordLogoMarkPainter();

  static const _silver = Color(0xFFF4F6FF);
  static const _violet = Color(0xFF7457FF);
  static const _blue = Color(0xFF287BFF);
  static const _cyan = Color(0xFF36D6E8);
  static const _orbit = Color(0xFF72E4FF);
  static const _designSize = Size(320, 220);

  static final _orbitPath = TCordLogoPaths.createOrbit();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      size.width / _designSize.width,
      size.height / _designSize.height,
    );
    canvas
      ..save()
      ..translate(
        (size.width - _designSize.width * scale) / 2,
        (size.height - _designSize.height * scale) / 2,
      )
      ..scale(scale);

    final orbitPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = _orbit.withValues(alpha: 0.75);
    final orbitGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = _orbit.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas
      ..drawPath(_orbitPath, orbitGlow)
      ..drawPath(_orbitPath, orbitPaint)
      ..drawPath(
        TCordLogoPaths.c,
        Paint()
          ..style = PaintingStyle.fill
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_violet, _blue, _cyan],
          ).createShader(const Rect.fromLTWH(165, 34, 130, 140)),
      )
      ..drawPath(
        TCordLogoPaths.t,
        Paint()
          ..style = PaintingStyle.fill
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_silver, Color(0xFFB7C2D8), Colors.white],
          ).createShader(const Rect.fromLTWH(58, 38, 136, 110)),
      );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TCordLogoMarkPainter oldDelegate) => false;
}
