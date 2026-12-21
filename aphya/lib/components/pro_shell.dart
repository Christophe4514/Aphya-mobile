import 'package:flutter/material.dart';

import 'logout_dialog.dart';

import '../api/session.dart';
import '../models/user_role.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import '../views/me/devices_view.dart';
import '../views/me/help_view.dart';
import '../views/me/invite_view.dart';
import '../views/messages/messages_view.dart';
import '../views/profile/notifications_view.dart';
import '../views/profile/profile_view.dart';
import 'page.dart';
import 'app_nav.dart';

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
      child: AdaptiveShell(
        items: [
          for (final t in widget.tabs)
            (icon: t.icon, selected: t.selected, label: t.label),
        ],
        index: _index,
        onChanged: (i) => setState(() => _index = i),
        children: [for (final t in widget.tabs) t.page],
      ),
    );
  }
}

/// En-tête d'un onglet, comme WhatsApp : menu « ⋯ » à gauche, actions rondes
/// à droite, puis le grand titre. Commun à tous les espaces.
class TabHeader extends StatelessWidget {
  const TabHeader(
    this.title, {
    super.key,
    this.trailing,
    this.actions = const [],
    this.menu = const [],
    this.eyebrow,
    this.padded = true,
  });

  final String title;

  /// Conservé pour compatibilité : n'est plus affiché (moins de texte).
  final String? eyebrow;

  /// Action à droite (bouton texte ou icône).
  final Widget? trailing;

  /// Boutons ronds à droite (panier, notifications, +…).
  final List<Widget> actions;

  /// Entrées propres à l'onglet, ajoutées en tête du menu « ⋯ ».
  final List<MenuEntry> menu;

  /// Faux si la liste qui contient l'en-tête a déjà ses marges latérales.
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final g = padded ? Layout.gutter(context) : 0.0;
    final right = [?trailing, ...actions];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        g,
        MediaQuery.paddingOf(context).top + 10,
        g,
        10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AccountMenu(extra: menu),
              const Spacer(),
              for (final (i, w) in right.indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                w,
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppTheme.titleFont,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              height: 1.1,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}

typedef MenuEntry = ({IconData icon, String label, VoidCallback onTap});

/// Menu « ⋯ » : notifications, messages, profil et déconnexion,
/// plus les entrées propres à l'écran.
class AccountMenu extends StatelessWidget {
  const AccountMenu({super.key, this.extra = const []});

  final List<MenuEntry> extra;

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final role = session.user?.role;
    void push(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    final entries = <MenuEntry>[
      ...extra,
      (
        icon: Icons.notifications_none_rounded,
        label: 'Notifications',
        onTap: () => push(const NotificationsView()),
      ),
      if (role == UserRole.patient || role == UserRole.doctor)
        (
          icon: Icons.forum_outlined,
          label: role == UserRole.patient ? 'Mes médecins' : 'Mes patients',
          onTap: () => push(const MessagesView()),
        ),
      (
        icon: Icons.person_outline_rounded,
        label: 'Mon profil',
        onTap: () => push(const ProfileView()),
      ),
      (
        icon: Icons.devices_rounded,
        label: 'Appareils connectés',
        onTap: () => push(const DevicesView()),
      ),
      (
        icon: Icons.help_outline_rounded,
        label: 'Aide et commentaires',
        onTap: () => push(const HelpView()),
      ),
      (
        icon: Icons.person_add_alt_1_outlined,
        label: 'Inviter un contact',
        onTap: () => push(const InviteView()),
      ),
      (
        icon: Icons.logout_rounded,
        label: 'Se déconnecter',
        onTap: () => confirmLogout(context),
      ),
    ];
    return PopupMenuButton<int>(
      tooltip: 'Menu',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (i) => entries[i].onTap(),
      itemBuilder: (_) => [
        for (final (i, e) in entries.indexed) ...[
          if (e.label == 'Se déconnecter') const PopupMenuDivider(),
          PopupMenuItem(
            value: i,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    e.label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: e.label == 'Se déconnecter'
                          ? AppColors.danger
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  e.icon,
                  size: 20,
                  color: e.label == 'Se déconnecter'
                      ? AppColors.danger
                      : AppColors.textBody,
                ),
              ],
            ),
          ),
        ],
      ],
      child: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: AppColors.surfaceMuted,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.more_horiz_rounded,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
