import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api_config.dart';
import '../../api/session.dart';
import '../../components/menu_list.dart';
import '../../components/page.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../find/find_view.dart';
import '../messages/messages_view.dart';
import '../profile/notifications_view.dart';

/// Onglet « Moi » : identité, raccourcis, compte et déconnexion.
class MeView extends StatelessWidget {
  const MeView({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final user = session.user;
    if (user == null) return const SizedBox.shrink();
    void push(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    return PageList(
      top: 0,
      children: [
        AppCard(
          child: Row(
            children: [
              InitialsAvatar(user.initials, size: 58),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        fontFamily: AppTheme.titleFont,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      [user.role.label, if (user.phone.isNotEmpty) user.phone].join(' · '),
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        MenuGroup(
          items: [
            MenuItem(Icons.notifications_rounded, 'Notifications',
                onTap: () => push(const NotificationsView())),
            MenuItem(Icons.forum_rounded, 'Messages',
                color: AppColors.success, onTap: () => push(const MessagesView())),
            MenuItem(Icons.near_me_rounded, 'Aphya Find',
                subtitle: 'Pharmacies proches',
                onTap: () => push(const FindView(standalone: true))),
          ],
        ),
        MenuGroup(
          title: 'Compte',
          items: [
            if (user.email.isNotEmpty)
              MenuItem(Icons.mail_outline_rounded, user.email, color: AppColors.textSecondary),
            if (user.bloodType.isNotEmpty)
              MenuItem(Icons.bloodtype_rounded, 'Groupe ${user.bloodType}', color: AppColors.danger),
            MenuItem(
              Icons.manage_accounts_rounded,
              'Modifier mon profil',
              subtitle: 'Sur le site',
              onTap: () => launchUrl(
                Uri.parse('${ApiConfig.baseUrl}/profile/'),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        MenuGroup(
          items: [
            MenuItem(Icons.logout_rounded, 'Se déconnecter',
                color: AppColors.danger, onTap: session.logout, trailing: const SizedBox.shrink()),
          ],
        ),
      ],
    );
  }
}
