import 'package:flutter/material.dart';

import '../../api/cart.dart';
import '../../components/page.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../orders/cart_view.dart';

/// Icône de chaque catégorie AphyaPharma (mêmes catégories que le site).
IconData categoryIcon(String key) => switch (key) {
  'douleur' => Icons.thermostat_rounded,
  'paludisme' => Icons.pest_control_rounded,
  'infections' => Icons.coronavirus_rounded,
  'respiratoire' => Icons.air_rounded,
  'digestion' => Icons.restaurant_rounded,
  'coeur' => Icons.monitor_heart_rounded,
  'diabete' => Icons.water_drop_rounded,
  'vitamines' => Icons.eco_rounded,
  'mere_enfant' => Icons.child_care_rounded,
  'peau' => Icons.clean_hands_rounded,
  'femme' => Icons.female_rounded,
  'materiel' => Icons.medical_services_rounded,
  _ => Icons.medication_rounded,
};

/// Ajoute un produit au panier et propose d'ouvrir le panier.
void addToCart(BuildContext context, Map<String, dynamic> p, {int quantity = 1}) {
  final cart = CartScope.read(context);
  final stockId = p['stock_id'] as int?;
  if (stockId == null) return;
  final before = cart.quantityOf(stockId);
  final now = cart.add(
    CartLine(
      stockId: stockId,
      name: p['name'] as String,
      molecule: (p['molecule'] ?? '') as String,
      price: p['price'] as num,
      pharmacyId: (p['pharmacy_id'] ?? 0) as int,
      pharmacy: (p['pharmacy'] ?? p['best_pharmacy'] ?? '') as String,
      rx: (p['rx'] ?? false) as bool,
      quantity: quantity,
      max: (p['available'] as int?) ?? Cart.maxPerItem,
    ),
  );
  final text = now == before
      ? 'Quantité maximale atteinte pour ${p['name']}.'
      : '${p['name']} ajouté au panier.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: SnackBarAction(
          label: 'Voir le panier',
          textColor: const Color(0xFF93C5FD),
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const CartView())),
        ),
      ),
    );
}

/// Carte produit de la grille, comme sur le site : visuel de catégorie,
/// « Sur ordonnance », catégorie, nom, molécule, prix et bouton Réserver.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    this.onOpen,
    this.showPharmacy = true,
  });

  final Map<String, dynamic> product;
  final VoidCallback? onOpen;
  final bool showPharmacy;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final rx = p['rx'] == true;
    final offers = (p['offers'] as int?) ?? 1;
    final inCart = CartScope.of(context).quantityOf((p['stock_id'] as int?) ?? -1);
    final radius = BorderRadius.circular(20);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1.55,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFEFF4FF), Color(0xFFE0E9FF)],
                  ),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        categoryIcon((p['cat'] ?? '') as String),
                        size: 40,
                        color: AppColors.primary.withValues(alpha: 0.75),
                      ),
                    ),
                    if (rx)
                      const Positioned(
                        left: 8,
                        top: 8,
                        child: _Badge('Sur ordonnance', AppColors.warning),
                      ),
                    if (inCart > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: _Badge('$inCart au panier', AppColors.primary),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ((p['cat_label'] ?? '') as String).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      p['name'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        height: 1.25,
                      ),
                    ),
                    if (((p['molecule'] ?? '') as String).isNotEmpty)
                      Text(
                        p['molecule'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    const Spacer(),
                    Text(
                      offers > 1 ? 'À partir de' : 'Prix',
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      formatF(p['price'] as num),
                      style: const TextStyle(
                        fontFamily: AppTheme.titleFont,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    if (showPharmacy)
                      Text(
                        offers > 1
                            ? '${p['best_pharmacy']} · $offers pharmacies'
                            : (p['best_pharmacy'] ?? p['pharmacy'] ?? '') as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: SizedBox(
                height: 40,
                child: FilledButton.icon(
                  onPressed: () => addToCart(context, p),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: AppTheme.bodyFont,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 17),
                  label: const Text('Réserver'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800),
    ),
  );
}

/// Grille de produits qui s'adapte à la largeur (2 colonnes sur téléphone,
/// 3 à 5 sur tablette).
class ProductGrid extends StatelessWidget {
  const ProductGrid({
    super.key,
    required this.items,
    this.onOpen,
    this.showPharmacy = true,
  });

  final List<Map<String, dynamic>> items;
  final void Function(Map<String, dynamic>)? onOpen;
  final bool showPharmacy;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final cols = Layout.columns(c.maxWidth, 168);
      final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: items.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: (c.maxWidth / cols) / 1.55 + 196 * scale,
        ),
        itemBuilder: (context, i) => ProductCard(
          product: items[i],
          showPharmacy: showPharmacy,
          onOpen: onOpen == null ? null : () => onOpen!(items[i]),
        ),
      );
    },
  );
}
