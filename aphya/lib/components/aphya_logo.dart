import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Logo Aphya : pastille bleue à croix blanche + mot « APHYA ».
class AphyaLogo extends StatelessWidget {
  const AphyaLogo({super.key, this.size = 40});

  /// Diamètre de la pastille ; le texte suit proportionnellement.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Aphya',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AphyaMark(size: size),
          SizedBox(width: size * 0.28),
          Text(
            'APHYA',
            style: TextStyle(
              color: AppColors.accent,
              fontSize: size * 0.8,
              fontWeight: FontWeight.w800,
              letterSpacing: size * 0.03,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class AphyaMark extends StatelessWidget {
  const AphyaMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final armLength = size * 0.56;
    final armWidth = size * 0.24;
    final arm = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(armWidth * 0.3),
    );

    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.brandBlue,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(width: armLength, height: armWidth, decoration: arm),
          Container(width: armWidth, height: armLength, decoration: arm),
        ],
      ),
    );
  }
}
