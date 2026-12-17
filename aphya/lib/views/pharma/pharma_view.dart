import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/ui.dart';
import '../orders/offers_view.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

/// AphyaPharma : recherche, catégories et produits au meilleur prix, comme sur le site.
class PharmaView extends StatefulWidget {
  const PharmaView({super.key, required this.query});

  /// Recherche envoyée depuis l'accueil.
  final ValueNotifier<String> query;

  @override
  State<PharmaView> createState() => _PharmaViewState();
}

class _PharmaViewState extends State<PharmaView> {
  final _search = TextEditingController();
  final _loader = GlobalKey<ApiLoaderState>();
  String _cat = '';

  @override
  void initState() {
    super.initState();
    _search.text = widget.query.value;
    widget.query.addListener(_fromHome);
  }

  @override
  void dispose() {
    widget.query.removeListener(_fromHome);
    _search.dispose();
    super.dispose();
  }

  void _fromHome() {
    _search.text = widget.query.value;
    _cat = '';
    _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 14,
            16,
            12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('AphyaPharma'),
              const SizedBox(height: 4),
              const Text(
                'Vos médicaments, au meilleur prix',
                style: TextStyle(
                  fontFamily: AppTheme.titleFont,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _loader.currentState?.reload(),
                decoration: InputDecoration(
                  hintText: 'Rechercher un médicament ou une molécule',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textHint,
                  ),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Effacer',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _search.clear();
                            _loader.currentState?.reload();
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ApiLoader(
            key: _loader,
            load: () => api.get(
              'pharma/',
              query: {
                if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
                if (_cat.isNotEmpty) 'cat': _cat,
              },
            ),
            builder: (context, data, reload) {
              final items = listOf(data['items']);
              final cats = listOf(data['categories']);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  if (cats.isNotEmpty)
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _CatChip(
                            label: 'Tout',
                            selected: _cat.isEmpty,
                            onTap: () => _pick(''),
                          ),
                          for (final c in cats)
                            _CatChip(
                              label: '${c['label']} (${c['count']})',
                              selected: _cat == c['key'],
                              onTap: () => _pick(c['key'] as String),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    _search.text.trim().isEmpty
                        ? '${items.length} produit${items.length > 1 ? 's' : ''} disponible${items.length > 1 ? 's' : ''}'
                        : '${items.length} résultat${items.length > 1 ? 's' : ''} pour « ${_search.text.trim()} »',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (items.isEmpty)
                    const EmptyState(
                      icon: Icons.medication_outlined,
                      title: 'Aucun produit trouvé',
                      message:
                          'Essayez un autre nom ou la molécule (par exemple « paracétamol »).',
                    )
                  else
                    for (final p in items) ...[
                      _ProductCard(p: p),
                      const SizedBox(height: 10),
                    ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  void _pick(String cat) {
    setState(() => _cat = cat);
    _loader.currentState?.reload();
  }
}

class _CatChip extends StatelessWidget {
  const _CatChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : AppColors.textBody,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.p});

  final Map<String, dynamic> p;

  @override
  Widget build(BuildContext context) {
    final offers = p['offers'] as int;
    final rx = p['rx'] as bool;
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OffersView(
            medicationId: p['id'] as int,
            name: p['name'] as String,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconTile(Icons.medication_outlined, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p['cat_label'] as String,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  p['name'] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                if ((p['molecule'] as String).isNotEmpty)
                  Text(
                    p['molecule'] as String,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  'dès ${formatCdf(p['price'] as num)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  offers > 1
                      ? 'Dans $offers pharmacies'
                      : 'Chez ${p['best_pharmacy']}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 6),
                StatusDot(
                  rx ? 'Sur ordonnance' : 'Sans ordonnance',
                  color: rx ? AppColors.warning : AppColors.success,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
