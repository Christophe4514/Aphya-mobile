import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../components/aphya_logo.dart';
import '../../components/dynamic_form.dart';
import '../../components/illustration.dart';
import '../../components/period_calendar.dart';
import '../../components/pressable.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../auth/slide_kit.dart';

/// Accueil du suivi du cycle : fond dégradé animé, frise des 7 jours,
/// grand message du jour et boutons ronds (règles, symptômes, rapport, test).
class CycleHero extends StatelessWidget {
  const CycleHero({
    super.key,
    required this.data,
    required this.onDay,
    required this.onEditPeriods,
    required this.onSymptoms,
    required this.onSex,
    required this.onTest,
  });

  final Map<String, dynamic> data;
  final ValueChanged<String> onDay;
  final VoidCallback onEditPeriods;
  final VoidCallback onSymptoms;
  final VoidCallback onSex;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final headline = (data['headline'] as Map?)?.cast<String, dynamic>() ?? {};
    final strip = listOf(data['strip']);
    final today = (data['today'] as Map?)?.cast<String, dynamic>() ?? {};
    final symptoms = (today['symptoms'] as List?)?.length ?? 0;
    final sex = '${today['sex'] ?? ''}';
    final test = '${today['test'] ?? ''}';
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight;
    return AnimatedBlush(
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, top, 12, 26),
        child: Column(
          children: [
            Text(
              '${now.day} ${monthNames[now.month - 1]}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (strip.isNotEmpty) WeekStrip(days: strip, onDay: onDay),
            const SizedBox(height: 34),
            _Headline(headline: headline),
            const SizedBox(height: 34),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: RoundAction(
                    icon: Icons.edit_rounded,
                    label: 'Modifier les règles',
                    filled: true,
                    onTap: onEditPeriods,
                  ),
                ),
                Expanded(
                  child: RoundAction(
                    icon: Icons.add_rounded,
                    label: 'Symptômes',
                    badge: symptoms > 0 ? '$symptoms' : null,
                    onTap: onSymptoms,
                  ),
                ),
                Expanded(
                  child: RoundAction(
                    icon: sex.isEmpty
                        ? Icons.favorite_border_rounded
                        : Icons.favorite_rounded,
                    label: 'Rapport',
                    active: sex.isNotEmpty,
                    onTap: onSex,
                  ),
                ),
                Expanded(
                  child: RoundAction(
                    icon: Icons.science_outlined,
                    label: 'Test',
                    active: test.isNotEmpty,
                    onTap: onTest,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Fond rose / corail doux dont les taches de couleur bougent lentement.
class AnimatedBlush extends StatefulWidget {
  const AnimatedBlush({super.key, required this.child});

  final Widget child;

  @override
  State<AnimatedBlush> createState() => _AnimatedBlushState();
}

class _AnimatedBlushState extends State<AnimatedBlush>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _BlushPainter(_c), child: widget.child);
}

class _BlushPainter extends CustomPainter {
  _BlushPainter(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFD6DE), Color(0xFFFFE4E8), Color(0xFFFFF1F3)],
        ).createShader(rect),
    );
    final a = t.value * 2 * math.pi;
    void blob(double cx, double cy, double r, Color color) {
      final c = Offset(size.width * cx, size.height * cy);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    blob(
      0.85 + 0.08 * math.cos(a),
      0.22 + 0.05 * math.sin(a),
      size.width * 0.62,
      const Color(0x55FB7185),
    );
    blob(
      0.08 + 0.07 * math.sin(a),
      0.62 + 0.06 * math.cos(a),
      size.width * 0.58,
      const Color(0x44F43F5E),
    );
    blob(
      0.55 + 0.1 * math.cos(a + 1.4),
      0.95,
      size.width * 0.5,
      const Color(0x33FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_BlushPainter old) => false;
}

/// Frise des 7 jours autour d'aujourd'hui.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.days, required this.onDay});

  final List<Map<String, dynamic>> days;
  final ValueChanged<String> onDay;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, d) in days.indexed)
        Expanded(
          child: FadeInItem(
            index: i,
            child: _StripDay(day: d, onTap: () => onDay('${d['date']}')),
          ),
        ),
    ],
  );
}

