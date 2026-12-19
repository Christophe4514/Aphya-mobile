import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Informations du lot (traçabilité), identiques au site :
/// n° de lot, licence de fabrication, dates de fabrication et d'expiration.
///
/// `lot` vient de l'API (`lot_json` côté serveur) :
/// {batch, manufacturing_license, manufacturing_date, expiry_label, complete}.
class LotInfo extends StatelessWidget {
  const LotInfo(
    this.lot, {
    super.key,
    this.compact = true,
    this.forPatient = true,
    this.warn = false,
  });

  final Map<String, dynamic>? lot;

  /// Une ligne (listes) ou un tableau de 4 lignes (fiches).
  final bool compact;

  /// Le patient ne voit pas le rappel « à compléter » destiné à la pharmacie.
  final bool forPatient;

  /// Date d'expiration en orange (péremption proche).
  final bool warn;

  String _v(String key) => ((lot?[key] ?? '') as String).trim();

  @override
  Widget build(BuildContext context) {
    final batch = _v('batch');
    final license = _v('manufacturing_license');
    final made = _v('manufacturing_date');
    final expiry = _v('expiry_label');
    final complete = lot?['complete'] == true;
    if (compact) {
      final parts = [
        batch.isEmpty ? 'Lot non renseigné' : 'Lot $batch',
        if (license.isNotEmpty) 'Lic. $license',
        if (made.isNotEmpty) 'Fab. $made',
        if (expiry.isNotEmpty) 'Exp. $expiry',
      ];
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          Text(
            parts.join(' · '),
            style: TextStyle(
              color: warn ? AppColors.warning : AppColors.textSecondary,
              fontSize: 12,
              fontWeight: warn ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          if (!complete && !forPatient)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Infos du lot à compléter',
                style: TextStyle(
                  color: AppColors.warning,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      );
    }
    Widget row(
      IconData icon,
      String label,
      String value, {
      bool alert = false,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            icon,
            size: 17,
            color: alert ? AppColors.warning : AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            value.isEmpty ? '—' : value,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: alert ? AppColors.warning : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
    return Column(
      children: [
        row(Icons.qr_code_2_rounded, 'N° de lot', batch),
        row(Icons.verified_outlined, 'Licence de fabrication', license),
        row(Icons.factory_outlined, 'Fabrication', made),
        row(Icons.event_rounded, 'Expiration', expiry, alert: warn),
      ],
    );
  }
}
