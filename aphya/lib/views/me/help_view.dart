import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../messages/chat_common.dart';

/// Aide et commentaires : questions fréquentes, contact, demandes d'aide, avis.
class HelpView extends StatefulWidget {
  const HelpView({super.key});

  @override
  State<HelpView> createState() => _HelpViewState();
}

class _HelpViewState extends State<HelpView> {
  final _loader = GlobalKey<ApiLoaderState>();
  String _query = '';

  Future<void> _ticket() async {
    final api = SessionScope.of(context).api;
    final subject = TextEditingController();
    final message = TextEditingController();
    final done = await showChatSheet<String>(
      context,
      title: 'Contacter le support',
      action: 'Envoyer',
      onAction: () async {
        try {
          final r = await api.post('help/', {
            'subject': subject.text.trim(),
            'message': message.text.trim(),
          });
          return '${r['detail']}';
        } on ApiException catch (e) {
          throw SheetError(e.message);
        }
      },
      builder: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHero(
            Icons.support_agent_rounded,
            "Décrivez votre problème. L'équipe APHYA vous répond ici et par notification.",
          ),
          SheetField('Sujet', subject, hint: 'Ex. : paiement non reçu'),
          SheetField(
            'Message',
            message,
            lines: 4,
            maxLength: 3000,
            hint: 'Ce qui se passe, depuis quand…',
          ),
        ],
      ),
    );
    if (done != null && mounted) {
      showMessage(context, done);
      _loader.currentState?.reload();
    }
  }

  Future<void> _feedback(List<Map<String, dynamic>> kinds) async {
    final api = SessionScope.of(context).api;
    final message = TextEditingController();
    var kind = kinds.isEmpty ? 'idea' : '${kinds.first['value']}';
    var rating = 0;
    final done = await showChatSheet<String>(
      context,
      title: 'Donner mon avis',
      action: 'Envoyer',
      onAction: () async {
        try {
          final r = await api.post('feedback/', {
            'kind': kind,
            'rating': rating == 0 ? '' : '$rating',
            'message': message.text.trim(),
          });
          return '${r['detail']}';
        } on ApiException catch (e) {
          throw SheetError(e.message);
        }
      },
      builder: (_, setSheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetLabel('Votre note'),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  iconSize: 36,
                  onPressed: () => setSheet(() => rating = i),
                  icon: Icon(
                    i <= rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: i <= rating
                        ? const Color(0xFFF59E0B)
                        : AppColors.textHint,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const SheetLabel('Type'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in kinds)
                ChoiceChip(
                  label: Text('${k['label']}'),
                  selected: kind == k['value'],
                  onSelected: (_) => setSheet(() => kind = '${k['value']}'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SheetField(
            'Message',
            message,
            lines: 4,
            maxLength: 3000,
            hint: "Ce que vous aimez, ce qu'il faut améliorer…",
          ),
        ],
      ),
    );
    if (done != null && mounted) showMessage(context, done);
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Aide et commentaires')),
      body: ApiLoader(
        key: _loader,
        load: () => session.api.get('help/'),
        builder: (context, d, reload) {
          final faq = listOf(d['faq']);
          final tickets = listOf(d['tickets']);
          final kinds = listOf(d['feedback_kinds']);
          final contact =
              (d['contact'] as Map?)?.cast<String, dynamic>() ?? const {};
          final q = _query.toLowerCase();
          final shown = faq
              .where(
                (f) =>
                    q.isEmpty ||
                    '${f['question']} ${f['answer']}'.toLowerCase().contains(q),
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Action(
                      Icons.support_agent_rounded,
                      'Contacter le support',
                      AppColors.primary,
                      _ticket,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Action(
                      Icons.rate_review_rounded,
                      'Donner mon avis',
                      AppColors.warning,
                      () => _feedback(kinds),
                    ),
                  ),
                ],
              ),
              if ('${contact['phone'] ?? ''}'.isNotEmpty ||
                  '${contact['email'] ?? ''}'.isNotEmpty) ...[
                const SectionTitle('Nous joindre'),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      if ('${contact['phone'] ?? ''}'.isNotEmpty)
                        ListTile(
                          leading: const Icon(
                            Icons.call_rounded,
                            color: AppColors.primary,
                          ),
                          title: Text('${contact['phone']}'),
                          subtitle: const Text('Appeler'),
                          onTap: () =>
                              openLink(context, 'tel:${contact['phone']}'),
                        ),
                      if ('${contact['whatsapp'] ?? ''}'.isNotEmpty)
                        ListTile(
                          leading: const Icon(
                            Icons.chat_rounded,
                            color: AppColors.success,
                          ),
                          title: const Text('WhatsApp'),
                          subtitle: const Text('Écrire au support'),
                          onTap: () => openLink(
                            context,
                            'https://wa.me/${contact['whatsapp']}',
                          ),
                        ),
                      if ('${contact['email'] ?? ''}'.isNotEmpty)
                        ListTile(
                          leading: const Icon(
                            Icons.mail_outline_rounded,
                            color: AppColors.primary,
                          ),
                          title: Text('${contact['email']}'),
                          subtitle: const Text('Envoyer un e-mail'),
                          onTap: () =>
                              openLink(context, 'mailto:${contact['email']}'),
                        ),
                    ],
                  ),
                ),
              ],
              if (tickets.isNotEmpty) ...[
                const SectionTitle('Mes demandes'),
                for (final t in tickets) _Ticket(t),
              ],
              const SectionTitle('Questions fréquentes'),
              TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: sheetInput('Rechercher une question').copyWith(
                  prefixIcon: const Icon(Icons.search_rounded),
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Aucune question ne correspond.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, f) in shown.indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        Theme(
                          data: Theme.of(
                            context,
                          ).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              14,
                            ),
                            expandedAlignment: Alignment.centerLeft,
                            title: Text(
                              '${f['question']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            subtitle: Text(
                              '${f['category']}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            children: [
                              Text(
                                '${f['answer']}',
                                style: const TextStyle(
                                  color: AppColors.textBody,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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

class _Action extends StatelessWidget {
  const _Action(this.icon, this.label, this.color, this.onTap);

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withValues(alpha: .12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Ticket extends StatelessWidget {
  const _Ticket(this.t);

  final Map<String, dynamic> t;

  @override
  Widget build(BuildContext context) {
    final open = t['status'] == 'open';
    final answer = '${t['answer'] ?? ''}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${t['subject']}',
                    style: const TextStyle(
                      fontFamily: AppTheme.titleFont,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: open ? AppColors.warningSoft : AppColors.successSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${t['status_label']}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: open ? AppColors.warning : AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${t['date']} · ${t['message']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            if (answer.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Réponse : $answer',
                  style: const TextStyle(color: AppColors.textBody),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
