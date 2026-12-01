import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ProfileCover extends StatelessWidget {
  const ProfileCover({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      child: SizedBox(
        height: 128,
        width: double.infinity,
        child: CustomPaint(painter: _CoverPainter()),
      ),
    ),
  );
}

class _CoverPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF263E50), Color(0xFF152432)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.6, 0.3),
          radius: 0.85,
          colors: [Color(0x554F3A24), Color(0x004F3A24)],
        ).createShader(rect),
    );
    final center = Offset(size.width * 0.76, 82);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 34),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = AppTheme.amber.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(20, 100),
      Offset(size.width - 20, 100),
      Paint()
        ..color = const Color(0xFFBCCAD7)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
