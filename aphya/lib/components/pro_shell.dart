import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

typedef ShellTab = ({IconData icon, IconData selected, String label, Widget page});

/// Barre d'onglets commune aux espaces professionnels (médecin, pharmacie).
class ProShell extends StatefulWidget {
  const ProShell({super.key, required this.tabs});

  final List<ShellTab> tabs;

  @override
  State<ProShell> createState() => _ProShellState();
}

class _ProShellState extends State<ProShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [for (final t in widget.tabs) t.page],
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primarySoft,
          height: 66,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (s) => TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: s.contains(WidgetState.selected) ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(
              color: s.contains(WidgetState.selected) ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              for (final t in widget.tabs)
                NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: t.label),
            ],
          ),
        ),
      ),
    );
  }
}

/// En-tête simple d'un onglet (titre + action à droite).
class TabHeader extends StatelessWidget {
  const TabHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 14, 8, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        ),
        ?trailing,
      ],
    ),
  );
}
