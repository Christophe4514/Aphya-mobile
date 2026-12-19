import 'package:flutter/material.dart';

import '../utils/app_theme.dart';
import 'app_nav.dart';
import 'ui.dart';

typedef ShellTab = ({
  IconData icon,
  IconData selected,
  String label,
  Widget page,
});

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
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Scaffold(
        body: FadeIndexedStack(
          index: _index,
          children: [for (final t in widget.tabs) t.page],
        ),
        bottomNavigationBar: AppNavigationBar(
          items: [
            for (final t in widget.tabs)
              (icon: t.icon, selected: t.selected, label: t.label),
          ],
          index: _index,
          onChanged: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}

/// En-tête d'un onglet : petit titre de rubrique, grand titre, action à droite.
class TabHeader extends StatelessWidget {
  const TabHeader(
    this.title, {
    super.key,
    this.trailing,
    this.eyebrow,
    this.padded = true,
  });

  final String title;
  final String? eyebrow;
  final Widget? trailing;

  /// Faux si la liste qui contient l'en-tête a déjà ses marges latérales.
  final bool padded;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      padded ? 16 : 2,
      MediaQuery.paddingOf(context).top + 16,
      padded ? 8 : 0,
      12,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Eyebrow(eyebrow!),
                const SizedBox(height: 4),
              ],
              Text(
                title,
                style: const TextStyle(
                  fontFamily: AppTheme.titleFont,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}
