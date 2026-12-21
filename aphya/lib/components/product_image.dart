import 'package:flutter/material.dart';

import '../api/api_config.dart';
import '../utils/app_colors.dart';

/// Adresse complète d'une photo envoyée par le serveur (souvent « /media/… »).
String productImageUrl(Object? raw) {
  final s = (raw ?? '').toString().trim();
  if (s.isEmpty) return '';
  if (s.startsWith('http://') || s.startsWith('https://')) return s;
  return '${ApiConfig.baseUrl}${s.startsWith('/') ? '' : '/'}$s';
}

/// Photo de produit qui remplit sa boîte, quelle que soit sa taille d'origine :
/// recadrée (BoxFit.cover), centrée, sur fond neutre. Sans photo, ou si elle
/// ne se charge pas, une icône prend sa place : la boîte garde la même taille.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.url,
    this.icon = Icons.medication_rounded,
    this.iconSize = 34,
  });

  final String? url;
  final IconData icon;
  final double iconSize;

  Widget _placeholder() => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEFF4FF), Color(0xFFE0E9FF)],
      ),
    ),
    child: Center(
      child: Icon(
        icon,
        size: iconSize,
        color: AppColors.primary.withValues(alpha: 0.75),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final src = productImageUrl(url);
    if (src.isEmpty) return SizedBox.expand(child: _placeholder());
    return SizedBox.expand(
      child: ColoredBox(
        color: const Color(0xFFF1F5F9),
        child: Image.network(
          src,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => _placeholder(),
          frameBuilder: (context, child, frame, sync) => sync
              ? child
              : AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: const Duration(milliseconds: 220),
                  child: child,
                ),
        ),
      ),
    );
  }
}

/// Petite vignette carrée et arrondie (listes, panier, stock).
class ProductThumb extends StatelessWidget {
  const ProductThumb({
    super.key,
    required this.url,
    this.size = 44,
    this.icon = Icons.medication_rounded,
  });

  final String? url;
  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.25),
      border: Border.all(color: AppColors.border),
    ),
    child: ProductImage(url: url, icon: icon, iconSize: size * 0.45),
  );
}
