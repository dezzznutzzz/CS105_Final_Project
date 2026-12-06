import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Original, lightweight wellness artwork drawn with Flutter primitives.
class WellnessIllustration extends StatelessWidget {
  const WellnessIllustration({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: compact ? 130 : 176,
      height: compact ? 102 : 134,
      child: CustomPaint(
        painter: _WellnessIllustrationPainter(accent: colors.primary),
        child: Center(
          child: Icon(
            Icons.self_improvement_rounded,
            size: compact ? 50 : 66,
            color: colors.onSurface,
          ),
        ),
      ),
    );
  }
}

class _WellnessIllustrationPainter extends CustomPainter {
  const _WellnessIllustrationPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final center = Offset(size.width * .5, size.height * .62);
    final base = math.min(size.width, size.height);

    paint.color = Colors.white.withValues(alpha: .42);
    canvas.drawCircle(center, base * .41, paint);

    paint.color = AppColors.secondary.withValues(alpha: .72);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .5, size.height * .88),
        width: size.width * .72,
        height: size.height * .20,
      ),
      paint,
    );

    paint.color = Colors.white.withValues(alpha: .82);
    canvas.drawCircle(
      Offset(size.width * .19, size.height * .27),
      base * .055,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * .82, size.height * .18),
      base * .04,
      paint,
    );

    paint
      ..color = accent.withValues(alpha: .45)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final arcRect = Rect.fromCircle(center: center, radius: base * .47);
    canvas.drawArc(arcRect, math.pi * 1.05, math.pi * .86, false, paint);
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width * .84, size.height * .66),
      base * .045,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * .14, size.height * .62),
      base * .032,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
