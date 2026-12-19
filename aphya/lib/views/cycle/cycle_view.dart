import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/dynamic_form.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

const _periodColor = AppColors.danger;
const _fertileColor = AppColors.primary;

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
      appBar: AppBar(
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              _StatusCard(d: d),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: inPeriod
                            ? AppColors.navy
                            : _periodColor,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => _period(inPeriod ? 'end' : 'start'),
                      child: Text(
                        inPeriod ? 'Fin des règles' : 'Début des règles',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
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
                      for (final (i, p) in listOf(d['periods']).indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          title: Text(
                            (p['end'] as String).isEmpty
                                ? 'Depuis le ${p['start']}'
                                : 'Du ${p['start']} au ${p['end']}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            [
                              p['flow'] as String,
                              if (p['length'] != null) '${p['length']} jours',
                            ].join(' · '),
                          ),
                          trailing: IconButton(
                            tooltip: 'Supprimer',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              try {
                                final res = await api.post(
                                  'patient/cycle/period/${p['id']}/delete/',
                                );
                                if (context.mounted)
                                  showMessage(context, res['detail'] as String);
                                reload();
                              } on ApiException catch (e) {
                                if (context.mounted)
                                  showMessage(context, e.message);
                              }
                            },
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
  const _StatusCard({required this.d});

  final Map<String, dynamic> d;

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