class _StripDay extends StatelessWidget {
  const _StripDay({required this.day, required this.onTap});

  final Map<String, dynamic> day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final marks = (day['marks'] as List? ?? const []).cast<String>();
    final today = day['today'] == true;
    final future = day['future'] == true;
    final period = marks.contains('period');
    final predicted = !period && marks.contains('predicted');
    final ovulation = marks.contains('ovulation');
    final fertile = !period && (marks.contains('fertile') || ovulation);
    final textColor = period
        ? Colors.white
        : predicted
        ? AppColors.coral
        : fertile
        ? AppColors.fertile
        : AppColors.textPrimary;
    Widget circle = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: period
            ? AppColors.coral
            : ovulation
            ? AppColors.fertile.withValues(alpha: 0.16)
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        '${day['day']}',
        style: TextStyle(
          fontSize: 18,
          fontWeight: today || period ? FontWeight.w800 : FontWeight.w500,
          color: textColor,
        ),
      ),
    );
    if (predicted) {
      circle = CustomPaint(
        foregroundPainter: const DottedCircle(
          color: AppColors.coral,
          dots: 20,
          radius: 1.4,
        ),
        child: circle,
      );
    }
    if (today) {
      circle = Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.75),
        ),
        child: circle,
      );
    }
    final cell = Column(
      children: [
        Text(
          today ? 'AUJ.' : '${day['weekday'] ?? ''}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: today ? FontWeight.w800 : FontWeight.w500,
            color: today ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(height: 50, child: Center(child: circle)),
        const SizedBox(height: 2),
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: day['note'] == true
                ? AppColors.textSecondary
                : Colors.transparent,
          ),
        ),
      ],
    );
    return Semantics(
      button: !future,
      label:
          '${day['day']}${period
              ? ', règles'
              : predicted
              ? ', règles prévues'
              : fertile
              ? ', période fertile'
              : ''}',
      child: future ? cell : Pressable(scale: 0.9, onTap: onTap, child: cell),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({required this.headline});

  final Map<String, dynamic> headline;

  @override
  Widget build(BuildContext context) {
    final title = '${headline['title'] ?? ''}';
    final big = '${headline['big'] ?? ''}';
    final sub = '${headline['sub'] ?? ''}';
    final reduce = reduceMotion(context);
    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduce ? 0 : 500),
      child: Column(
        key: ValueKey('$title|$big|$sub'),
        children: [
          Reveal(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (big.isNotEmpty) ...[
            const SizedBox(height: 6),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: reduce ? 1 : 0.7, end: 1),
              duration: Duration(milliseconds: reduce ? 0 : 700),
              curve: Curves.easeOutBack,
              builder: (context, s, child) => Transform.scale(
                scale: s,
                child: Opacity(opacity: s.clamp(0.0, 1.0), child: child),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  big,
                  style: const TextStyle(
                    fontFamily: AppTheme.titleFont,
                    fontSize: 56,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ],
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 8),
            Reveal(
              delay: 250,
              child: Text(
                sub,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: AppColors.textBody),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bouton rond avec son libellé dessous.
class RoundAction extends StatelessWidget {
  const RoundAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
    this.active = false,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;
  final bool active;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final bg = filled
        ? AppColors.coral
        : active
        ? AppColors.coralSoft
        : Colors.white.withValues(alpha: 0.85);
    final fg = filled
        ? Colors.white
        : active
        ? AppColors.coral
        : AppColors.textPrimary;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        scale: 0.9,
        onTap: onTap,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (filled ? AppColors.coral : AppColors.coralDark)
                            .withValues(alpha: filled ? 0.35 : 0.10),
                        blurRadius: filled ? 16 : 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: fg, size: 28),
                ),
                if (badge != null)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: BounceIn(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.coral,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Text(
                          badge!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: AppColors.textBody,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Feuilles du bas
// ---------------------------------------------------------------------------
Future<T?> _sheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      showDragHandle: true,
      builder: (_) => child,
    );

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.child, this.bottom});

  final String title;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 10, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTheme.titleFont,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Fermer',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surfaceMuted,
                ),
              ),
            ],
          ),
        ),
        Flexible(child: child),
        if (bottom != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
            child: bottom,
          ),
      ],
    ),
  );
}

