import 'package:flutter/material.dart';

/// Palette APHYA, identique à l'espace patient du site (patient_ui.css) :
/// bleu #2563EB, bleu nuit #1E3A8A, ardoise, rouge réservé à l'urgence.
abstract final class AppColors {
  // Marque
  static const Color primary = Color(0xFF2563EB);
  static const Color navy = Color(0xFF1E3A8A);
  static const Color primarySoft = Color(0xFFEFF4FF);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color ink = Color(0xFF0B1B3F);
  static const Color primaryLine = Color(0xFFBFDBFE);

  // Urgence et états
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerText = Color(0xFF991B1B);
  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFECFDF3);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFF7ED);

  // Suivi du cycle (corail) et période fertile (turquoise)
  static const Color coral = Color(0xFFF43F5E);
  static const Color coralSoft = Color(0xFFFFE4E8);
  static const Color coralDark = Color(0xFFE11D48);
  static const Color fertile = Color(0xFF14B8A6);

  // Surfaces
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);

  // Texte
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textBody = Color(0xFF334155);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textHint = Color(0xFF94A3B8);
}
