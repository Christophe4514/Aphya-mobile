import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'utils/app_theme.dart';
import 'utils/responsive.dart';
import 'views/auth/login_view.dart';

void main() {
  runApp(const AphyaApp());
}

class AphyaApp extends StatelessWidget {
  const AphyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aphya',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) => ResponsiveBreakpoints.builder(
        breakpoints: AppResponsive.breakpoints,
        child: child!,
      ),
      home: const LoginView(),
    );
  }
}
