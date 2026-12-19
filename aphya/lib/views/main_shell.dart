import 'package:flutter/material.dart';

import '../components/app_nav.dart';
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

  static const List<NavItem> _tabs = [
    (icon: Icons.home_outlined, selected: Icons.home_rounded, label: 'Accueil'),
    (
      icon: Icons.folder_open_outlined,
      selected: Icons.folder_open_rounded,
      label: 'Aphya Core',
    ),
    (
      icon: Icons.medication_outlined,
      selected: Icons.medication_rounded,
      label: 'AphyaPharma',
    ),
    (
      icon: Icons.map_outlined,
      selected: Icons.map_rounded,
      label: 'Aphya Find',
    ),
    (
      icon: Icons.smart_toy_outlined,
      selected: Icons.smart_toy_rounded,
      label: 'Aphya Bot',
    ),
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
    return PopScope(
      // Le bouton retour ramène d'abord à l'accueil.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Scaffold(
        body: FadeIndexedStack(
          index: _index,
          children: [
            HomeView(onOpenTab: _open),
            const DossierView(),
            PharmaView(query: _query),
            const FindView(),
            const BotView(),
          ],
        ),
        bottomNavigationBar: AppNavigationBar(
          items: _tabs,
          index: _index,
          onChanged: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}
