import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/dynamic_form.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import 'cycle_today.dart';
import '../../utils/altgr_input.dart';

const _periodColor = AppColors.coral;
const _fertileColor = AppColors.fertile;

/// Suivi des règles : même calcul que sur le site (moyennes, fenêtre fertile, ovulation).
class CycleView extends StatefulWidget {
  const CycleView({super.key});

  @override
  State<CycleView> createState() => _CycleViewState();
}

class _CycleViewState extends State<CycleView> {
  late DateTime _month;
  final _loader = GlobalKey<ApiLoaderState>();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  String get _monthKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  void _shift(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
    _loader.currentState?.reload();
  }

  Future<void> _period(String action) async {
    final api = SessionScope.read(context).api;
    try {
      final res = await api.post('patient/cycle/period/', {'action': action});
      if (mounted) showMessage(context, res['detail'] as String);
      _loader.currentState?.reload();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  /// Modifier les dates (et le flux) de règles déjà notées : les dates peuvent changer.
  Future<void> _editPeriod(Map<String, dynamic> p) async {
    final api = SessionScope.read(context).api;
    final saved = await showDialog<String>(
      context: context,
      builder: (_) => _PeriodEditDialog(
        period: p,
        save: (body) => api.post('patient/cycle/period/${p['id']}/', body),
      ),
    );
    if (saved == null || !mounted) return;
    if (saved == _deleteRequested) {
      await _deletePeriod(p);
      return;
    }
    showMessage(context, saved);
    _loader.currentState?.reload();
  }

  Future<void> _deletePeriod(Map<String, dynamic> p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer ces règles ?'),
        content: Text(
          'Les règles ${_periodLabel(p).toLowerCase()} seront supprimées et les prévisions recalculées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final api = SessionScope.read(context).api;
    try {
      final res = await api.post('patient/cycle/period/${p['id']}/delete/');
      if (mounted) showMessage(context, res['detail'] as String);
      _loader.currentState?.reload();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  /// Calendrier plein écran « Modifier les règles ».
  Future<void> _editPeriods() async {
    final api = SessionScope.read(context).api;
    final saved = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => EditPeriodsView(api: api),
      ),
    );
    if (saved == null || !mounted) return;
    if (saved.isNotEmpty) showMessage(context, saved);
    _loader.currentState?.reload();
  }

  /// Mise à jour partielle de la journée d'aujourd'hui (symptômes, rapport, test).
  Future<Map<String, dynamic>> _saveToday(Map<String, dynamic> body) {
    final now = DateTime.now();
    return SessionScope.read(
      context,
    ).api.post('patient/cycle/day/${_iso(now)}/', body);
  }

  Future<void> _afterSheet(String? message) async {
    if (message == null || !mounted) return;
    if (message.isNotEmpty) showMessage(context, message);
    _loader.currentState?.reload();
  }

  Future<void> _symptoms(Map<String, dynamic> d) async {
    final today = (d['today'] as Map?)?.cast<String, dynamic>() ?? const {};
    final labels = d['labels'] as Map<String, dynamic>;
    final message = await showSymptomsSheet(
      context,
      options: listOf(labels['symptoms']),
      current: [for (final s in (today['symptoms'] as List? ?? const [])) '$s'],
      save: (list) => _saveToday({'symptoms': list}),
    );
    await _afterSheet(message);
  }

  Future<void> _sex(Map<String, dynamic> d) async {
    final today = (d['today'] as Map?)?.cast<String, dynamic>() ?? const {};
    final message = await showChoiceSheet(
      context,
      title: 'Rapport sexuel aujourd’hui ?',
      current: '${today['sex'] ?? ''}',
      options: const [
        ('protected', 'Protégé', Icons.verified_user_rounded),
        ('unprotected', 'Non protégé', Icons.favorite_rounded),
        ('', 'Aucun rapport', Icons.do_not_disturb_on_outlined),
      ],
      save: (v) => _saveToday({'sex': v}),
    );
    await _afterSheet(message);
  }

  Future<void> _test(Map<String, dynamic> d) async {
    final today = (d['today'] as Map?)?.cast<String, dynamic>() ?? const {};
    final labels = d['labels'] as Map<String, dynamic>;
    final message = await showChoiceSheet(
      context,
      title: 'Avez-vous fait un test aujourd’hui ?',
      current: '${today['test'] ?? ''}',
      options: [
        for (final o in listOf(labels['tests']))
          (
            '${o['value']}',
            '${o['label']}',
            '${o['value']}'.startsWith('pregnancy')
                ? Icons.pregnant_woman_rounded
                : Icons.science_rounded,
          ),
        ('', 'Aucun test', Icons.do_not_disturb_on_outlined),
      ],
      save: (v) => _saveToday({'test': v}),
    );
    await _afterSheet(message);
  }

  Future<void> _openDay(String iso, Map<String, dynamic> labels) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CycleDayView(date: iso, labels: labels),
      ),
    );
    if (saved == true) _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      appBar: AppBar(
        // Transparente sur le dégradé, rose pâle quand le contenu passe dessous.
        backgroundColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.scrolledUnder)
              ? AppColors.coralSoft
              : Colors.transparent,
        ),
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: const Text('Mon cycle'),
        actions: [
          IconButton(
            tooltip: 'Réglages',
            icon: const Icon(Icons.tune),
            onPressed: () async {
              final ok = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => ServerFormView(
                    title: 'Réglages du cycle',
                    intro:
                        'Ces valeurs servent tant que vous avez noté moins de deux cycles.',
                    load: () => api.get('patient/cycle/settings/'),
                    save: (v, _) => api.post('patient/cycle/settings/', v),
                  ),
                ),
              );
              if (ok == true) _loader.currentState?.reload();
            },
          ),
        ],
      ),
      body: ApiLoader(
        key: _loader,
        load: () => api.get('patient/cycle/', query: {'mois': _monthKey}),
        builder: (context, d, reload) {
          final labels = d['labels'] as Map<String, dynamic>;
          final inPeriod = (d['open_period'] as String).isNotEmpty;
          final today = DateTime.now();
          final todayIso =
              '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              CycleHero(
                data: d,
                onDay: (iso) => _openDay(iso, labels),
                onEditPeriods: _editPeriods,
                onSymptoms: () => _symptoms(d),
                onSex: () => _sex(d),
                onTest: () => _test(d),
              ),
              Container(
                transform: Matrix4.translationValues(0, -18, 0),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StatusCard(
                      d: d,
                      onEditLast: d['last_period'] is Map
                          ? () => _editPeriod(
                              (d['last_period'] as Map).cast<String, dynamic>(),
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: inPeriod
                                  ? AppColors.navy
                                  : _periodColor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            onPressed: () =>
                                _period(inPeriod ? 'end' : 'start'),
                            child: Text(
                              inPeriod ? 'Fin des règles' : 'Début des règles',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            onPressed: () => _openDay(todayIso, labels),
                            child: const Text('Noter le jour'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => _shift(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Text(
                            _monthLabel(_month),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _shift(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    _MonthGrid(
                      weeks: (d['weeks'] as List).cast<List>(),
                      onDay: (iso) => _openDay(iso, labels),
                    ),
                    const SizedBox(height: 8),
                    const Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _Legend(color: _periodColor, label: 'Règles'),
                        _Legend(
                          color: _periodColor,
                          label: 'Règles prévues',
                          outline: true,
                        ),
                        _Legend(
                          color: _fertileColor,
                          label: 'Fenêtre fertile',
                          outline: true,
                        ),
                        _Legend(color: _fertileColor, label: 'Ovulation'),
                      ],
                    ),
                    const SectionTitle('Mes règles'),
                    if (listOf(d['periods']).isEmpty)
                      const EmptyState(
                        icon: Icons.water_drop_outlined,
                        title: 'Aucune règle notée',
                        message:
                            'Notez le premier jour de vos règles : les prévisions se calculent à partir de là.',
                      )
                    else
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (final (i, p) in listOf(
                              d['periods'],
                            ).indexed) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                onTap: () => _editPeriod(p),
                                title: Text(
                                  _periodLabel(p),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    p['flow'] as String,
                                    if (p['length'] != null)
                                      '${p['length']} jours',
                                  ].join(' · '),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Modifier',
                                      icon: const Icon(
                                        Icons.edit_calendar_outlined,
                                      ),
                                      onPressed: () => _editPeriod(p),
                                    ),
                                    IconButton(
                                      tooltip: 'Supprimer',
                                      icon: const Icon(Icons.delete_outline),
                                      color: AppColors.danger,
                                      onPressed: () => _deletePeriod(p),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    const Text(
                      "Ces prévisions sont des estimations. Elles ne remplacent pas une contraception "
                      "ni l'avis d'un médecin.",
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

const _months = [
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

String _monthLabel(DateTime m) {
  final name = _months[m.month - 1];
  return '${name[0].toUpperCase()}${name.substring(1)} ${m.year}';
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.d, this.onEditLast});

  final Map<String, dynamic> d;

  /// Toucher la date des dernières règles pour la corriger.
  final VoidCallback? onEditLast;

  @override
  Widget build(BuildContext context) {
    if (d['has_data'] != true) {
      return const AppCard(
        child: Text(
          'Notez vos prochaines règles pour voir votre jour de cycle, la fenêtre fertile '
          'et la date des règles suivantes.',
          style: TextStyle(height: 1.45),
        ),
      );
    }
    final avg = d['avg'] as Map<String, dynamic>;
    final late = (d['late_days'] as int? ?? 0) > 0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jour ${d['day']} du cycle',
            style: const TextStyle(
              fontFamily: AppTheme.titleFont,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          StatusDot(
            d['phase_label'] as String,
            color: d['in_period'] == true ? _periodColor : _fertileColor,
          ),
          const SizedBox(height: 12),
          if (d['last_period'] is Map)
            InkWell(
              onTap: onEditLast,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  Expanded(
                    child: _Row(
                      'Dernières règles',
                      '${(d['last_period'] as Map)['start']}',
                    ),
                  ),
                  if (onEditLast != null)
                    const Padding(
                      padding: EdgeInsets.only(top: 6, left: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit, size: 16, color: AppColors.primary),
                          SizedBox(width: 4),
                          Text(
                            'Modifier',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          _Row(
            'Prochaines règles',
            late
                ? 'En retard de ${d['late_days']} jour(s)'
                : '${d['next_start']} (dans ${d['days_to_next']} j)',
          ),
          _Row('Fenêtre fertile', d['fertile'] as String),
          _Row('Ovulation estimée', d['ovulation'] as String),
          _Row(
            'Cycle moyen',
            '${avg['cycle']} jours · règles ${avg['period']} jours',
          ),
        ],
      ),
    );
  }
}

const _deleteRequested = '__delete__';

String _periodLabel(Map<String, dynamic> p) => '${p['end'] ?? ''}'.isEmpty
    ? 'Depuis le ${p['start']}'
    : 'Du ${p['start']} au ${p['end']}';

/// Date ISO (AAAA-MM-JJ) ou française (JJ/MM/AAAA) envoyée par le serveur.
DateTime? _parseDate(Object? iso, Object? fr) {
  final a = DateTime.tryParse('${iso ?? ''}');
  if (a != null) return a;
  final parts = '${fr ?? ''}'.split('/');
  if (parts.length != 3) return null;
  final (d, m, y) = (
    int.tryParse(parts[0]),
    int.tryParse(parts[1]),
    int.tryParse(parts[2]),
  );
  return d == null || m == null || y == null ? null : DateTime(y, m, d);
}

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _fr(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

const _flows = [('light', 'Léger'), ('medium', 'Moyen'), ('heavy', 'Abondant')];

/// Corriger le premier jour, le dernier jour et le flux de règles notées.
/// Renvoie le message du serveur, `_deleteRequested`, ou null si annulé.
class _PeriodEditDialog extends StatefulWidget {
  const _PeriodEditDialog({required this.period, required this.save});

  final Map<String, dynamic> period;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> body) save;

  @override
  State<_PeriodEditDialog> createState() => _PeriodEditDialogState();
}

class _PeriodEditDialogState extends State<_PeriodEditDialog> {
  late DateTime? _start;
  late DateTime? _end;
  late String _flow;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final p = widget.period;
    _start = _parseDate(p['start_iso'], p['start']);
    _end = _parseDate(p['end_iso'], p['end']);
    final flow = '${p['flow_value'] ?? ''}';
    _flow = _flows.any((f) => f.$1 == flow)
        ? flow
        : _flows
              .firstWhere((f) => f.$2 == p['flow'], orElse: () => _flows[1])
              .$1;
  }

  Future<void> _pick({required bool end}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final initial = (end ? (_end ?? _start) : _start) ?? today;
    final picked = await showDatePicker(
      context: context,
      helpText: end ? 'Dernier jour des règles' : 'Premier jour des règles',
      initialDate: initial.isAfter(today) ? today : initial,
      firstDate: end && _start != null ? _start! : DateTime(today.year - 3),
      lastDate: today,
    );
    if (picked == null) return;
    setState(() {
      _error = null;
      if (end) {
        _end = picked;
      } else {
        _start = picked;
        if (_end != null && _end!.isBefore(picked)) _end = null;
      }
    });
  }

  Future<void> _submit() async {
    if (_start == null) {
      setState(() => _error = 'Indiquez le premier jour des règles.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await widget.save({
        'start': _iso(_start!),
        'end': _end == null ? '' : _iso(_end!),
        'flow': _flow,
      });
      if (mounted) Navigator.pop(context, res['detail'] as String);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _dateTile(String label, DateTime? value, bool end) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(
      end ? Icons.event_available_outlined : Icons.water_drop_outlined,
      color: _periodColor,
    ),
    title: Text(label, style: const TextStyle(color: AppColors.textSecondary)),
    subtitle: Text(
      value == null ? 'En cours' : _fr(value),
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 16,
        color: AppColors.textPrimary,
      ),
    ),
    trailing: end && value != null
        ? IconButton(
            tooltip: 'Règles en cours (sans dernier jour)',
            icon: const Icon(Icons.close),
            onPressed: _busy ? null : () => setState(() => _end = null),
          )
        : const Icon(Icons.edit_calendar_outlined),
    onTap: _busy ? null : () => _pick(end: end),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Modifier mes règles'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _dateTile('Premier jour', _start, false),
          _dateTile('Dernier jour', _end, true),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final (value, label) in _flows)
                ChoiceChip(
                  label: Text(label),
                  selected: _flow == value,
                  onSelected: _busy
                      ? null
                      : (_) => setState(() => _flow = value),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Les prévisions (prochaines règles, fenêtre fertile) sont recalculées après l’enregistrement.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        style: TextButton.styleFrom(foregroundColor: AppColors.danger),
        onPressed: _busy
            ? null
            : () => Navigator.pop(context, _deleteRequested),
        child: const Text('Supprimer'),
      ),
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: const Text('Enregistrer'),
      ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    this.outline = false,
  });

  final Color color;
  final String label;
  final bool outline;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: outline ? Colors.white : color,
          border: Border.all(color: color, width: 2),
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
      ),
    ],
  );
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.weeks, required this.onDay});

  final List<List> weeks;
  final void Function(String iso) onDay;

  @override
  Widget build(BuildContext context) {
    const heads = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    return AppCard(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Row(
            children: [
              for (final h in heads)
                Expanded(
                  child: Center(
                    child: Text(
                      h,
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (final week in weeks)
            Row(
              children: [
                for (final day in week.cast<Map<String, dynamic>>())
                  Expanded(
                    child: _DayCell(
                      day: day,
                      onTap: () => onDay(day['date'] as String),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.onTap});

  final Map<String, dynamic> day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final marks = (day['marks'] as List).cast<String>();
    final inMonth = day['in_month'] == true;
    final future = day['future'] == true;
    Color? fill;
    Color? ring;
    var text = inMonth ? AppColors.textPrimary : AppColors.textHint;
    if (marks.contains('period')) {
      fill = _periodColor;
      text = Colors.white;
    } else if (marks.contains('ovulation')) {
      fill = _fertileColor;
      text = Colors.white;
    } else if (marks.contains('predicted')) {
      ring = _periodColor;
    } else if (marks.contains('fertile')) {
      ring = _fertileColor;
    }
    return InkWell(
      onTap: future ? null : onTap,
      customBorder: const CircleBorder(),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: fill,
              shape: BoxShape.circle,
              border: ring != null
                  ? Border.all(color: ring, width: 2)
                  : day['today'] == true
                  ? Border.all(color: AppColors.navy, width: 2)
                  : null,
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day['day']}',
                  style: TextStyle(
                    color: text,
                    fontWeight: day['today'] == true
                        ? FontWeight.w800
                        : FontWeight.w600,
                  ),
                ),
                if (day['note'] == true)
                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: fill != null
                          ? Colors.white
                          : AppColors.textSecondary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Journal d'une journée : flux, symptômes, humeur, pertes, rapports, pilule, température, note.
class CycleDayView extends StatefulWidget {
  const CycleDayView({super.key, required this.date, required this.labels});

  final String date;
  final Map<String, dynamic> labels;

  @override
  State<CycleDayView> createState() => _CycleDayViewState();
}

class _CycleDayViewState extends State<CycleDayView> {
  Map<String, dynamic>? _log;
  final _temp = TextEditingController();
  final _note = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _temp.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await SessionScope.read(
        context,
      ).api.get('patient/cycle/day/${widget.date}/');
      setState(() {
        _log = d;
        _log!['symptoms'] = List<String>.from(d['symptoms'] as List);
        _temp.text = d['temperature'] as String;
        _note.text = d['note'] as String;
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final res = await SessionScope.read(context).api.post(
        'patient/cycle/day/${widget.date}/',
        {..._log!, 'temperature': _temp.text, 'note': _note.text},
      );
      if (!mounted) return;
      showMessage(context, res['detail'] as String);
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<(String, String)> _opts(String key) => listOf(
    widget.labels[key],
  ).map((o) => (o['value'] as String, o['label'] as String)).toList();

  Widget _single(String title, String key, List<(String, String)> options) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(title),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (value, label) in options)
                ChoiceChip(
                  label: Text(label),
                  selected: _log![key] == value,
                  onSelected: (on) =>
                      setState(() => _log![key] = on ? value : ''),
                ),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.date.split('-');
    return Scaffold(
      appBar: AppBar(title: Text('Journée du ${p[2]}/${p[1]}')),
      body: _log == null
          ? Center(child: _error == null ? const AphyaLoader() : Text(_error!))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  ErrorBox(_error!),
                ],
                _single('Flux', 'flow', _opts('flows')),
                const SectionTitle('Symptômes'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (value, label) in _opts('symptoms'))
                      FilterChip(
                        label: Text(label),
                        selected: (_log!['symptoms'] as List).contains(value),
                        onSelected: (on) => setState(() {
                          final list = _log!['symptoms'] as List<String>;
                          on ? list.add(value) : list.remove(value);
                        }),
                      ),
                  ],
                ),
                _single('Humeur', 'mood', _opts('moods')),
                _single('Pertes', 'discharge', _opts('discharges')),
                _single('Rapport', 'sex', const [
                  ('protected', 'Protégé'),
                  ('unprotected', 'Non protégé'),
                ]),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pilule prise'),
                  value: _log!['pill_taken'] == true,
                  onChanged: (v) => setState(() => _log!['pill_taken'] = v),
                ),
                TextField(
                  controller: _temp,
                  inputFormatters: const [AsciiDigitsFormatter()],
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Température (°C)',
                    hintText: '36,6',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _note,
                  maxLength: 255,
                  decoration: const InputDecoration(labelText: 'Note'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Enregistrement…' : 'Enregistrer'),
                ),
              ],
            ),
    );
  }
}