/// « Symptômes » : icônes rondes à cocher, « Rien de tout cela », « Appliquer ».
/// Renvoie le message du serveur après l'enregistrement.
Future<String?> showSymptomsSheet(
  BuildContext context, {
  required List<Map<String, dynamic>> options,
  required List<String> current,
  required Future<Map<String, dynamic>> Function(List<String>) save,
}) => _sheet<String>(
  context,
  _SymptomsSheet(options: options, current: current, save: save),
);

class _SymptomsSheet extends StatefulWidget {
  const _SymptomsSheet({
    required this.options,
    required this.current,
    required this.save,
  });

  final List<Map<String, dynamic>> options;
  final List<String> current;
  final Future<Map<String, dynamic>> Function(List<String>) save;

  @override
  State<_SymptomsSheet> createState() => _SymptomsSheetState();
}

class _SymptomsSheetState extends State<_SymptomsSheet> {
  late final Set<String> _on = {...widget.current};
  bool _none = false;
  bool _busy = false;
  String? _error;

  Future<void> _apply() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await widget.save(_none ? const [] : _on.toList());
      if (mounted) Navigator.pop(context, '${res['detail'] ?? ''}');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _item(String key, String label, bool on, VoidCallback onTap) =>
      Semantics(
        button: true,
        selected: on,
        label: label,
        child: Pressable(
          scale: 0.9,
          onTap: onTap,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 68,
                    height: 68,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? AppColors.coralSoft : const Color(0xFFF4F1F6),
                      border: Border.all(
                        color: on ? AppColors.coral : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: ClipOval(
                      child: Illustration(
                        key,
                        folder: 'symptoms',
                        size: 58,
                        color: AppColors.coral,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: AnimatedScale(
                      scale: on ? 1 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      child: const CheckCircle(
                        checked: true,
                        color: AppColors.coral,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, height: 1.25),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      _item('none', 'Rien de tout cela', _none, () {
        setState(() {
          _none = !_none;
          if (_none) _on.clear();
        });
      }),
      for (final o in widget.options)
        _item(
          '${o['value']}',
          '${o['label']}',
          _on.contains(o['value']),
          () => setState(() {
            _none = false;
            final v = '${o['value']}';
            _on.contains(v) ? _on.remove(v) : _on.add(v);
          }),
        ),
    ];
    return _SheetFrame(
      title: 'Avez-vous remarqué des symptômes aujourd’hui ?',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ErrorBox(_error!),
            ),
          SlideButton(
            label: 'Appliquer',
            color: AppColors.coral,
            busy: _busy,
            onPressed: (_on.isEmpty && !_none && widget.current.isEmpty)
                ? null
                : _apply,
          ),
        ],
      ),
      child: GridView.count(
        shrinkWrap: true,
        crossAxisCount: 4,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        mainAxisSpacing: 10,
        crossAxisSpacing: 6,
        childAspectRatio: 0.66,
        children: [
          for (final (i, w) in items.indexed) FadeInItem(index: i, child: w),
        ],
      ),
    );
  }
}

/// Choix unique dans une feuille (« Rapport », « Test ») ; enregistré au toucher.
Future<String?> showChoiceSheet(
  BuildContext context, {
  required String title,
  required List<(String, String, IconData)> options,
  required String current,
  required Future<Map<String, dynamic>> Function(String) save,
}) => _sheet<String>(
  context,
  _ChoiceSheet(title: title, options: options, current: current, save: save),
);

class _ChoiceSheet extends StatefulWidget {
  const _ChoiceSheet({
    required this.title,
    required this.options,
    required this.current,
    required this.save,
  });

  final String title;
  final List<(String, String, IconData)> options;
  final String current;
  final Future<Map<String, dynamic>> Function(String) save;

