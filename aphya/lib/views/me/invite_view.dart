import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../messages/chat_common.dart';

/// Inviter un contact : lien d'inscription à partager.
class InviteView extends StatelessWidget {
  const InviteView({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Inviter un contact')),
      body: ApiLoader(
        load: () => session.api.get('invite/'),
        builder: (context, d, reload) {
          final link = '${d['link'] ?? ''}';
          final message = '${d['message'] ?? ''}';
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.primarySoft,
                  child: Icon(
                    Icons.diversity_3_rounded,
                    size: 44,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Invitez vos proches sur APHYA',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.titleFont,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Dossier médical, ordonnances, pharmacies proches et discussion avec le médecin.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 20),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  children: [
                    SheetChoice(
                      Icons.chat_rounded,
                      'WhatsApp',
                      color: AppColors.success,
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => openLink(context, '${d['whatsapp']}'),
                    ),
                    const Divider(height: 1, indent: 60),
                    SheetChoice(
                      Icons.sms_outlined,
                      'SMS',
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => openLink(context, '${d['sms']}'),
                    ),
                    const Divider(height: 1, indent: 60),
                    SheetChoice(
                      Icons.mail_outline_rounded,
                      'E-mail',
                      color: AppColors.warning,
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => openLink(context, '${d['email']}'),
                    ),
                    const Divider(height: 1, indent: 60),
                    SheetChoice(
                      Icons.copy_rounded,
                      'Copier le message',
                      color: AppColors.textBody,
                      onTap: () => copyText(context, message),
                    ),
                  ],
                ),
              ),
              const SectionTitle('Lien d\'inscription'),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        link,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copier le lien',
                      onPressed: () => copyText(context, link),
                      icon: const Icon(Icons.copy_rounded),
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
