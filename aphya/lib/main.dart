import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'api/session.dart';
import 'components/aphya_logo.dart';
import 'models/user_role.dart';
import 'utils/app_theme.dart';
import 'utils/responsive.dart';
import 'views/auth/login_view.dart';
import 'views/doctor/doctor_views.dart';
import 'views/main_shell.dart';
import 'views/onboarding/onboarding_view.dart';
import 'views/pharmacy/pharmacy_views.dart';
import 'views/pro/pro_home_view.dart';

void main() {
  runApp(AphyaApp(session: Session()..restore()));
}

class AphyaApp extends StatelessWidget {
  const AphyaApp({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: session,
      child: MaterialApp(
        title: 'APHYA',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        builder: (context, child) => ResponsiveBreakpoints.builder(
          breakpoints: AppResponsive.breakpoints,
          child: child!,
        ),
        home: const _Gate(),
      ),
    );
  }
}

/// Choisit l'écran selon la session : connexion, espace patient ou espace professionnel.
class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    if (session.isRestoring) {
      return const Scaffold(body: Center(child: AphyaLogo(size: 34)));
    }
    final user = session.user;
    if (user == null) return const LoginView();
    return switch (user.role) {
      UserRole.patient => const MainShell(),
      UserRole.doctor || UserRole.pharmacy when !user.isApproved =>
        const OnboardingView(),
      UserRole.doctor => const DoctorShell(),
      UserRole.pharmacy => const PharmacyShell(),
      UserRole.bloodBank || UserRole.emergency => const ProHomeView(),
    };
  }
}
