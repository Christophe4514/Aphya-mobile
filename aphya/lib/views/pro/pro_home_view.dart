import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/ui.dart';
import '../../models/user_role.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../emergency/emergency_view.dart';
import '../profile/notifications_view.dart';
import '../profile/profile_view.dart';

/// Tableau de bord des médecins, pharmacies et banques de sang :
/// les mêmes chiffres que sur le site, en lecture.
class ProHomeView extends StatelessWidget {
  const ProHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final user = session.user!;
    final (icon, hint) = switch (user.role) {
      UserRole.doctor => (
        Icons.medical_services_outlined,
        'Rédigez une ordonnance depuis l’onglet Ordonnances.',
      ),
      UserRole.pharmacy => (
        Icons.storefront_outlined,
        'Traitez les commandes, encaissez et gérez vos lots depuis les onglets.',
      ),
      UserRole.bloodBank => (
        Icons.bloodtype_outlined,
        'La mise à jour des poches se fait pour l’instant sur le site.',
      ),
      UserRole.emergency => (Icons.emergency_outlined, ''),
      UserRole.patient => (Icons.person_outline, ''),
    };
    return Scaffold(
      body: ApiLoader(
        load: () => session.api.get('pro/home/'),
        builder: (context, data, reload) {
          final stats = listOf(data['stats']);
          final items = listOf(data['items']);
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.paddingOf(context).top + 12,
                  16,
                  22,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.navy],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AphyaLogo(size: 24, light: true),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Notifications',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NotificationsView(),
                            ),
                          ),
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            color: Colors.white,
                          ),
                        ),
                        InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ProfileView(),
                            ),
                          ),
                          child: InitialsAvatar(
                            user.initials,
                            size: 38,
                            light: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      '${data['greeting']}, ${data['role_label']}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data['name'] as String,
                      style: const TextStyle(
                        fontFamily: AppTheme.titleFont,
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (data['is_approved'] != true) ...[
                      const AppCard(
                        color: AppColors.warningSoft,
                        child: Text(
                          "Votre compte est en cours de vérification par l'équipe APHYA.",
                          style: TextStyle(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    LayoutBuilder(
                      builder: (context, c) {
                        final w = (c.maxWidth - 10) / 2;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final s in stats)
                              SizedBox(
                                width: w,
                                child: AppCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${s['value']}',
                                        style: const TextStyle(
                                          fontFamily: AppTheme.titleFont,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        s['label'] as String,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    if (user.role == UserRole.emergency) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EmergencyProfileView(),
                          ),
                        ),
                        icon: const Icon(Icons.badge_outlined),
                        label: const Text('Profil et disponibilité du service'),
                      ),
                    ],
                    SectionTitle(data['items_title'] as String),
                    if (items.isEmpty)
                      EmptyState(
                        icon: icon,
                        title: 'Rien pour le moment',
                        message: data['hint'] as String?,
                      )
                    else
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (final (i, it) in items.indexed) ...[
                              if (i > 0) const Divider(),
                              ListTile(
                                title: Text(
                                  it['title'] as String,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  [it['subtitle'], it['meta']]
                                      .where((s) => (s as String).isNotEmpty)
                                      .join(' · '),
                                ),
                                trailing: (it['badge'] as String).isEmpty
                                    ? null
                                    : StatusDot(
                                        it['badge'] as String,
                                        color:
                                            it['badge'] == 'Épuisé' ||
                                                it['badge'] == 'Annulée'
                                            ? AppColors.danger
                                            : AppColors.primary,
                                      ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      hint,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
