import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import 'orders_view.dart';

/// Un produit d'AphyaPharma : pharmacies qui le vendent, prix, et réservation.
/// Le paiement se fait au retrait, enregistré par la pharmacie (comme sur le site).
class OffersView extends StatelessWidget {
  const OffersView({super.key, required this.medicationId, required this.name});

  final int medicationId;
  final String name;

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: ApiLoader(
        load: () => api.get('patient/offers/$medicationId/'),
        builder: (context, data, reload) {
          final med = data['medication'] as Map<String, dynamic>;
          final offers = listOf(data['offers']);
          final alerts = (data['alerts'] as List).cast<String>();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Text(
                med['name'] as String,
                style: const TextStyle(
                  fontFamily: AppTheme.titleFont,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if ((med['molecule'] as String).isNotEmpty)
                Text(
                  med['molecule'] as String,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              const SizedBox(height: 8),
              StatusDot(
                data['prescription'] as String,
                color: med['requires_prescription'] == true
                    ? AppColors.warning
                    : AppColors.success,
              ),
              for (final a in alerts) ...[
                const SizedBox(height: 10),
                AppCard(
                  color: AppColors.dangerSoft,
                  borderColor: const Color(0xFFFECACA),
                  child: Text(
                    a,
                    style: const TextStyle(
                      color: AppColors.dangerText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SectionTitle('Où le trouver'),
              if (offers.isEmpty)
                const EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'Plus disponible pour le moment',
                )
              else
                for (final o in offers) ...[
                  _OfferCard(offer: o, hasAlert: alerts.isNotEmpty),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 6),
              const Text(
                'Réservez, puis payez au retrait : espèces, Mobile Money ou carte. '
                'Les médicaments sont mis de côté pour vous.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.45),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.hasAlert});

  final Map<String, dynamic> offer;
  final bool hasAlert;

  Future<void> _reserve(BuildContext context) async {
    final available = offer['available'] as int;
    final qty = await showModalBottomSheet<int>(
      context: context,
      builder: (_) => _QuantitySheet(max: available, price: offer['price'] as num),
    );
    if (qty == null || !context.mounted) return;
    var confirm = false;
    if (hasAlert) {
      confirm = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('Alerte allergie'),
              content: const Text(
                "Ce médicament peut être dangereux pour vous. Réservez seulement après l'avis "
                "d'un médecin ou d'un pharmacien.",
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text("J'ai eu l'avis d'un soignant"),
                ),
              ],
            ),
          ) ??
          false;
      if (!confirm || !context.mounted) return;
    }
    final api = SessionScope.read(context).api;
    try {
      final res = await api.post('patient/orders/', {
        'stock_id': offer['stock_id'],
        'quantity': qty,
        'confirm_allergy': confirm,
      });
      if (!context.mounted) return;
      showMessage(context, res['detail'] as String);
      final order = res['order'] as Map<String, dynamic>;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => OrderDetailView(orderId: order['id'] as int)),
      );
    } on ApiException catch (e) {
      if (context.mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ph = offer['pharmacy'] as Map<String, dynamic>;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconTile(Icons.storefront_outlined, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ph['name'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      (ph['address'] as String).isEmpty ? 'Adresse non renseignée' : ph['address'] as String,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Text(
                offer['price_label'] as String,
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              StatusDot(
                ph['is_open'] == true ? ph['status'] as String : 'Fermé ou horaires non renseignés',
                color: ph['is_open'] == true ? AppColors.success : AppColors.textSecondary,
              ),
              const Spacer(),
              Text('${offer['available']} en stock',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton(onPressed: () => _reserve(context), child: const Text('Réserver')),
        ],
      ),
    );
  }
}

class _QuantitySheet extends StatefulWidget {
  const _QuantitySheet({required this.max, required this.price});

  final int max;
  final num price;

  @override
  State<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<_QuantitySheet> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Quantité', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.outlined(
                  onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 70,
                  child: Text('$_qty', textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                ),
                IconButton.outlined(
                  onPressed: _qty < widget.max ? () => setState(() => _qty++) : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Total à payer au retrait : ${formatCdf(widget.price * _qty)}',
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context, _qty),
              child: const Text('Confirmer la réservation'),
            ),
          ],
        ),
      ),
    );
  }
}
