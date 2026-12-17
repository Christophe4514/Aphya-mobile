import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

/// Mes traitements : prises à confirmer, journée en cours et suivis actifs.
class TreatmentsView extends StatelessWidget {
  const TreatmentsView({super.key});

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return Scaffold(
      appBar: AppBar(title: const Text('Mes traitements')),
      body: ApiLoader(
        load: () => api.get('patient/treatments/'),
        builder: (context, data, reload) {
          final due = listOf(data['due']);
          final today = listOf(data['today']);
          final active = listOf(data['active']);
          final rate = data['rate'];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              const Text(
                'Les horaires viennent de vos ordonnances. Confirmez chaque prise : votre médecin suit votre traitement.',
                style: TextStyle(color: AppColors.textSecondary, height: 1.45),
              ),
              if (rate != null) ...[
                const SizedBox(height: 14),
                AppCard(
                  child: Row(
                    children: [
                      Text(
                        '$rate %',
                        style: const TextStyle(
                          fontFamily: AppTheme.titleFont,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'de prises respectées',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (due.isNotEmpty) ...[
                const SectionTitle('À prendre maintenant'),
                for (final i in due) ...[
                  _IntakeRow(intake: i, actionable: true, onDone: reload),
                  const SizedBox(height: 8),
                ],
              ],
              const SectionTitle("Aujourd'hui"),
              if (today.isEmpty)
                const EmptyState(
                  icon: Icons.event_available_outlined,
                  title: "Aucune prise prévue aujourd'hui",
                  message:
                      "Démarrez le suivi d'une ordonnance depuis le site pour recevoir vos rappels.",
                )
              else
                for (final i in today) ...[
                  _IntakeRow(intake: i),
                  const SizedBox(height: 8),
                ],
              if (active.isNotEmpty) ...[
                const SectionTitle('Suivis en cours'),
                for (final s in active) ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s['medication'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          s['dosage'] as String,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (s['progress'] as int) / 100,
                            minHeight: 8,
                            backgroundColor: AppColors.primarySoft,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${s['done']}/${s['total']} prises${(s['next'] as String).isNotEmpty ? ' · prochaine ${s['next']}' : ''}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

Color intakeColor(String status) => switch (status) {
  'taken' => AppColors.success,
  'missed' => AppColors.danger,
  'skipped' => AppColors.warning,
  _ => AppColors.primary,
};

class _IntakeRow extends StatefulWidget {
  const _IntakeRow({
    required this.intake,
    this.actionable = false,
    this.onDone,
  });

  final Map<String, dynamic> intake;
  final bool actionable;
  final Future<void> Function()? onDone;

  @override
  State<_IntakeRow> createState() => _IntakeRowState();
}

class _IntakeRowState extends State<_IntakeRow> {
  bool _busy = false;

  Future<void> _record(String action) async {
    setState(() => _busy = true);
    try {
      final res = await SessionScope.read(context).api.post(
        'patient/treatments/${widget.intake['id']}/',
        {'action': action},
      );
      if (mounted) showMessage(context, res['message'] as String);
      await widget.onDone?.call();
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.intake;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  i['time'] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i['medication'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      i['dosage'] as String,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (!widget.actionable)
                StatusDot(
                  i['status_label'] as String,
                  color: intakeColor(i['status'] as String),
                ),
            ],
          ),
          if (widget.actionable) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _busy ? null : () => _record('taken'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                    ),
                    child: const Text("J'ai pris"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _record('skipped'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                    ),
                    child: const Text('Pas prise'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
