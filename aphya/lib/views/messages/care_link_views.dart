import 'dart:async';

import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import 'chat_common.dart';
import 'chat_view.dart';

/// Lien médecin ↔ patient sans attendre une ordonnance (même API que le site) :
/// le patient ajoute son médecin, le médecin ajoute un patient avec son
/// téléphone complet ou son N° de dossier APHYA. Les deux peuvent alors
/// s'écrire et le médecin peut prescrire.

String _initials(String name) {
  final parts = name
      .replaceFirst(RegExp(r'^Dr\.?\s+'), '')
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

/// Médecin : « Ajouter un patient ». Renvoie true si la liste a changé.
Future<bool> addPatientDialog(BuildContext context) async {
  final ctrl = TextEditingController();
  final api = SessionScope.read(context).api;
  String? error;
  var busy = false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        icon: const Icon(
          Icons.person_add_alt_1_rounded,
          color: AppColors.primary,
          size: 30,
        ),
        title: const Text('Ajouter un patient'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Téléphone complet du patient (avec l'indicatif, ex. +243…) ou son N° de dossier APHYA.",
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: TextInputType.text,
              decoration: InputDecoration(
                hintText: '+243 81 234 5678 ou APHYA-…',
                prefixIcon: const Icon(Icons.badge_outlined),
                errorText: error,
                errorMaxLines: 3,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    setState(() {
                      busy = true;
                      error = null;
                    });
                    try {
                      final res = await api.post('doctor/patients/add/', {
                        'q': ctrl.text.trim(),
                      });
                      if (!c.mounted) return;
                      Navigator.pop(c, true);
                      if (context.mounted) {
                        showMessage(context, res['detail'] as String);
                      }
                    } on ApiException catch (e) {
                      setState(() {
                        busy = false;
                        error = e.message;
                      });
                    }
                  },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    ),
  );
  ctrl.dispose();
  return ok == true;
}

/// Patient : mes médecins et l'annuaire des médecins validés.
class DoctorsDirectoryView extends StatefulWidget {
  const DoctorsDirectoryView({super.key});

  @override
  State<DoctorsDirectoryView> createState() => _DoctorsDirectoryViewState();
}

class _DoctorsDirectoryViewState extends State<DoctorsDirectoryView> {
  final _loader = GlobalKey<ApiLoaderState>();
  String _q = '';
  Timer? _debounce;
  int? _busy;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _act(Map<String, dynamic> d, {bool remove = false}) async {
    final api = SessionScope.read(context).api;
    if (remove) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Retirer ce médecin ?'),
          content: Text(
            '${d['name']} ne pourra plus vous écrire. Vos ordonnances restent dans votre dossier.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Retirer'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _busy = d['id'] as int);
    try {
      final res = await api.post('patient/doctors/${d['id']}/', {
        if (remove) 'remove': true,
      });
      if (!mounted) return;
      showMessage(context, res['detail'] as String);
      _loader.currentState?.reload();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _write(Map<String, dynamic> d) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) =>
          ChatView(contactId: d['id'] as int, name: d['name'] as String),
    ),
  );

  Widget _row(Map<String, dynamic> d) {
    final mine = d['mine'] == true;
    final busy = _busy == d['id'];
    final photo = (d['photo'] ?? '') as String;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: mine ? () => _write(d) : null,
        child: Row(
          children: [
            if (photo.isNotEmpty)
              ClipOval(
                child: Image.network(
                  photo,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      InitialsAvatar(_initials(d['name'] as String), size: 44),
                ),
              )
            else
              InitialsAvatar(_initials(d['name'] as String), size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d['name'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    [
                      d['specialty'],
                      d['place'],
                    ].where((e) => '${e ?? ''}'.isNotEmpty).join(' · '),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            if (busy)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              )
            else if (mine) ...[
              IconButton(
                tooltip: 'Écrire',
                onPressed: () => _write(d),
                icon: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: AppColors.primary,
                ),
              ),
              if (d['removable'] == true)
                IconButton(
                  tooltip: 'Retirer',
                  onPressed: () => _act(d, remove: true),
                  icon: const Icon(
                    Icons.person_remove_outlined,
                    color: AppColors.textHint,
                  ),
                ),
            ] else
              FilledButton.icon(
                onPressed: () => _act(d),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Ajouter'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _title(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 8, 0, 10),
    child: Text(
      t,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return Scaffold(
      appBar: AppBar(title: const Text('Mes médecins')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: sheetInput(
                'Nom du médecin, spécialité, établissement…',
              ).copyWith(prefixIcon: const Icon(Icons.search_rounded)),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), () {
                  setState(() => _q = v.trim());
                  _loader.currentState?.reload();
                });
              },
            ),
          ),
          Expanded(
            child: ApiLoader(
              key: _loader,
              load: () => api.get(
                'patient/doctors/',
                query: {if (_q.length >= 2) 'q': _q},
              ),
              builder: (context, data, reload) {
                final mine = listOf(data['mine']);
                final found = listOf(data['found']);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    if (_q.length >= 2) ...[
                      _title('Résultats'),
                      if (found.isEmpty)
                        const EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'Aucun médecin trouvé',
                          message:
                              'Vérifiez l\'orthographe, ou donnez votre téléphone à votre médecin : il pourra vous ajouter.',
                        ),
                      for (final d in found) _row(d),
                      const SizedBox(height: 8),
                    ],
                    _title('Mes médecins (${mine.length})'),
                    if (mine.isEmpty)
                      const EmptyState(
                        icon: Icons.medical_services_outlined,
                        title: 'Aucun médecin pour l\'instant',
                        message:
                            'Recherchez votre médecin ci-dessus pour l\'ajouter et lui écrire.',
                      ),
                    for (final d in mine) _row(d),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
