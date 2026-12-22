import 'package:flutter/material.dart';

/// A small decorative Christmas Santa hat - pure CustomPaint, no image
/// asset needed, so it scales cleanly with [size] and tints to any
/// background. Meant to be perched over the corner of something else
/// (e.g. the match screen's center logo button), tilted by the caller.
class SantaHatWidget extends StatelessWidget {
  final double size;

  const SantaHatWidget({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SantaHatPainter()),
    );
  }
}

class _SantaHatPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPaint = Paint()..color = const Color(0xFFD1413A);
    final bodyShadePaint = Paint()..color = const Color(0xFFB02E28);
    final trimPaint = Paint()..color = Colors.white;

    // Cone body: rises from the fur trim on the left, swoops up and over,
    // then droops down to the right where the pom-pom hangs.
    final body = Path()
      ..moveTo(w * 0.04, h * 0.60)
      ..quadraticBezierTo(w * 0.02, h * 0.16, w * 0.46, h * 0.04)
      ..quadraticBezierTo(w * 0.98, -h * 0.06, w * 0.90, h * 0.40)
      ..quadraticBezierTo(w * 0.86, h * 0.58, w * 0.95, h * 0.58)
      ..quadraticBezierTo(w * 0.74, h * 0.74, w * 0.56, h * 0.58)
      ..quadraticBezierTo(w * 0.32, h * 0.40, w * 0.04, h * 0.60)
      ..close();
    canvas.drawPath(body, bodyPaint);

    // A soft shade along the droop, so the cone doesn't read totally flat.
    final shade = Path()
      ..moveTo(w * 0.56, h * 0.58)
      ..quadraticBezierTo(w * 0.70, h * 0.50, w * 0.80, h * 0.34)
      ..quadraticBezierTo(w * 0.86, h * 0.50, w * 0.74, h * 0.66)
      ..close();
    canvas.drawPath(shade, bodyShadePaint);

    // Fur trim band along the bottom edge.
    final trimRect = Rect.fromLTWH(-w * 0.02, h * 0.54, w * 1.04, h * 0.22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(trimRect, Radius.circular(h * 0.11)),
      trimPaint,
    );

    // Pom-pom at the drooping tip.
    canvas.drawCircle(Offset(w * 0.93, h * 0.42), w * 0.115, trimPaint);
  }

  @override
  bool shouldRepaint(covariant _SantaHatPainter oldDelegate) => false;
}
