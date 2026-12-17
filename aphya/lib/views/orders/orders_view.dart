import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

Color orderColor(String status) => switch (status) {
  'reserved' => AppColors.warning,
  'paid' => AppColors.primary,
  'completed' => AppColors.success,
  _ => AppColors.danger,
};

/// Ligne de commande (patient ou pharmacie).
class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order, required this.onTap, this.forPharmacy = false});

  final Map<String, dynamic> order;
  final VoidCallback onTap;
  final bool forPharmacy;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Row(
      children: [
        const IconTile(Icons.shopping_bag_outlined, size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                forPharmacy ? order['patient'] as String : order['pharmacy'] as String,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                'Commande #${order['id']} · ${order['count']} article(s) · ${order['date']}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 4),
              StatusDot(order['status_label'] as String, color: orderColor(order['status'] as String)),
            ],
          ),
        ),
        Text(order['total_label'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
}

class OrdersView extends StatelessWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return Scaffold(
      appBar: AppBar(title: const Text('Mes commandes')),
      body: ApiLoader(
        load: () => api.get('patient/orders/'),
        builder: (context, data, reload) {
          final items = listOf(data['items']);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              if (items.isEmpty)
                const EmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Aucune commande',
                  message: 'Réservez un médicament depuis AphyaPharma : il est mis de côté et vous payez au retrait.',
                ),
              for (final o in items) ...[
                OrderTile(
                  order: o,
                  onTap: () async {
                    await Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => OrderDetailView(orderId: o['id'] as int),
                    ));
                    reload();
                  },
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Détail d'une commande côté patient : articles, total, paiement au retrait, annulation.
class OrderDetailView extends StatelessWidget {
  const OrderDetailView({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return Scaffold(
      appBar: AppBar(title: Text('Commande #$orderId')),
      body: ApiLoader(
        load: () => api.get('patient/orders/$orderId/'),
        builder: (context, o, reload) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            OrderSummary(order: o),
            const SizedBox(height: 14),
            AppCard(
              color: AppColors.primarySoft,
              borderColor: AppColors.primarySoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Paiement', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    o['paid_at'] != ''
                        ? 'Payé le ${o['paid_at']} (${o['payment']}).'
                        : o['payment_help'] as String,
                    style: const TextStyle(height: 1.45),
                  ),
                ],
              ),
            ),
            if (o['can_cancel'] == true) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Annuler la réservation ?'),
                      content: const Text('Les médicaments retournent dans le stock de la pharmacie.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Non')),
                        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Oui, annuler')),
                      ],
                    ),
                  );
                  if (ok != true || !context.mounted) return;
                  try {
                    final res = await api.post('patient/orders/$orderId/cancel/');
                    if (context.mounted) showMessage(context, res['detail'] as String);
                    reload();
                  } on ApiException catch (e) {
                    if (context.mounted) showMessage(context, e.message);
                  }
                },
                child: const Text('Annuler la réservation'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Résumé commun : statut, pharmacie, articles et total.
class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.order});

  final Map<String, dynamic> order;

  @override
  Widget build(BuildContext context) {
    final items = listOf(order['items']);
    final ph = order['pharmacy_info'] as Map<String, dynamic>;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatusDot(order['status_label'] as String, color: orderColor(order['status'] as String)),
        const SizedBox(height: 6),
        Text(
          order['total_label'] as String,
          style: const TextStyle(fontFamily: AppTheme.titleFont, fontSize: 26, fontWeight: FontWeight.w700),
        ),
        Text('${ph['name']} · ${order['date']}', style: const TextStyle(color: AppColors.textSecondary)),
        if ((order['cancel_reason'] as String).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Motif : ${order['cancel_reason']}', style: const TextStyle(color: AppColors.danger)),
          ),
        const SectionTitle('Articles'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, it) in items.indexed) ...[
                if (i > 0) const Divider(height: 1),
                ListTile(
                  title: Text('${it['quantity']} × ${it['name']}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text([
                        if (it['on_prescription'] == true) 'Sur ordonnance APHYA',
                        if (it['paper'] == true) 'Ordonnance papier à présenter',
                        if ((it['expiry'] as String).isNotEmpty) 'Péremption ${it['expiry']}',
                      ].join(' · ')),
                      for (final a in (it['alerts'] as List).cast<String>())
                        Text(a, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  trailing: Text(it['total'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
