import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_theme.dart';

/// Logo APHYA, comme sur le site : cœur et pouls bleus + mot « APHYA ».
class AphyaLogo extends StatelessWidget {
  const AphyaLogo({super.key, this.size = 32, this.light = false});

  final double size;

  /// Version blanche, pour un fond bleu.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final color = light ? Colors.white : AppColors.primary;
    return Semantics(
      label: 'APHYA',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HeartPulse(size: size * 1.05, color: color, line: light ? AppColors.primary : Colors.white),
          SizedBox(width: size * 0.25),
          Text(
            'APHYA',
            style: TextStyle(
              fontFamily: AppTheme.titleFont,
              color: color,
              fontSize: size * 0.85,
              fontWeight: FontWeight.w800,
              letterSpacing: size * 0.02,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Cœur traversé d'un tracé de pouls, comme l'icône du site.
class HeartPulse extends StatelessWidget {
  const HeartPulse({super.key, required this.size, required this.color, required this.line});

  final double size;
  final Color color;
  final Color line;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.favorite_rounded, color: color, size: size),
            CustomPaint(size: Size(size, size), painter: _PulsePainter(line, size * 0.075)),
          ],
        ),
      );
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.color, this.width);

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final path = Path()
      ..moveTo(w * 0.14, h * 0.50)
      ..lineTo(w * 0.36, h * 0.50)
      ..lineTo(w * 0.44, h * 0.34)
      ..lineTo(w * 0.54, h * 0.66)
      ..lineTo(w * 0.62, h * 0.46)
      ..lineTo(w * 0.86, h * 0.46);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.color != color || old.width != width;
}
