import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/session.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import 'aphya_logo.dart';
import 'ui.dart';

/// Urgence : Pass santé (groupe sanguin, allergies) à montrer aux secours
/// et appel direct de la personne à prévenir enregistrée dans Aphya Core.
Future<void> showSosSheet(BuildContext context) {
  final session = SessionScope.read(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (context) => FutureBuilder<Map<String, dynamic>>(
      future: session.api.get('patient/dossier/'),
      builder: (context, snap) {
        if (!snap.hasData && !snap.hasError) {
          return const SizedBox(
            height: 220,
            child: Center(child: AphyaLoader()),
          );
        }
        final e =
            (snap.data?['emergency'] as Map<String, dynamic>?) ?? const {};
        final contact = (e['contact'] ?? '') as String;
        final phone = _phoneIn('${e['phone'] ?? ''} $contact');
        final allergies = ((e['allergies'] as List?) ?? const [])
            .cast<String>();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Eyebrow('Urgence', color: AppColors.danger),
                const SizedBox(height: 6),
                const Text(
                  'Pass santé',
                  style: TextStyle(
                    fontFamily: AppTheme.titleFont,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Montrez cet écran aux secours.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                _Line(
                  'Groupe sanguin',
                  (e['blood_type'] as String?)?.isNotEmpty == true
                      ? e['blood_type'] as String
                      : 'Non renseigné',
                ),
                _Line(
                  'Allergies',
                  allergies.isEmpty ? 'Non renseignées' : allergies.join(', '),
                ),
                _Line(
                  'Personne à prévenir',
                  contact.isEmpty ? 'Non renseignée' : contact,
                ),
                const SizedBox(height: 18),
                if (phone != null)
                  FilledButton.icon(
                    onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.danger,
                    ),
                    icon: const Icon(Icons.call_rounded),
                    label: const Text('Appeler ma personne à prévenir'),
                  )
                else
                  const Text(
                    'Ajoutez le numéro de votre personne à prévenir dans Aphya Core pour l\'appeler d\'ici.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

String? _phoneIn(String text) {
  final m = RegExp(r'(\+?\d[\d\s.\-]{7,}\d)').firstMatch(text);
  return m?.group(1)?.replaceAll(RegExp(r'[\s.\-]'), '');
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.border)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
