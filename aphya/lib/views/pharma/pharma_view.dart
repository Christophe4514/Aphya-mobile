import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/page.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../find/find_view.dart';
import '../orders/offers_view.dart';
import '../prescriptions/prescriptions_view.dart';
import 'catalog_widgets.dart';
import 'pharmacy_shop_view.dart';

/// AphyaPharma, la place de marché du site : recherche, catégories, filtres,
/// tri, grille de produits avec « Réserver » et pharmacies partenaires.
class PharmaView extends StatefulWidget {
  const PharmaView({super.key, required this.query});

  /// Recherche envoyée depuis l'accueil.
  final ValueNotifier<String> query;

  @override
  State<PharmaView> createState() => _PharmaViewState();
}

class _PharmaViewState extends State<PharmaView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _productsKey = GlobalKey();

  String _cat = '';
  String _rx = '';
  String _sort = 'price';
  Map<String, dynamic>? _data;
  List<Map<String, dynamic>> _pharmacies = const [];
  List<Map<String, dynamic>> _categories = const [];
  String? _error;
  bool _loading = false;
  int _request = 0;

  bool get _browsing => _search.text.trim().isEmpty && _cat.isEmpty && _rx.isEmpty;

  @override
  void initState() {
    super.initState();
    _search.text = widget.query.value;
    widget.query.addListener(_fromHome);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(first: true));
  }

  @override
  void dispose() {
    widget.query.removeListener(_fromHome);
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _fromHome() {
    _search.text = widget.query.value;
    _cat = '';
    _rx = '';
    _load();
  }

  Future<void> _load({bool first = false}) async {
    final api = SessionScope.read(context).api;
    final id = ++_request;
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        api.get(
          'pharma/',
          query: {
            'q': _search.text.trim(),
            'cat': _cat,
            'rx': _rx,
            'sort': _sort,
          },
        ),
        if (first || _pharmacies.isEmpty) api.get('pharmacies/'),
      ]);
      if (!mounted || id != _request) return;
      setState(() {
        _data = results[0];
        if (_categories.isEmpty || _cat.isEmpty) {
          _categories = listOf(results[0]['categories']);
        }
        if (results.length > 1) _pharmacies = listOf(results[1]['items']);
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted && id == _request) setState(() => _error = e.message);
    } finally {
      if (mounted && id == _request) setState(() => _loading = false);
    }
  }

  void _setCat(String cat) {
    setState(() => _cat = cat);
    _load();
  }

  void _toProducts() {
    final ctx = _productsKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    if (_data == null) {
      return Center(
        child: _error == null
            ? const AphyaLoader()
            : _Retry(message: _error!, onRetry: () => _load(first: true)),
      );
    }
    final items = listOf(_data!['items']);
    final total = _data!['total'] as int? ?? items.length;
    return RefreshIndicator(
      onRefresh: () => _load(first: true),
      child: PageList(
        controller: _scroll,
        top: 6,
        children: [
          _SearchBar(controller: _search, onSearch: _load),
          if (_browsing) ...[
            const SizedBox(height: 16),
            _Hero(onShow: _toProducts),
            const SizedBox(height: 14),
            _PromoRow(
              onRx: () => _push(const PrescriptionsView()),
              onFind: () => _push(const FindView(standalone: true)),
            ),
            const SizedBox(height: 14),
            const _Features(),
            if (_categories.isNotEmpty) ...[
              const SectionTitle('Acheter par catégorie'),
              _CategoryStrip(categories: _categories, onTap: _setCat),
            ],
          ],
          SizedBox(key: _productsKey, height: 18),
          FilterPills<String>(
            options: [
              ('', 'Tout'),
              for (final c in _categories) (c['key'] as String, c['label'] as String),
            ],
            value: _cat,
            onChanged: _setCat,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.receipt_long_outlined, size: 17, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              const Text(
                'Délivrance',
                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilterPills<String>(
                  options: const [('', 'Tout'), ('0', 'Sans ordonnance'), ('1', 'Sur ordonnance')],
                  value: _rx,
                  onChanged: (v) {
                    setState(() => _rx = v);
                    _load();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: _browsing ? 'Tous les produits' : 'Résultats',
                        style: const TextStyle(
                          fontFamily: AppTheme.titleFont,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextSpan(
                        text: '  ${items.length} produit${items.length > 1 ? 's' : ''}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _SortMenu(
                value: _sort,
                onChanged: (v) {
                  setState(() => _sort = v);
                  _load();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedOpacity(
            opacity: _loading ? 0.45 : 1,
            duration: const Duration(milliseconds: 200),
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.search_off_rounded,
                    title: total == 0 ? 'Aucun produit en vente pour le moment' : 'Aucun produit trouvé',
                    message: 'Essayez un autre nom, une molécule ou une autre catégorie.',
                  )
                : ProductGrid(
                    items: items,
                    onOpen: (p) => _push(
                      OffersView(medicationId: p['id'] as int, name: p['name'] as String),
                    ),
                  ),
          ),
          if (_pharmacies.isNotEmpty) ...[
            const SectionTitle('Pharmacies sur AphyaPharma'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, ph) in _pharmacies.take(8).indexed) ...[
                    if (i > 0) const Divider(height: 1, indent: 68),
                    PharmacyTile(
                      pharmacy: ph,
                      onTap: () => _push(PharmacyShopView(pharmacyId: ph['id'] as int, name: ph['name'] as String)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.wifi_off_rounded, size: 40, color: AppColors.textHint),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 14),
        FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
      ],
    ),
  );
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.onSearch});

  final TextEditingController controller;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
      boxShadow: [
        BoxShadow(
          color: AppColors.navy.withValues(alpha: 0.05),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        const SizedBox(width: 10),
        const Icon(Icons.search_rounded, color: AppColors.textHint),
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onSearch(),
            decoration: const InputDecoration(
              hintText: 'Médicament, molécule…',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Effacer',
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () {
                    controller.clear();
                    onSearch();
                  },
                ),
        ),
        FilledButton(
          onPressed: onSearch,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(
              fontFamily: AppTheme.bodyFont,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          child: const Text('Rechercher'),
        ),
      ],
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onShow});

  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) => HeroCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('AphyaPharma', color: Color(0xFFBFDBFE)),
        const SizedBox(height: 8),
        const Text(
          'Vos médicaments, au meilleur prix, près de chez vous',
          style: TextStyle(
            fontFamily: AppTheme.titleFont,
            color: Colors.white,
            fontSize: 24,
            height: 1.15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onShow,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.primary,
            minimumSize: const Size(0, 46),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          icon: const Icon(Icons.arrow_downward_rounded, size: 18),
          label: const Text('Voir les produits'),
        ),
      ],
    ),
  );
}

class _PromoRow extends StatelessWidget {
  const _PromoRow({required this.onRx, required this.onFind});

  final VoidCallback onRx;
  final VoidCallback onFind;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _Promo(
        icon: Icons.description_rounded,
        title: 'Vous avez une ordonnance ?',
        text: '',
        action: 'Mes ordonnances',
        onTap: onRx,
      ),
      _Promo(
        icon: Icons.near_me_rounded,
        title: 'Aphya Find',
        text: '',
        action: 'Voir la carte',
        onTap: onFind,
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 560
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[1]),
                ],
              ),
            )
          : Column(children: [cards[0], const SizedBox(height: 12), cards[1]]),
    );
  }
}

