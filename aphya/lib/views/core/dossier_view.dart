import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/page.dart';
import '../../components/ui.dart';
import '../../components/dynamic_form.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../profile/profile_view.dart';

/// Aphya Core : le dossier médical, présenté comme sur le site
/// (en-tête bleu, fiche d'urgence, sections avec statut, examens).
/// Aphya Core. Sans [patientId] : le dossier du patient connecté (modifiable).
/// Avec [patientId] : le dossier d'un patient suivi, vu par son médecin (lecture seule).
class DossierView extends StatelessWidget {
  const DossierView({super.key, this.patientId, this.standalone = false});

  final int? patientId;

  /// Ouvert depuis un autre écran (flèche de retour en haut).
  final bool standalone;

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    final loader = ApiLoader(
      load: () => api.get(
        patientId == null
            ? 'patient/dossier/'
            : 'doctor/patients/$patientId/dossier/',
      ),
      builder: (context, data, reload) {
        final progress = data['progress'] as Map<String, dynamic>;
        final emergency = data['emergency'] as Map<String, dynamic>;
        final sections = listOf(data['sections']);
        final exams = listOf(data['exams']);
        return PageList(
          top: standalone || patientId != null
              ? 0
              : MediaQuery.paddingOf(context).top + 12,
          children: [
            _Header(data: data, progress: progress),
            const SizedBox(height: 12),
            _EmergencyCard(
              emergency: emergency,
              onEdit: patientId == null
                  ? () async {
                      if (await editProfileSection(context, 'urgence')) {
                        reload();
                      }
                    }
                  : null,
            ),
            SectionTitle(
              patientId == null ? 'Mon dossier' : 'Dossier du patient',
            ),
            for (final s in sections) ...[
              _SectionCard(section: s, onEdited: reload),
              const SizedBox(height: 10),
            ],
            if (exams.isNotEmpty) ...[
              const SectionTitle('Examens et analyses'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (i, e) in exams.indexed) ...[
                      if (i > 0) const Divider(),
                      _ExamRow(exam: e),
                    ],
                  ],
                ),
              ),
            ],
            if (listOf(data['acts']).isNotEmpty) ...[
              const SectionTitle('Actes médicaux'),
              for (final a in listOf(data['acts'])) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${a['kind']} · ${a['date']}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a['title'] as String,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      if ((a['details'] as String).isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(a['details'] as String),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ],
        );
      },
    );
    if (patientId == null) return standalone ? AppPage(body: loader) : loader;
    return AppPage(title: 'Dossier médical', body: loader);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.data, required this.progress});

  final Map<String, dynamic> data;
  final Map<String, dynamic> progress;

  @override
  Widget build(BuildContext context) {
    final name = data['name'] as String;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    final facts = [
      if (data['age'] != null) '${data['age']} ans',
      if ((data['gender'] as String).isNotEmpty) data['gender'] as String,
      if (((data['emergency'] as Map)['blood_type'] as String).isNotEmpty)
        (data['emergency'] as Map)['blood_type'] as String,
    ];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.navy],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InitialsAvatar(
                      initials.isEmpty ? 'A' : initials,
                      size: 44,
                      light: true,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'APHYA CORE',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(
                    fontFamily: AppTheme.titleFont,
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [...facts, 'N° ${data['number']}'].join(' · '),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: (progress['percent'] as int) / 100,
                    strokeWidth: 6,
                    color: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${progress['done']}/${progress['total']}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'sections',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Infos vitales en un coup d'œil : groupe sanguin, allergies, contact.
/// [onEdit] : le patient peut compléter sa fiche (absent pour le médecin).
class _EmergencyCard extends StatelessWidget {
  const _EmergencyCard({required this.emergency, this.onEdit});

  final Map<String, dynamic> emergency;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final allergies = ((emergency['allergies'] as List?) ?? const [])
        .cast<String>();
    final blood = '${emergency['blood_type'] ?? ''}';
    final name = '${emergency['contact'] ?? ''}'.trim();
    final phone = '${emergency['phone'] ?? ''}'.trim();
    final contact = [name, phone].where((e) => e.isNotEmpty).join('\n');
    final missing = [
      blood,
      allergies.join(),
      contact,
    ].where((v) => v.trim().isEmpty).length;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconTile(
                Icons.emergency_rounded,
                size: 30,
                color: AppColors.danger,
                background: AppColors.dangerSoft,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  "En cas d'urgence",
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              if (onEdit != null)
                TextButton.icon(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: Icon(
                    missing > 0 ? Icons.add_rounded : Icons.edit_rounded,
                    size: 18,
                  ),
                  label: Text(missing > 0 ? 'Compléter' : 'Modifier'),
                ),
            ],
          ),
          if (onEdit != null && missing > 0) ...[
            const SizedBox(height: 4),
            Text(
              'Les secours et vos médecins voient ces informations. '
              '$missing à renseigner.',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Vital(
                    icon: Icons.bloodtype_rounded,
                    label: 'Groupe',
                    value: blood,
                    onTap: onEdit,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Vital(
                    icon: Icons.warning_amber_rounded,
                    label: 'Allergies',
                    value: allergies.join(', '),
                    onTap: onEdit,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Vital(
                    icon: Icons.call_rounded,
                    label: 'Contact',
                    value: contact,
                    onTap: onEdit,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tuile au style des raccourcis de l'onglet Moi : icône dans un carré doux,
/// libellé en gras, valeur en dessous (ou « Ajouter » si vide).
class _Vital extends StatelessWidget {
  const _Vital({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final empty = value.trim().isEmpty;
    final color = empty ? AppColors.primary : AppColors.danger;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: empty ? AppColors.primarySoft : AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                empty ? (onTap != null ? 'Ajouter' : '—') : value,
                maxLines: 3,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: empty ? FontWeight.w600 : FontWeight.w800,
                  fontSize: empty ? 12 : 13,
                  color: empty
                      ? (onTap != null ? AppColors.primary : AppColors.textHint)
                      : AppColors.dangerText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _sectionIcons = <String, IconData>{
  'identite': Icons.badge_rounded,
  'coordonnees': Icons.location_on_rounded,
  'sante': Icons.monitor_heart_rounded,
  'antecedents': Icons.history_edu_rounded,
  'traitements': Icons.vaccines_rounded,
  'mode_vie': Icons.directions_walk_rounded,
  'femme': Icons.female_rounded,
};

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section, required this.onEdited});

  final Map<String, dynamic> section;
  final Future<void> Function() onEdited;

  Future<void> _edit(BuildContext context) async {
    final api = SessionScope.read(context).api;
    final key = section['key'] as String;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ServerFormView(
          title: section['title'] as String,
          load: () => api.get('patient/dossier/$key/'),
          save: (values, _) => api.post('patient/dossier/$key/', values),
        ),
      ),
    );
    if (saved == true) await onEdited();
  }

  @override
  Widget build(BuildContext context) {
    final complete = section['complete'] as bool;
    final rows = listOf(section['rows']);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          shape: const RoundedRectangleBorder(),
          leading: Stack(
            clipBehavior: Clip.none,
            children: [
              IconTile(
                _sectionIcons[section['key']] ?? Icons.folder_rounded,
                size: 40,
                color: complete ? AppColors.success : AppColors.primary,
                background: complete
                    ? AppColors.successSoft
                    : AppColors.primarySoft,
              ),
              if (complete)
                const Positioned(
                  right: -3,
                  bottom: -3,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                ),
            ],
          ),
          title: Text(
            section['title'] as String,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            complete ? 'Complétée' : 'À compléter',
            style: TextStyle(
              fontSize: 12.5,
              color: complete ? AppColors.success : AppColors.warning,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            if (section['editable'] == true)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _edit(context),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(complete ? 'Modifier' : 'Compléter'),
                ),
              ),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(
                        r['label'] as String,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 6,
                      child: Text(
                        (r['value'] as String).isEmpty
                            ? '—'
                            : r['value'] as String,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ExamRow extends StatelessWidget {
  const _ExamRow({required this.exam});

  final Map<String, dynamic> exam;

  @override
  Widget build(BuildContext context) {
    final flag = exam['flag'] as String;
    final (label, color) = switch (flag) {
      'high' => ('Élevé', AppColors.danger),
      'low' => ('Bas', AppColors.warning),
      'positive' => ('Positif', AppColors.danger),
      'normal' => ('Normal', AppColors.success),
      _ => ('', AppColors.textSecondary),
    };
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exam['label'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  [
                    exam['date'],
                    if ((exam['reference'] as String).isNotEmpty)
                      'Normes : ${exam['reference']}',
                  ].join(' · '),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${exam['value']} ${exam['unit']}'.trim(),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              if (label.isNotEmpty) StatusDot(label, color: color),
            ],
          ),
        ],
      ),
    );
  }
}
