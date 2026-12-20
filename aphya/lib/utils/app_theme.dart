import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const String bodyFont = 'PlusJakartaSans';
  static const String titleFont = 'Outfit';
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(14));

  static OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: _radius,
        borderSide: BorderSide(color: color, width: width),
      );

  static InputDecorationTheme get _inputs => InputDecorationTheme(
    filled: true,
    fillColor: AppColors.surface,
    hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 15),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: _border(AppColors.border),
    enabledBorder: _border(AppColors.border),
    focusedBorder: _border(AppColors.primary, 1.5),
    errorBorder: _border(AppColors.danger),
    focusedErrorBorder: _border(AppColors.danger, 1.5),
  );

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: bodyFont,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.surface,
        error: AppColors.danger,
      ),
      scaffoldBackgroundColor: AppColors.background,
    );

    return base
        .copyWith(
          textTheme: base.textTheme.apply(
            bodyColor: AppColors.textPrimary,
            displayColor: AppColors.textPrimary,
            fontFamily: bodyFont,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            elevation: 0,
            scrolledUnderElevation: 0.5,
            centerTitle: false,
            titleTextStyle: TextStyle(
              fontFamily: titleFont,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(64, 52),
              shape: const RoundedRectangleBorder(borderRadius: _radius),
              textStyle: const TextStyle(
                fontFamily: bodyFont,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size(64, 48),
              side: const BorderSide(color: AppColors.border),
              shape: const RoundedRectangleBorder(borderRadius: _radius),
              textStyle: const TextStyle(
                fontFamily: bodyFont,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontFamily: bodyFont,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          snackBarTheme: SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textPrimary,
            insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            contentTextStyle: const TextStyle(
              fontFamily: bodyFont,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          dividerTheme: const DividerThemeData(
            color: AppColors.border,
            space: 1,
          ),
          // Transitions douces : la page glisse légèrement et apparaît en fondu.
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: SoftSlidePageTransitionsBuilder(),
              TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
              TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
              TargetPlatform.linux: SoftSlidePageTransitionsBuilder(),
              TargetPlatform.windows: SoftSlidePageTransitionsBuilder(),
              TargetPlatform.fuchsia: SoftSlidePageTransitionsBuilder(),
            },
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            indicatorColor: AppColors.primarySoft,
            indicatorShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            height: 68,
            elevation: 0,
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => TextStyle(
                fontFamily: bodyFont,
                fontSize: 10.5,
                // Même graisse dans les deux états : le libellé garde sa largeur.
                fontWeight: FontWeight.w700,
                color: states.contains(WidgetState.selected)
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                size: 24,
                color: states.contains(WidgetState.selected)
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
            ),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: AppColors.surface,
            selectedColor: AppColors.primary,
            disabledColor: AppColors.surfaceMuted,
            checkmarkColor: Colors.white,
            showCheckmark: false,
            side: WidgetStateBorderSide.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.selected)
                    ? AppColors.primary
                    : AppColors.border,
              ),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            labelStyle: const TextStyle(
              fontFamily: bodyFont,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textBody,
            ),
            secondaryLabelStyle: const TextStyle(
              fontFamily: bodyFont,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          ),
          segmentedButtonTheme: SegmentedButtonThemeData(
            style: ButtonStyle(
              visualDensity: VisualDensity.standard,
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              side: const WidgetStatePropertyAll(
                BorderSide(color: AppColors.border),
              ),
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? AppColors.primary
                    : AppColors.surface,
              ),
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? Colors.white
                    : AppColors.textBody,
              ),
              iconColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? Colors.white
                    : AppColors.textBody,
              ),
              textStyle: const WidgetStatePropertyAll(
                TextStyle(
                  fontFamily: bodyFont,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          floatingActionButtonTheme: FloatingActionButtonThemeData(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 2,
            highlightElevation: 4,
            extendedTextStyle: const TextStyle(
              fontFamily: bodyFont,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          progressIndicatorTheme: const ProgressIndicatorThemeData(
            color: AppColors.primary,
            linearTrackColor: AppColors.primarySoft,
          ),
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            showDragHandle: true,
            dragHandleColor: AppColors.border,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
          ),
          dialogTheme: DialogThemeData(
            backgroundColor: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            titleTextStyle: const TextStyle(
              fontFamily: titleFont,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          datePickerTheme: DatePickerThemeData(
            backgroundColor: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            headerBackgroundColor: AppColors.primary,
            headerForegroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            dayStyle: const TextStyle(
              fontFamily: bodyFont,
              fontWeight: FontWeight.w600,
            ),
            todayBorder: const BorderSide(color: AppColors.primary),
            cancelButtonStyle: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            confirmButtonStyle: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
          ),
          timePickerTheme: TimePickerThemeData(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
          ),
          listTileTheme: const ListTileThemeData(
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            titleTextStyle: TextStyle(
              fontFamily: bodyFont,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            subtitleTextStyle: TextStyle(
              fontFamily: bodyFont,
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
        )
        .copyWith(inputDecorationTheme: _inputs);
  }
}

/// Transition maison : la nouvelle page arrive d'un léger glissement
/// vers la gauche avec un fondu ; l'ancienne recule à peine.
class SoftSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const SoftSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Réglage « réduire les animations » : la page s'affiche sans mouvement.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
    );
    return SlideTransition(
      position: Tween(
        begin: Offset.zero,
        end: const Offset(-0.06, 0),
      ).animate(exit),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).animate(enter),
          // Léger zoom d'arrivée (0,97 → 1), comme les apps sociales.
          child: ScaleTransition(
            scale: Tween(begin: 0.97, end: 1.0).animate(enter),
            child: child,
          ),
        ),
      ),
    );
  }
}
