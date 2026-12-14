import 'package:flutter/material.dart';

/// Palette Aphya, relevée sur la maquette « connexion et accueil ».
abstract final class AppColors {
  // Marque
  static const Color navy = Color(0xFF0B1B3A);
  static const Color navySoft = Color(0xFF1E2D4D);
  static const Color brandBlue = Color(0xFF2196F3); // croix du logo
  static const Color accent = Color(
    0xFFF59E0B,
  ); // « APHYA », avatar, groupe sanguin

  // Actions
  static const Color primary = Color(0xFF1D5FD1);
  static const Color primarySoft = Color(0xFFE7EFFD);

  // États / catégories
  static const Color danger = Color(0xFFC62828);
  static const Color dangerSoft = Color(0xFFFCE9E9);
  static const Color dangerText = Color(0xFF8B1A1A);
  static const Color success = Color(0xFF1E8E5A);
  static const Color successSoft = Color(0xFFE3F4EC);
  static const Color warning = Color(0xFFB26A00);
  static const Color warningSoft = Color(0xFFFDF1DC);

  // Surfaces
  static const Color background = Color(0xFFF1F5FA);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF3F6FA);
  static const Color border = Color(0xFFDCE1EA);

  // Texte
  static const Color textPrimary = Color(0xFF0B1B3A);
  static const Color textSecondary = Color(0xFF5B6478);
  static const Color textHint = Color(0xFF8A93A6);
}
