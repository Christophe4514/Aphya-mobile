import 'package:flutter/material.dart';

/// Palette APHYA, identique au site : blanc, ardoise, bleu #435ebe / #2f3f8f,
/// rouge réservé à l'urgence.
abstract final class AppColors {
  // Marque
  static const Color primary = Color(0xFF435EBE);
  static const Color navy = Color(0xFF2F3F8F);
  static const Color primarySoft = Color(0xFFEEF2FF);
  static const Color primaryLine = Color(0xFFC7D0EE);

  // Urgence et états
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerText = Color(0xFF991B1B);
  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFECFDF3);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFF7ED);

  // Surfaces
  static const Color background = Color(0xFFF5F7FB);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);

  // Texte
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textBody = Color(0xFF334155);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textHint = Color(0xFF94A3B8);
}
