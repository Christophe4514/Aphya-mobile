import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../../api/cart.dart';
import '../../components/page.dart';
import '../../components/pressable.dart';
import '../../components/product_image.dart';
import '../../components/lot_info.dart';
import '../pharma/catalog_widgets.dart';

/// Un produit d'AphyaPharma : pharmacies qui le vendent, prix, et réservation.
/// Le paiement se fait au retrait, enregistré par la pharmacie (comme sur le site).
class OffersView extends StatelessWidget {
  const OffersView({super.key, required this.medicationId, required this.name});

  final int medicationId;
  final String name;

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return AppPage(
      backLabel: 'AphyaPharma',
      body: ApiLoader(
        load: () => api.get('patient/offers/$medicationId/'),
        builder: (context, data, reload) {
          final med = data['medication'] as Map<String, dynamic>;
          final offers = listOf(data['offers']);
          final alerts = (data['alerts'] as List).cast<String>();
          return PageList(
            top: 4,
            children: [
              // Photo du produit : boîte 4:3 fixe, image recadrée.
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ProductImage(
                    url: med['image'] as String?,
                    iconSize: 48,
                  ),
                ),
              ),
              const SizedBox(height: 12),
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
              const SectionTitle('Comparer les pharmacies'),
              if (offers.isEmpty)
                const EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'Plus disponible pour le moment',
                )
              else
                for (final (i, o) in offers.indexed) ...[
                  FadeInItem(
                    index: i,
                    child: _OfferCard(
                      offer: o,
                      hasAlert: alerts.isNotEmpty,
                      medName: med['name'] as String,
                      molecule: (med['molecule'] ?? '') as String,
                      image: (med['image'] ?? '') as String,
                      rx: med['requires_prescription'] == true,
                    ),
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

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.hasAlert,
    required this.medName,
    required this.molecule,
    required this.rx,
    this.image = '',
  });

  final Map<String, dynamic> offer;
  final bool hasAlert;

  final String medName;
  final String molecule;
  final String image;
  final bool rx;

  Future<void> _reserve(BuildContext context, {bool buy = false}) async {
    final ph = offer['pharmacy'] as Map<String, dynamic>;
    final notice = nearExpiryOf(offer);
    final inCart =
        CartScope.read(context).quantityOf(offer['stock_id'] as int) > 0;
    if (notice != null && !inCart) {
      if (!await confirmNearExpiry(context, medName, notice)) return;
      if (!context.mounted) return;
    }
    final qty = await showModalBottomSheet<int>(
      context: context,
      builder: (_) => _QuantitySheet(
        max: (offer['available'] as int).clamp(1, Cart.maxPerItem),
        price: offer['price'] as num,
      ),
    );
    if (qty == null || !context.mounted) return;
    addToCart(
      context,
      {
        'stock_id': offer['stock_id'],
        'name': medName,
        'molecule': molecule,
        'image': image,
        'price': offer['price'],
        'pharmacy_id': ph['id'],
        'pharmacy': ph['name'],
        'rx': rx,
        'available': offer['available'],
        'near_expiry': offer['near_expiry'],
      },
      quantity: qty,
      confirmed: true,
      buy: buy,
    );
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
                    Text(
                      ph['name'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      (ph['address'] as String).isEmpty
                          ? 'Adresse non renseignée'
                          : ph['address'] as String,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                offer['price_label'] as String,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              StatusDot(
                ph['is_open'] == true
                    ? ph['status'] as String
                    : 'Fermé ou horaires non renseignés',
                color: ph['is_open'] == true
                    ? AppColors.success
                    : AppColors.textSecondary,
              ),
              const Spacer(),
              Text(
                '${offer['available']} en stock',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: LotInfo(
              offer['lot'] as Map<String, dynamic>?,
              compact: false,
              warn: nearExpiryOf(offer) != null,
            ),
          ),
          if (nearExpiryOf(offer) case final n?) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_busy_rounded,
                    color: AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Expire le ${n['expiry']}',
                      style: const TextStyle(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _reserve(context),
                  icon: const Icon(Icons.event_available_rounded, size: 19),
                  label: const Text('Réserver'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _reserve(context, buy: true),
                  icon: const Icon(Icons.shopping_bag_rounded, size: 19),
                  label: const Text('Acheter'),
                ),
              ),
            ],
          ),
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
            const Text(
              'Quantité',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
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
                  child: Text(
                    '$_qty',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton.outlined(
                  onPressed: _qty < widget.max
                      ? () => setState(() => _qty++)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Total : ${formatF(widget.price * _qty)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context, _qty),
              child: const Text('Continuer'),
            ),
          ],
        ),
      ),
    );
  }
}
