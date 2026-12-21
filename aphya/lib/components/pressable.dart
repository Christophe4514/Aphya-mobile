import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

/// Vrai si l'utilisateur a demandé de réduire les animations (réglage du système).
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Retour tactile « à la Instagram » : l'élément s'enfonce légèrement quand on
/// le touche, puis revient avec un petit rebond (ressort) et une vibration légère.
///
/// Il n'intercepte pas le toucher : l'InkWell / le bouton à l'intérieur reçoit
/// toujours le tap. Passer [onTap] seulement si l'enfant n'est pas déjà cliquable.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
    this.haptic = true,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Échelle au moment de l'appui (0.96 pour un bouton, 0.98 pour une grande carte).
  final double scale;
  final bool haptic;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  Offset? _start;

  void _press(PointerDownEvent e) {
    _start = e.position;
    setState(() => _down = true);
  }

  void _move(PointerMoveEvent e) {
    // On fait défiler la liste : ce n'est pas un appui.
    if (_down && _start != null && (e.position - _start!).distance > 12) {
      setState(() => _down = false);
    }
  }

  void _release(PointerUpEvent e) {
    if (_down && widget.haptic) HapticFeedback.lightImpact();
    if (_down) setState(() => _down = false);
  }

  void _cancel(PointerCancelEvent e) {
    if (_down) setState(() => _down = false);
  }

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;
    if (widget.onTap != null) {
      child = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: child,
      );
    }
    if (!widget.enabled || reduceMotion(context)) return child;
    return Listener(
      onPointerDown: _press,
      onPointerMove: _move,
      onPointerUp: _release,
      onPointerCancel: _cancel,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        // Descente rapide, remontée avec un léger dépassement (effet ressort).
        duration: Duration(milliseconds: _down ? 90 : 420),
        curve: _down ? Curves.easeOut : const _Spring(),
        child: child,
      ),
    );
  }
}

/// Courbe de ressort amorti : dépasse un peu puis se stabilise.
class _Spring extends Curve {
  const _Spring();

  @override
  double transformInternal(double t) {
    // Oscillation amortie : 1 - e^(-6t)·cos(9t), ramenée exactement à 1 en fin.
    if (t >= 1) return 1;
    return 1 - math.exp(-6 * t) * math.cos(9 * t);
  }
}

/// Icône qui rebondit quand elle apparaît (onglet sélectionné, « j'aime »…).
class BounceIn extends StatefulWidget {
  const BounceIn({super.key, required this.child, this.from = 0.7});

  final Widget child;
  final double from;

  @override
  State<BounceIn> createState() => _BounceInState();
}

class _BounceInState extends State<BounceIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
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
  Widget build(BuildContext context) => ScaleTransition(
    scale: Tween(
      begin: widget.from,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _c, curve: const _Spring())),
    child: widget.child,
  );
}

/// Apparition progressive d'un élément de liste : fondu + léger glissement
/// vers le haut, décalé selon sa position ([index]) pour un effet en cascade.
class FadeInItem extends StatefulWidget {
  const FadeInItem({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<FadeInItem>
    with SingleTickerProviderStateMixin {
  static const _step = 45; // ms entre deux éléments
  static const _maxDelay = 360;
  static const _run = 380;

  late final int _delay = (widget.index * _step).clamp(0, _maxDelay);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _delay + _run),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Interval(_delay / (_delay + _run), 1, curve: Curves.easeOutCubic),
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
  Widget build(BuildContext context) => FadeTransition(
    opacity: _a,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.06),
        end: Offset.zero,
      ).animate(_a),
      child: widget.child,
    ),
  );
}
