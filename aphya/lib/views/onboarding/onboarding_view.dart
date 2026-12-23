import 'package:flutter/material.dart';

import '../../components/logout_dialog.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/dynamic_form.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

/// Dossier d'agrément d'un médecin ou d'une pharmacie pas encore activé :
/// envoi des informations et pièces, suivi de l'examen, clé d'activation.
class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final _loader = GlobalKey<ApiLoaderState>();
  final _key = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final session = SessionScope.read(context);
    try {
      final res = await session.api.post('onboarding/activate/', {
        'key': _key.text.trim(),
      });
      if (!mounted) return;
      showMessage(context, res['detail'] as String);
      session.updateUser(res['user'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  Color _statusColor(String s) => switch (s) {
    'changes_requested' => AppColors.warning,
    'rejected' => AppColors.danger,
    'approved' || 'activated' => AppColors.success,
    _ => AppColors.primary,
  };

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final api = session.api;
    return Scaffold(
      appBar: AppBar(
        title: const AphyaLogo(size: 22),
        actions: [
          TextButton(
            onPressed: () => confirmLogout(context),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
      body: ApiLoader(
        key: _loader,
        load: () => api.get('onboarding/'),
        builder: (context, d, reload) {
          final docs = listOf(d['documents']);
          final events = listOf(d['events']);
          final facts = listOf(d['facts']);
          final kind = d['kind'] == 'pharmacy' ? 'de pharmacie' : 'médecin';
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Text(
                "Dossier d'agrément",
                style: const TextStyle(
                  fontFamily: AppTheme.titleFont,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Votre compte $kind s'ouvre après la vérification de votre dossier par l'équipe APHYA.",
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusDot(
                      d['status_label'] as String,
                      color: _statusColor(d['status'] as String),
                    ),
                    if ((d['reference'] as String).isNotEmpty)
                      Text(
                        'Référence ${d['reference']}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    if ((d['decision_note'] as String).isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        d['decision_note'] as String,
                        style: const TextStyle(height: 1.45),
                      ),
                    ],
                    if (d['suspended'] == true)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Votre compte est suspendu. Contactez APHYA.',
                          style: TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (d['key_sent'] == true) ...[
                const SectionTitle("Clé d'activation"),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "Saisissez la clé reçue par e-mail après la validation de votre dossier.",
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _key,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(labelText: 'Clé'),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        ErrorBox(_error!),
                      ],
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: _activate,
                        child: const Text('Activer mon compte'),
                      ),
                    ],
                  ),
                ),
              ],
              if (docs.isNotEmpty) ...[
                const SectionTitle('Pièces'),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, doc) in docs.indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          title: Text(doc['label'] as String),
                          subtitle: (doc['note'] as String).isEmpty
                              ? null
                              : Text(doc['note'] as String),
                          trailing: Text(
                            doc['status'] as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (facts.isNotEmpty) ...[
                const SectionTitle('Informations déclarées'),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final f in facts)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${f['label']} : ',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                TextSpan(
                                  text: f['value'] as String,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (d['editable'] == true) ...[
                SectionTitle(
                  d['status'] == 'none'
                      ? 'Envoyer le dossier'
                      : 'Corriger le dossier',
                ),
                AppCard(
                  child: DynamicForm(
                    fields: ((d['fields'] as List).cast<Map<String, dynamic>>())
                        .map(FieldSpec.fromJson)
                        .toList(),
                    submitLabel: d['status'] == 'none'
                        ? 'Envoyer le dossier'
                        : 'Envoyer les corrections',
                    onSubmit: (values, files) async {
                      final fields = <String, String>{};
                      values.forEach((k, v) {
                        if (v == null || v == false) return;
                        fields[k] = v == true ? 'on' : '$v';
                      });
                      try {
                        final res = await api.upload(
                          'onboarding/',
                          fields,
                          files,
                        );
                        if (context.mounted) {
                          showMessage(context, res['detail'] as String);
                        }
                        reload();
                      } on ApiException catch (e) {
                        if (context.mounted) showMessage(context, e.message);
                      }
                    },
                  ),
                ),
              ],
              if (events.isNotEmpty) ...[
                const SectionTitle('Historique'),
                for (final e in events)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${e['date']}  ',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          TextSpan(
                            text: e['label'] as String,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if ((e['note'] as String).isNotEmpty)
                            TextSpan(text: ' — ${e['note']}'),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
