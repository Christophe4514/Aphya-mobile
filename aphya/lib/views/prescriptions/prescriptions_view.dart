import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';

/// Mes ordonnances : code à présenter en pharmacie, médicaments et quantités servies.
class PrescriptionsView extends StatelessWidget {
  const PrescriptionsView({super.key});

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return Scaffold(
      appBar: AppBar(title: const Text('Mes ordonnances')),
      body: ApiLoader(
        load: () => api.get('patient/prescriptions/'),
        builder: (context, data, reload) {
          final items = listOf(data['items']);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              const Text(
                'Les prescriptions de vos médecins. Présentez le code en pharmacie.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                const EmptyState(
                  icon: Icons.description_outlined,
                  title: 'Aucune ordonnance',
                  message: 'Les ordonnances de vos médecins arrivent ici.',
                )
              else
                for (final rx in items) ...[
                  PrescriptionCard(rx: rx),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

Color rxColor(String status) => switch (status) {
  'cancelled' => AppColors.danger,
  'served' || 'validated' => AppColors.success,
  _ => AppColors.primary,
};

/// Ligne compacte (accueil).
class PrescriptionTile extends StatelessWidget {
  const PrescriptionTile({super.key, required this.rx, this.onTap});

  final Map<String, dynamic> rx;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final items = listOf(rx['items']);
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          const IconTile(Icons.description_outlined, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rx['doctor'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  items.map((i) => i['name']).join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                StatusDot(
                  rx['status_label'] as String,
                  color: rxColor(rx['status'] as String),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        ],
      ),
    );
  }
}

class PrescriptionCard extends StatelessWidget {
  const PrescriptionCard({super.key, required this.rx});

  final Map<String, dynamic> rx;

  @override
  Widget build(BuildContext context) {
    final items = listOf(rx['items']);
    final open = rx['is_open'] as bool;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(Icons.description_outlined, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rx['doctor'] as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      [
                        if ((rx['specialty'] as String).isNotEmpty)
                          rx['specialty'],
                        'Prescrite le ${rx['date']}',
                      ].join(' · '),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StatusDot(
            rx['status_label'] as String,
            color: rxColor(rx['status'] as String),
          ),
          const SizedBox(height: 10),
          for (final i in items)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          i['name'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          [
                            i['dosage'],
                            i['duration'],
                          ].where((s) => (s as String).isNotEmpty).join(' · '),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${i['served']}/${i['prescribed']} servi',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          if (open) ...[
            const SizedBox(height: 4),
            const Text(
              'Code à présenter en pharmacie',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.textPrimary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                rx['code'] as String,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
