import 'package:flutter/material.dart';
import 'dart:math' as math;

/// خلفية زهور ساكورا ناعمة لقسم العروسة - تصميم أصلي مرسوم بالكود
class BridePatternBackground extends StatelessWidget {
  final Widget child;
  const BridePatternBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF1F5), Color(0xFFFDF7FA)],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(painter: _BlossomPainter()),
        ),
        child,
      ],
    );
  }
}

class _BlossomPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final petalPaint = Paint()..color = const Color(0xFFF7B8CC).withOpacity(0.35);
    final branchPaint = Paint()
      ..color = const Color(0xFFD98CA6).withOpacity(0.25)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final rnd = math.Random(7); // seed ثابت عشان الشكل يفضل مستقر
    final blossomCenters = <Offset>[];
    for (int i = 0; i < 14; i++) {
      final dx = rnd.nextDouble() * size.width;
      final dy = rnd.nextDouble() * size.height;
      blossomCenters.add(Offset(dx, dy));
    }

    for (final center in blossomCenters) {
      _drawBlossom(canvas, center, 7 + rnd.nextDouble() * 5, petalPaint);
    }

    // فرع رفيع بسيط أعلى الشاشة كزخرفة
    final path = Path()
      ..moveTo(-10, 30)
      ..quadraticBezierTo(size.width * 0.3, 10, size.width * 0.6, 40)
      ..quadraticBezierTo(size.width * 0.8, 60, size.width + 10, 20);
    canvas.drawPath(path, branchPaint);
  }

  void _drawBlossom(Canvas canvas, Offset center, double radius, Paint paint) {
    for (int i = 0; i < 5; i++) {
      final angle = (i * 72) * math.pi / 180;
      final petalCenter = Offset(
        center.dx + radius * 0.7 * math.cos(angle),
        center.dy + radius * 0.7 * math.sin(angle),
      );
      canvas.drawCircle(petalCenter, radius * 0.55, paint);
    }
    canvas.drawCircle(
      center,
      radius * 0.35,
      Paint()..color = const Color(0xFFF4A6C1).withOpacity(0.45),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// خلفية بخطوط بدلة أنيقة (pinstripe) لقسم العريس - تصميم أصلي مرسوم بالكود
class GroomPatternBackground extends StatelessWidget {
  final Widget child;
  const GroomPatternBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1F2430), Color(0xFF2B3245)],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(painter: _PinstripePainter()),
        ),
        child,
      ],
    );
  }
}

class _PinstripePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..strokeWidth = 1.2;

    const gap = 26.0;
    for (double x = -size.height; x < size.width; x += gap) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        linePaint,
      );
    }

    // شكل ربطة عنق بسيطة كزخرفة في الركن، برسم هندسي بسيط بدل صورة
    final tiePaint = Paint()..color = const Color(0xFFB08D57).withOpacity(0.18);
    final tiePath = Path()
      ..moveTo(size.width - 60, 20)
      ..lineTo(size.width - 40, 20)
      ..lineTo(size.width - 30, 55)
      ..lineTo(size.width - 50, 75)
      ..lineTo(size.width - 70, 55)
      ..close();
    canvas.drawPath(tiePath, tiePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
