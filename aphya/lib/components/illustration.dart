import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../utils/app_colors.dart';

/// Illustration SVG livrée avec l'application (assets/illustrations/…).
///
/// Tout est en local : aucune image n'est téléchargée. Si le fichier manque
/// (ou ne se lit pas), une icône Material dans un rond coloré la remplace.
class Illustration extends StatelessWidget {
  const Illustration(
    this.name, {
    super.key,
    this.size = 200,
    this.folder = '',
    this.fallback,
    this.color = AppColors.primary,
  });

  /// Nom du fichier sans « .svg » (ex. « privacy », « welcome »).
  final String name;

  /// Sous-dossier (« icons », « symptoms ») ou vide.
  final String folder;
  final double size;
  final IconData? fallback;
  final Color color;

  /// Icône de remplacement selon le nom, si aucune n'est donnée.
  static IconData iconFor(String name) =>
      _icons[name] ?? Icons.health_and_safety_rounded;

  static const _icons = <String, IconData>{
    // Écrans
    'welcome': Icons.waving_hand_rounded,
    'privacy': Icons.shield_rounded,
    'conceive': Icons.favorite_rounded,
    'cycle': Icons.autorenew_rounded,
    'chart': Icons.show_chart_rounded,
    'calendar': Icons.calendar_month_rounded,
    'pregnancy': Icons.pregnant_woman_rounded,
    'checkup': Icons.monitor_heart_rounded,
    'bell': Icons.notifications_active_rounded,
    'doctor': Icons.medical_services_rounded,
    'documents': Icons.description_rounded,
    'pharmacy': Icons.local_pharmacy_rounded,
    'blood': Icons.bloodtype_rounded,
    'emergency': Icons.emergency_rounded,
    'warning': Icons.info_rounded,
    'patient': Icons.person_rounded,
    'professional': Icons.badge_rounded,
    // Icônes de la grille « Que souhaitez-vous ? »
    'test': Icons.science_rounded,
    'baby': Icons.child_friendly_rounded,
    'body': Icons.accessibility_new_rounded,
    'scale': Icons.monitor_weight_rounded,
    'drop': Icons.water_drop_rounded,
    'pill': Icons.medication_rounded,
    'capsule': Icons.medication_liquid_rounded,
    'folder': Icons.folder_shared_rounded,
    'heart': Icons.favorite_rounded,
    'rx': Icons.receipt_long_rounded,
    'chat': Icons.chat_rounded,
    'box': Icons.inventory_2_rounded,
    'cash': Icons.point_of_sale_rounded,
    'cart': Icons.shopping_cart_rounded,
    'phone': Icons.phone_iphone_rounded,
    'team': Icons.groups_rounded,
    // Symptômes
    'crampes': Icons.bolt_rounded,
    'tete': Icons.psychology_alt_rounded,
    'ballonnements': Icons.bubble_chart_rounded,
    'seins': Icons.favorite_border_rounded,
    'acne': Icons.face_retouching_natural_rounded,
    'fatigue': Icons.bedtime_rounded,
    'nausees': Icons.sick_rounded,
    'dos': Icons.airline_seat_recline_normal_rounded,
    'envies': Icons.icecream_rounded,
    'insomnie': Icons.nights_stay_rounded,
    'vertiges': Icons.cyclone_rounded,
    'diarrhee': Icons.wc_rounded,
    'none': Icons.block_rounded,
  };

  String get path => folder.isEmpty
      ? 'assets/illustrations/$name.svg'
      : 'assets/illustrations/$folder/$name.svg';

  Widget _fallback(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: 0.10),
    ),
    alignment: Alignment.center,
    child: Icon(fallback ?? iconFor(name), size: size * 0.46, color: color),
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: SvgPicture.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      placeholderBuilder: (_) => SizedBox(width: size, height: size),
      errorBuilder: (context, error, stack) => _fallback(context),
    ),
  );
}
