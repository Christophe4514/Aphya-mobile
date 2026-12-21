import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_theme.dart';

/// Logo APHYA : cœur traversé d'un pouls + mot « APHYA ».
/// Même dessin que l'icône de l'application.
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
          HeartPulse(
            size: size * 1.05,
            color: color,
            line: light ? AppColors.primary : Colors.white,
          ),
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

/// Icône de l'application : carré arrondi bleu, cœur blanc et pouls.
class AphyaAppIcon extends StatelessWidget {
  const AphyaAppIcon({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.24),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.primary, AppColors.navy],
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.navy.withValues(alpha: 0.28),
          blurRadius: size * 0.3,
          offset: Offset(0, size * 0.1),
        ),
      ],
    ),
    child: HeartPulse(
      size: size * 0.6,
      color: Colors.white,
      line: AppColors.primary,
    ),
  );
}

/// Cœur traversé d'un tracé de pouls.
class HeartPulse extends StatelessWidget {
  const HeartPulse({
    super.key,
    required this.size,
    required this.color,
    required this.line,
    this.progress = 1,
  });

  final double size;
  final Color color;
  final Color line;

  /// Part du pouls déjà tracée (0 à 1), pour l'animation.
  final double progress;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _HeartPulsePainter(color, line, progress),
  );
}

class _HeartPulsePainter extends CustomPainter {
  _HeartPulsePainter(this.color, this.line, this.progress);

  final Color color;
  final Color line;
  final double progress;

  /// Courbe du cœur (x = 16 sin³t, y = 13 cos t − 5 cos 2t − 2 cos 3t − cos 4t).
  static Path heart(Size s) {
    final scale = s.width / 34;
    final cx = s.width / 2, cy = s.height / 2 + s.width * 0.02;
    final path = Path();
    for (var i = 0; i <= 120; i++) {
      final t = 2 * math.pi * i / 120;
      final x = 16 * math.pow(math.sin(t), 3);
      final y =
          13 * math.cos(t) -
          5 * math.cos(2 * t) -
          2 * math.cos(3 * t) -
          math.cos(4 * t);
      final p = Offset(cx + x * scale, cy - y * scale);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  static Path pulse(Size s) {
    final w = s.width, cx = w / 2, cy = s.height / 2 - w * 0.02;
    const pts = [
      (-0.36, 0.0),
      (-0.14, 0.0),
      (-0.06, -0.16),
      (0.04, 0.16),
      (0.12, -0.04),
      (0.36, -0.04),
    ];
    final path = Path()..moveTo(cx + pts[0].$1 * w, cy + pts[0].$2 * w);
    for (final (x, y) in pts.skip(1)) {
      path.lineTo(cx + x * w, cy + y * w);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawPath(
      heart(s),
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
    if (progress <= 0) return;
    var path = pulse(s);
    if (progress < 1) {
      final metric = path.computeMetrics().first;
      path = metric.extractPath(0, metric.length * progress);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width * 0.075
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_HeartPulsePainter old) =>
      old.color != color || old.line != line || old.progress != progress;
}

/// Logo animé : le cœur bat deux fois et le pouls se trace.
/// À utiliser partout où l'on attend le serveur.
class AphyaLoader extends StatefulWidget {
  const AphyaLoader({
    super.key,
    this.size = 44,
    this.light = false,
    this.label,
  });

  final double size;

  /// Cœur blanc pour un fond bleu.
  final bool light;

  /// Texte facultatif sous le cœur.
  final String? label;

  @override
  State<AphyaLoader> createState() => _AphyaLoaderState();
}

class _AphyaLoaderState extends State<AphyaLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  // Battement « lub-dub » puis repos.
  static final _beat = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.14,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 10,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.14,
        end: 0.98,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 10,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.98,
        end: 1.08,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 8,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.08,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 14,
    ),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 58),
  ]);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.light ? Colors.white : AppColors.primary;
    final line = widget.light ? AppColors.navy : Colors.white;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: widget.label ?? 'Chargement',
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = reduce ? 1.0 : _c.value;
              // Le pouls se trace pendant les 55 premiers % puis reste visible.
              final progress = Curves.easeInOut.transform(
                (t / 0.55).clamp(0, 1),
              );
              return Transform.scale(
                scale: reduce ? 1 : _beat.transform(t),
                child: HeartPulse(
                  size: widget.size,
                  color: color,
                  line: line,
                  progress: progress,
                ),
              );
            },
          ),
          if (widget.label != null) ...[
            SizedBox(height: widget.size * 0.35),
            Text(
              widget.label!,
              style: TextStyle(
                color: widget.light
                    ? Colors.white.withValues(alpha: 0.85)
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Écran de démarrage : fond bleu APHYA, cœur animé, nom et devise.
/// Prend le relais de l'écran natif (même fond, même cœur) sans saut visuel.
class AphyaSplash extends StatelessWidget {
  const AphyaSplash({super.key});

  @override
  Widget build(BuildContext context) => const Material(
    type: MaterialType.transparency,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.navy],
        ),
      ),
      child: SizedBox.expand(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AphyaLoader(size: 84, light: true),
            SizedBox(height: 22),
            Text(
              'APHYA',
              style: TextStyle(
                fontFamily: AppTheme.titleFont,
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Sauver du temps, sauver des vies',
              style: TextStyle(color: Color(0xD9FFFFFF), fontSize: 14.5),
            ),
          ],
        ),
      ),
    ),
  );
}
