import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../components/aphya_logo.dart';
import '../../components/pressable.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

/// Briques communes des écrans « une question par slide » de l'inscription.

/// Espace insécable avant « ? ! : ; » (typographie française) : le signe
/// ne se retrouve jamais seul en début de ligne.
String frenchSpacing(String text) =>
    text.replaceAllMapped(RegExp(r' ([?!:;»])'), (m) => '\u00A0${m[1]}');

/// Grand titre centré.
class SlideTitle extends StatelessWidget {
  const SlideTitle(this.text, {super.key, this.size = 26});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    frenchSpacing(text),
    textAlign: TextAlign.center,
    style: TextStyle(
      fontFamily: AppTheme.titleFont,
      fontSize: size,
      height: 1.22,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
  );
}

/// Texte d'explication, gris, centré.
class SlideText extends StatelessWidget {
  const SlideText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    frenchSpacing(text),
    textAlign: TextAlign.center,
    style: const TextStyle(
      fontSize: 15.5,
      height: 1.5,
      color: AppColors.textSecondary,
    ),
  );
}

/// Bouton principal arrondi (pilule), en bas de l'écran.
class SlideButton extends StatelessWidget {
  const SlideButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
    this.color = AppColors.primary,
    this.wide = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  final Color color;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final button = AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled || busy ? 1 : 0.45,
      child: SizedBox(
        height: 56,
        width: wide ? double.infinity : null,
        child: FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: color,
            disabledBackgroundColor: color,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 36),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              fontFamily: AppTheme.bodyFont,
            ),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: busy
                ? const AphyaLoader(
                    key: ValueKey('busy'),
                    size: 24,
                    light: true,
                  )
                : Row(
                    key: ValueKey(label),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (icon != null) ...[
                        const SizedBox(width: 8),
                        Icon(icon, size: 20),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
    return Pressable(enabled: enabled, child: button);
  }
}

/// Lien texte sous le bouton (« Je ne sais pas », « Passer »…).
class SlideLink extends StatelessWidget {
  const SlideLink(this.label, {super.key, required this.onTap, this.color});

  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: color ?? AppColors.primary,
      minimumSize: const Size(0, 48),
      textStyle: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        fontFamily: AppTheme.bodyFont,
      ),
    ),
    child: Text(label),
  );
}

/// Mise en page d'une slide : contenu qui défile + zone du bas fixe.
class SlideLayout extends StatelessWidget {
  const SlideLayout({
    super.key,
    required this.children,
    this.bottom = const [],
    this.center = false,
    this.padding = const EdgeInsets.fromLTRB(24, 12, 24, 12),
  });

  final List<Widget> children;
  final List<Widget> bottom;

  /// Contenu centré verticalement (écrans d'information).
  final bool center;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: padding,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, box.maxHeight - padding.vertical),
              ),
              child: Column(
                mainAxisAlignment: center
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
      if (bottom.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: bottom,
          ),
        ),
    ],
  );
}

/// Carte grise d'un choix unique (toucher = choisir).
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.emoji,
    this.leading,
    this.subtitle,
    this.accent = AppColors.primary,
  });

  /// Couleur du choix sélectionné (bleu APHYA, corail pour le cycle).
  final Color accent;
  final String label;
  final String? emoji;
  final Widget? leading;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        selected: selected,
        child: Pressable(
          scale: 0.98,
          child: Material(
            color: selected
                ? accent.withValues(alpha: 0.08)
                : const Color(0xFFF2F3F5),
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: selected ? accent : Colors.transparent,
                    width: 1.6,
                  ),
                ),
                child: Row(
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: 14),
                    ],
                    if (emoji != null && emoji!.isNotEmpty) ...[
                      Text(emoji!, style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 16.5,
                              height: 1.35,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? (accent == AppColors.primary
                                        ? AppColors.navy
                                        : AppColors.coralDark)
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle!,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cercle à cocher (choix multiples, consentements).
class CheckCircle extends StatelessWidget {
  const CheckCircle({
    super.key,
    required this.checked,
    this.color = AppColors.primary,
  });

  final bool checked;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    width: 26,
    height: 26,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: checked ? color : Colors.transparent,
      border: Border.all(
        color: checked ? color : const Color(0xFFB8BCC6),
        width: 2,
      ),
    ),
    child: checked
        ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
        : null,
  );
}

/// Anneau de progression animé de 0 à 100 %, puis [onDone].
class ProgressRing extends StatefulWidget {
  const ProgressRing({
    super.key,
    this.size = 150,
    this.duration = const Duration(milliseconds: 2600),
    this.color = AppColors.primary,
    this.onDone,
    this.child,
  });

  final double size;
  final Duration duration;
  final Color color;
  final VoidCallback? onDone;
  final Widget? child;

  @override
  State<ProgressRing> createState() => _ProgressRingState();
}

class _ProgressRingState extends State<ProgressRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status != AnimationStatus.dismissed) return;
    // Même sans animation, on laisse le temps de lire l'écran.
    if (reduceMotion(context)) {
      _c.duration = const Duration(milliseconds: 900);
    }
    _c.forward().whenComplete(() {
      if (mounted && _c.isCompleted) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final t = Curves.easeInOutCubic.transform(_c.value);
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _RingPainter(t, widget.color),
          child: Center(
            child:
                widget.child ??
                Text(
                  '${(t * 100).round()} %',
                  style: TextStyle(
                    fontFamily: AppTheme.titleFont,
                    fontSize: widget.size * 0.2,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
          ),
        ),
      );
    },
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.075;
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * t,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 3 * math.pi / 2,
          transform: const GradientRotation(-math.pi / 2),
          colors: [color.withValues(alpha: 0.55), color],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t || old.color != color;
}

/// Apparition douce (fondu + montée) d'un élément, décalée de [delay] ms.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = 0, this.dy = 18});

  final Widget child;
  final int delay;
  final double dy;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 520 + widget.delay),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Interval(
      widget.delay / (520 + widget.delay),
      1,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = 1;
    } else if (_c.status == AnimationStatus.dismissed) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (context, child) => Opacity(
      opacity: _a.value,
      child: Transform.translate(
        offset: Offset(0, (1 - _a.value) * widget.dy),
        child: child,
      ),
    ),
    child: widget.child,
  );
}

/// Léger flottement continu (illustrations).
class Floating extends StatefulWidget {
  const Floating({super.key, required this.child, this.amplitude = 6});

  final Widget child;
  final double amplitude;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.translate(
      offset: Offset(
        0,
        (Curves.easeInOut.transform(_c.value) - 0.5) * 2 * widget.amplitude,
      ),
      child: child,
    ),
    child: widget.child,
  );
}
