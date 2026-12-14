import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';

/// Classe utilitaire pour gérer la responsivité dans toute l'application
class AppResponsive {
  // Breakpoints personnalisés pour l'application
  static const double mobileBreakpoint = 450;
  static const double tabletBreakpoint = 800;
  static const double desktopBreakpoint = 1200;

  /// Vérifie si l'écran est de taille mobile
  static bool isMobile(BuildContext context) {
    return ResponsiveBreakpoints.of(context).isMobile;
  }

  /// Vérifie si l'écran est de taille tablette
  static bool isTablet(BuildContext context) {
    return ResponsiveBreakpoints.of(context).isTablet;
  }

  /// Vérifie si l'écran est de taille desktop
  static bool isDesktop(BuildContext context) {
    return ResponsiveBreakpoints.of(context).isDesktop;
  }

  /// Retourne une valeur en fonction de la taille de l'écran
  static T getValue<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop(context) && desktop != null) {
      return desktop;
    }
    if (isTablet(context) && tablet != null) {
      return tablet;
    }
    return mobile;
  }

  /// Padding adaptatif horizontal
  static double getHorizontalPadding(BuildContext context) {
    return getValue(context, mobile: 16.0, tablet: 32.0, desktop: 48.0);
  }

  /// Padding adaptatif vertical
  static double getVerticalPadding(BuildContext context) {
    return getValue(context, mobile: 16.0, tablet: 24.0, desktop: 32.0);
  }

  /// Taille de texte adaptative pour les titres
  static double getTitleFontSize(BuildContext context) {
    return getValue(context, mobile: 24.0, tablet: 28.0, desktop: 32.0);
  }

  /// Taille de texte adaptative pour les sous-titres
  static double getSubtitleFontSize(BuildContext context) {
    return getValue(context, mobile: 18.0, tablet: 20.0, desktop: 22.0);
  }

  /// Taille de texte adaptative pour le corps
  static double getBodyFontSize(BuildContext context) {
    return getValue(context, mobile: 16.0, tablet: 17.0, desktop: 18.0);
  }

  /// Hauteur du logo adaptative
  static double getLogoHeight(BuildContext context) {
    return getValue(context, mobile: 180.0, tablet: 220.0, desktop: 260.0);
  }

  /// Largeur maximale du contenu
  static double getMaxContentWidth(BuildContext context) {
    return getValue(
      context,
      mobile: double.infinity,
      tablet: 600.0,
      desktop: 800.0,
    );
  }

  /// Card elevation adaptative
  static double getCardElevation(BuildContext context) {
    return getValue(context, mobile: 2.0, tablet: 3.0, desktop: 4.0);
  }

  /// Border radius adaptatif pour les cards
  static double getCardBorderRadius(BuildContext context) {
    return getValue(context, mobile: 12.0, tablet: 14.0, desktop: 16.0);
  }

  /// Border radius adaptatif pour les boutons
  static double getButtonBorderRadius(BuildContext context) {
    return getValue(context, mobile: 8.0, tablet: 10.0, desktop: 12.0);
  }

  /// Padding adaptatif pour les boutons
  static EdgeInsets getButtonPadding(BuildContext context) {
    return getValue(
      context,
      mobile: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      tablet: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
      desktop: const EdgeInsets.symmetric(horizontal: 48, vertical: 20),
    );
  }

  /// Espacement entre éléments
  static double getSpacing(BuildContext context) {
    return getValue(context, mobile: 16.0, tablet: 20.0, desktop: 24.0);
  }

  /// Espacement petit entre éléments
  static double getSmallSpacing(BuildContext context) {
    return getValue(context, mobile: 8.0, tablet: 10.0, desktop: 12.0);
  }

  /// Espacement large entre éléments
  static double getLargeSpacing(BuildContext context) {
    return getValue(context, mobile: 24.0, tablet: 32.0, desktop: 40.0);
  }

  /// Taille des icônes
  static double getIconSize(BuildContext context) {
    return getValue(context, mobile: 24.0, tablet: 28.0, desktop: 32.0);
  }

  /// Configuration des breakpoints pour ResponsiveFramework
  static List<Breakpoint> get breakpoints => [
    const Breakpoint(start: 0, end: mobileBreakpoint, name: MOBILE),
    const Breakpoint(
      start: mobileBreakpoint + 1,
      end: tabletBreakpoint,
      name: TABLET,
    ),
    const Breakpoint(
      start: tabletBreakpoint + 1,
      end: desktopBreakpoint,
      name: DESKTOP,
    ),
    const Breakpoint(
      start: desktopBreakpoint + 1,
      end: double.infinity,
      name: '4K',
    ),
  ];
}

/// Extension sur BuildContext pour accès facile aux valeurs responsive
extension ResponsiveExtension on BuildContext {
  bool get isMobile => AppResponsive.isMobile(this);
  bool get isTablet => AppResponsive.isTablet(this);
  bool get isDesktop => AppResponsive.isDesktop(this);

  double get horizontalPadding => AppResponsive.getHorizontalPadding(this);
  double get verticalPadding => AppResponsive.getVerticalPadding(this);
  double get spacing => AppResponsive.getSpacing(this);
  double get smallSpacing => AppResponsive.getSmallSpacing(this);
  double get largeSpacing => AppResponsive.getLargeSpacing(this);

  double get titleFontSize => AppResponsive.getTitleFontSize(this);
  double get subtitleFontSize => AppResponsive.getSubtitleFontSize(this);
  double get bodyFontSize => AppResponsive.getBodyFontSize(this);

  double get logoHeight => AppResponsive.getLogoHeight(this);
  double get maxContentWidth => AppResponsive.getMaxContentWidth(this);
  double get cardElevation => AppResponsive.getCardElevation(this);
  double get cardBorderRadius => AppResponsive.getCardBorderRadius(this);
  double get buttonBorderRadius => AppResponsive.getButtonBorderRadius(this);
  EdgeInsets get buttonPadding => AppResponsive.getButtonPadding(this);
  double get iconSize => AppResponsive.getIconSize(this);
}