  @override
  State<_ChoiceSheet> createState() => _ChoiceSheetState();
}

class _ChoiceSheetState extends State<_ChoiceSheet> {
  late String _value = widget.current;
  String? _busy;
  String? _error;

  Future<void> _pick(String value) async {
    if (_busy != null) return;
    setState(() {
      _value = value;
      _busy = value;
      _error = null;
    });
    try {
      final res = await widget.save(value);
      if (mounted) Navigator.pop(context, '${res['detail'] ?? ''}');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) => _SheetFrame(
    title: widget.title,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ErrorBox(_error!),
            ),
          for (final (i, (value, label, icon)) in widget.options.indexed)
            FadeInItem(
              index: i,
              child: ChoiceCard(
                label: label,
                accent: AppColors.coral,
                selected: _value == value,
                leading: _busy == value
                    ? const SizedBox(
                        width: 40,
                        height: 40,
                        child: AphyaLoader(size: 26),
                      )
                    : Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _value == value
                              ? AppColors.coral
                              : AppColors.coralSoft,
                        ),
                        child: Icon(
                          icon,
                          size: 22,
                          color: _value == value
                              ? Colors.white
                              : AppColors.coral,
                        ),
                      ),
                onTap: () => _pick(value),
              ),
            ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// « Modifier les règles » : calendrier plein écran à cocher
// ---------------------------------------------------------------------------
class EditPeriodsView extends StatefulWidget {
  const EditPeriodsView({super.key, required this.api});

  final ApiClient api;

  @override
  State<EditPeriodsView> createState() => _EditPeriodsViewState();
}

class _EditPeriodsViewState extends State<EditPeriodsView> {
  late final DateTime _today = DateUtils.dateOnly(DateTime.now());
  late final DateTime _from = DateTime(_today.year, _today.month - 5, 1);
  late final DateTime _to = DateTime(_today.year, _today.month + 2, 0);
  final Set<DateTime> _days = {};
  Set<DateTime> _predicted = {};
  Set<DateTime> _initial = {};
  bool _loaded = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Set<DateTime> _parse(Object? list) => {
    for (final v in (list as List? ?? const [])) ?parseIsoDay(v),
  };

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await widget.api.get(
        'patient/cycle/days/',
        query: {'from': isoDay(_from), 'to': isoDay(_to)},
      );
      if (!mounted) return;
      setState(() {
        _days
          ..clear()
          ..addAll(_parse(d['days']));
        _initial = {..._days};
        _predicted = _parse(d['predicted']);
        _loaded = true;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await widget.api.post('patient/cycle/days/', {
        'from': isoDay(_from),
        'to': isoDay(_to),
        'days': [for (final d in (_days.toList()..sort())) isoDay(d)],
      });
      if (mounted) Navigator.pop(context, '${res['detail'] ?? ''}');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _changed =>
      _days.length != _initial.length || !_days.containsAll(_initial);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.white,
      leading: IconButton(
        tooltip: 'Fermer',
        icon: const Icon(Icons.close_rounded),
        onPressed: () => Navigator.pop(context),
      ),
      centerTitle: true,
      title: const Text('Modifier les règles'),
    ),
    body: !_loaded
        ? Center(
            child: _error == null
                ? const AphyaLoader()
                : Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ErrorBox(_error!),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
          )
        : Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Text(
                  'Touchez les jours de vos règles pour les cocher ou les décocher.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary, height: 1.4),
                ),
              ),
              Expanded(
                child: PeriodCalendar(
                  firstMonth: _from,
                  lastMonth: _to,
                  today: _today,
                  selected: _days,
                  predicted: _predicted,
                  onTap: (d) => setState(
                    () => _days.contains(d) ? _days.remove(d) : _days.add(d),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ErrorBox(_error!),
                      ),
                    SafeArea(
                      top: false,
                      child: SlideButton(
                        label: 'Enregistrer',
                        color: AppColors.coral,
                        busy: _busy,
                        onPressed: _changed ? _save : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
  );
}
