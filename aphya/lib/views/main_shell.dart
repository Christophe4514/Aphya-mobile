import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import 'bot/bot_view.dart';
import 'core/dossier_view.dart';
import 'find/find_view.dart';
import 'home/home_view.dart';
import 'pharma/pharma_view.dart';

/// Espace patient : les mêmes entrées que le menu du site
/// (Accueil, Aphya Core, AphyaPharma, Aphya Find, Aphya Bot).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _query = ValueNotifier<String>('');
  int _index = 0;

  static const _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Accueil'),
    (Icons.folder_open_outlined, Icons.folder_open_rounded, 'Aphya Core'),
    (Icons.medication_outlined, Icons.medication_rounded, 'AphyaPharma'),
    (Icons.map_outlined, Icons.map_rounded, 'Aphya Find'),
    (Icons.smart_toy_outlined, Icons.smart_toy_rounded, 'Aphya Bot'),
  ];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _open(int tab, {String? query}) {
    if (query != null) _query.value = query;
    setState(() => _index = tab);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeView(onOpenTab: _open),
          const DossierView(),
          PharmaView(query: _query),
          const FindView(),
          const BotView(),
        ],
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primarySoft,
          height: 66,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.textSecondary,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.textSecondary,
            ),
          ),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              for (final (icon, selected, label) in _tabs)
                NavigationDestination(
                  icon: Icon(icon),
                  selectedIcon: Icon(selected),
                  label: label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