class _Promo extends StatelessWidget {
  const _Promo({
    required this.icon,
    required this.title,
    required this.text,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon, size: 44),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              if (text.isNotEmpty)
                Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 4),
              Text(
                '$action  →',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Features extends StatelessWidget {
  const _Features();

  static const _items = [
    (Icons.verified_rounded, 'Pharmacies vérifiées', 'Agréées par APHYA'),
    (Icons.compare_arrows_rounded, 'Prix comparés', 'Le meilleur prix en premier'),
    (Icons.payments_rounded, 'Payez au retrait', 'Espèces, Mobile Money, carte'),
    (Icons.event_available_rounded, 'Jamais périmé', 'Lots contrôlés'),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final cols = c.maxWidth >= 640 ? 4 : 2;
      final w = (c.maxWidth - 10 * (cols - 1)) / cols;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (icon, title, _) in _items)
            SizedBox(
              width: w,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    IconTile(icon, size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.categories, required this.onTap});

  final List<Map<String, dynamic>> categories;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 116,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      itemCount: categories.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (context, i) {
        final c = categories[i];
        return SizedBox(
          width: 128,
          child: AppCard(
            padding: const EdgeInsets.all(12),
            onTap: () => onTap(c['key'] as String),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(categoryIcon(c['key'] as String), size: 36),
                const Spacer(),
                Text(
                  c['label'] as String,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, height: 1.2),
                ),
                Text(
                  '${c['count']} produit${(c['count'] as int) > 1 ? 's' : ''}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  static const _options = [
    ('price', 'Prix croissant'),
    ('price_desc', 'Prix décroissant'),
    ('name', 'Nom (A-Z)'),
    ('offers', 'Plus de pharmacies'),
  ];

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Trier',
    initialValue: value,
    onSelected: onChanged,
    position: PopupMenuPosition.under,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    itemBuilder: (_) => [
      for (final (v, label) in _options) PopupMenuItem(value: v, child: Text(label)),
    ],
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.sort_rounded, size: 17, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(
            _options.firstWhere((o) => o.$1 == value).$2,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const Icon(Icons.expand_more_rounded, size: 18),
        ],
      ),
    ),
  );
}

/// Pharmacie d'une liste : statut d'ouverture, adresse, nombre de produits.
class PharmacyTile extends StatelessWidget {
  const PharmacyTile({super.key, required this.pharmacy, this.onTap});

  final Map<String, dynamic> pharmacy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ph = pharmacy;
    final open = ph['is_open'] == true;
    final products = ph['products'];
    final address = [ph['commune'], ph['address']]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(' · ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            const IconTile(Icons.local_pharmacy_rounded, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          ph['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (ph['is_premium'] == true) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, size: 16, color: AppColors.primary),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  StatusDot(
                    (ph['status'] ?? '') as String,
                    color: open ? AppColors.success : AppColors.textSecondary,
                  ),
                  if (address.isNotEmpty || products is int)
                    Text(
                      [
                        if (address.isNotEmpty) address,
                        if (products is int) '$products produit${products > 1 ? 's' : ''}',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}
