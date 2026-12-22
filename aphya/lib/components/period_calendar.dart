import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import 'pressable.dart';

const monthNames = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

String capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// AAAA-MM-JJ.
String isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? parseIsoDay(Object? value) {
  final d = DateTime.tryParse('${value ?? ''}');
  return d == null ? null : DateUtils.dateOnly(d);
}

/// Calendrier vertical sur plusieurs mois, comme les applis de suivi :
/// un cercle sous chaque jour passé, coché en corail quand il est choisi,
/// « AUJ. » sous aujourd'hui, jours futurs grisés (pointillés s'ils sont prévus).
///
/// Le mois en cours est en bas de l'écran au départ ; on remonte vers le passé.
class PeriodCalendar extends StatefulWidget {
  const PeriodCalendar({
    super.key,
    required this.firstMonth,
    required this.lastMonth,
    required this.today,
    required this.selected,
    required this.onTap,
    this.predicted = const {},
  });

  final DateTime firstMonth;
  final DateTime lastMonth;
  final DateTime today;
  final Set<DateTime> selected;
  final Set<DateTime> predicted;
  final ValueChanged<DateTime> onTap;

  @override
  State<PeriodCalendar> createState() => _PeriodCalendarState();
}

class _PeriodCalendarState extends State<PeriodCalendar> {
  // Le mois suivant (grisé) est en bas : on remonte un peu pour voir
  // le mois en cours en entier.
  // Pas de position mémorisée : elle viendrait d'une autre liste de la page.
  final _scroll = ScrollController(keepScrollOffset: false);

  double get _initialOffset {
    final m = widget.lastMonth;
    final offset = DateTime(m.year, m.month).weekday - 1;
    final rows = ((offset + DateUtils.getDaysInMonth(m.year, m.month)) / 7)
        .ceil();
    // Hauteur du dernier mois moins un aperçu de sa première semaine.
    return (52.0 + rows * 80 - 150).clamp(0.0, 1000.0);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        final p = _scroll.position;
        _scroll.jumpTo(_initialOffset.clamp(0.0, p.maxScrollExtent));
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  DateTime get firstMonth => widget.firstMonth;
  DateTime get lastMonth => widget.lastMonth;

  int get _count =>
      (lastMonth.year - firstMonth.year) * 12 +
      lastMonth.month -
      firstMonth.month +
      1;

  @override
  Widget build(BuildContext context) {
    const heads = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final h in heads)
                Expanded(
                  child: Center(
                    child: Text(
                      h,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            reverse: true,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            itemCount: _count,
            itemBuilder: (context, i) {
              final month = DateTime(lastMonth.year, lastMonth.month - i);
              return _Month(
                month: month,
                today: widget.today,
                selected: widget.selected,
                predicted: widget.predicted,
                onTap: widget.onTap,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Month extends StatelessWidget {
  const _Month({
    required this.month,
    required this.today,
    required this.selected,
    required this.predicted,
    required this.onTap,
  });

  final DateTime month;
  final DateTime today;
  final Set<DateTime> selected;
  final Set<DateTime> predicted;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final offset = first.weekday - 1;
    final rows = ((offset + days) / 7).ceil();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(
            '${capitalize(monthNames[month.month - 1])} ${month.year}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final n = r * 7 + c - offset + 1;
                      if (n < 1 || n > days) {
                        return const SizedBox(height: 80);
                      }
                      final day = DateTime(month.year, month.month, n);
                      return _DayCell(
                        day: day,
                        today: DateUtils.isSameDay(day, today),
                        future: day.isAfter(today),
                        selected: selected.contains(day),
                        predicted: predicted.contains(day),
                        onTap: () => onTap(day),
                      );
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.today,
    required this.future,
    required this.selected,
    required this.predicted,
    required this.onTap,
  });

  final DateTime day;
  final bool today;
  final bool future;
  final bool selected;
  final bool predicted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.coral
        : future
        ? AppColors.textHint
        : AppColors.textPrimary;
    Widget circle;
    if (selected) {
      circle = Container(
        key: const ValueKey('on'),
        width: 30,
        height: 30,
        decoration: const BoxDecoration(
          color: AppColors.coral,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, color: Colors.white, size: 19),
      );
    } else if (predicted) {
      circle = const SizedBox(
        key: ValueKey('predicted'),
        width: 30,
        height: 30,
        child: CustomPaint(painter: DottedCircle(color: AppColors.coral)),
      );
    } else if (future) {
      circle = const SizedBox(key: ValueKey('none'), width: 30, height: 30);
    } else {
      circle = Container(
        key: const ValueKey('off'),
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFBDBDC4), width: 2.2),
        ),
      );
    }
    final reduce = reduceMotion(context);
    final cell = SizedBox(
      height: 80,
      child: Column(
        children: [
          const SizedBox(height: 4),
          Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 17,
              color: color,
              fontWeight: today ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedSwitcher(
            duration: Duration(milliseconds: reduce ? 0 : 220),
            transitionBuilder: (child, a) => ScaleTransition(
              scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
              child: child,
            ),
            child: circle,
          ),
          if (today)
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
                boxShadow: const [
                  BoxShadow(color: Color(0x22000000), blurRadius: 4),
                ],
              ),
              child: const Text(
                'AUJ.',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
    if (future) return Semantics(label: '${day.day}', child: cell);
    return Semantics(
      button: true,
      selected: selected,
      label: '${day.day} ${monthNames[day.month - 1]}',
      child: Pressable(scale: 0.9, onTap: onTap, child: cell),
    );
  }
}

/// Cercle en pointillés (jours prévus).
class DottedCircle extends CustomPainter {
  const DottedCircle({required this.color, this.dots = 16, this.radius = 1.6});

  final Color color;
  final int dots;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - radius;
    for (var i = 0; i < dots; i++) {
      final a = 2 * math.pi * i / dots;
      canvas.drawCircle(
        c + Offset(math.cos(a) * r, math.sin(a) * r),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(DottedCircle old) =>
      old.color != color || old.dots != dots || old.radius != radius;
}
