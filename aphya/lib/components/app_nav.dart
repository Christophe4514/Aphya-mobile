import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Comme un IndexedStack (chaque onglet garde son état et sa position),
/// mais l'onglet choisi apparaît en fondu avec un léger glissement vers le haut.
class FadeIndexedStack extends StatelessWidget {
  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      for (final (i, child) in children.indexed)
        _FadePage(active: i == index, child: child),
    ],
  );
}

class _FadePage extends StatelessWidget {
  const _FadePage({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !active,
    child: ExcludeFocus(
      excluding: !active,
      child: ExcludeSemantics(
        excluding: !active,
        // Le fondu tourne ici ; les animations de l'onglet masqué sont, elles, en pause.
        child: AnimatedOpacity(
          opacity: active ? 1 : 0,
          duration: Duration(milliseconds: active ? 260 : 120),
          curve: Curves.easeOutCubic,
          child: AnimatedSlide(
            offset: active ? Offset.zero : const Offset(0, 0.015),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: TickerMode(enabled: active, child: child),
          ),
        ),
      ),
    ),
  );
}

typedef NavItem = ({IconData icon, IconData selected, String label});

/// Barre d'onglets du bas, commune à tous les espaces.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: const Border(top: BorderSide(color: AppColors.border)),
      boxShadow: [
        BoxShadow(
          color: AppColors.navy.withValues(alpha: 0.05),
          blurRadius: 16,
          offset: const Offset(0, -4),
        ),
      ],
    ),
    child: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: onChanged,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      animationDuration: const Duration(milliseconds: 350),
      destinations: [
        for (final item in items)
          NavigationDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.selected),
            label: item.label,
            tooltip: '',
          ),
      ],
    ),
  );
}
