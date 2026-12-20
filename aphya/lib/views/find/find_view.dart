import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/session.dart';
import '../../components/page.dart';
import '../../components/ui.dart';
import '../pharma/pharmacy_shop_view.dart';
import 'route_map_view.dart';
import 'package:latlong2/latlong.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

/// Aphya Find : les pharmacies vérifiées, avec appel et itinéraire.
class FindView extends StatefulWidget {
  const FindView({super.key, this.standalone = false});

  /// Ouverte depuis un autre écran : flèche de retour en haut.
  final bool standalone;

  @override
  State<FindView> createState() => _FindViewState();
}

class _FindViewState extends State<FindView> {
  String _filter = '';
  bool _openOnly = false;
  LatLng? _me;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _locate(ask: false);
  }

  /// Ma position : pharmacies triées de la plus proche à la plus éloignée.
  Future<void> _locate({bool ask = true}) async {
    setState(() => _locating = true);
    final pos = await currentPosition(ask: ask);
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (pos != null) _me = LatLng(pos.latitude, pos.longitude);
    });
    if (pos == null && ask) {
      showMessage(
        context,
        'Activez la localisation pour voir les plus proches.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = _body(context);
    return widget.standalone ? AppPage(body: body) : body;
  }

  Widget _body(BuildContext context) {
    final api = SessionScope.of(context).api;
    return ApiLoader(
      load: () => api.get('pharmacies/'),
      builder: (context, data, reload) {
        final all = listOf(data['items']);
        final q = _filter.toLowerCase();
        final shown = all.where((p) {
          final text =
              '${p['name']} ${p['address']} ${p['commune']} ${p['city']} ${p['landmark']}'
                  .toLowerCase();
          return (q.isEmpty || text.contains(q)) &&
              (!_openOnly || p['is_open'] == true);
        }).toList();
        final me = _me;
        double? dist(Map<String, dynamic> p) =>
            me != null && MapPlace.hasPosition(p)
            ? metersBetween(me, MapPlace.fromPharmacy(p).point)
            : null;
        if (me != null) {
          shown.sort(
            (a, b) => (dist(a) ?? double.infinity).compareTo(
              dist(b) ?? double.infinity,
            ),
          );
        }
        final places = [
          for (final p in shown)
            if (MapPlace.hasPosition(p)) MapPlace.fromPharmacy(p),
        ];
        return PageList(
          top: widget.standalone ? 0 : MediaQuery.paddingOf(context).top + 14,
          children: [
            const Eyebrow('Aphya Find'),
            const SizedBox(height: 4),
            const Text(
              'Les pharmacies près de vous',
              style: TextStyle(
                fontFamily: AppTheme.titleFont,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _filter = v),
              decoration: const InputDecoration(
                hintText: 'Nom, quartier ou commune',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppColors.textHint,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (places.isNotEmpty) ...[
              PharmaciesMap(
                places: places,
                me: me,
                onSelect: (place) => openRoute(context, place),
              ),
              const SizedBox(height: 8),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _locating ? null : () => _locate(),
                icon: _locating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        me == null
                            ? Icons.my_location_rounded
                            : Icons.check_circle_rounded,
                        size: 18,
                      ),
                label: Text(
                  me == null
                      ? 'Me localiser pour voir les plus proches'
                      : 'Triées de la plus proche à la plus éloignée',
                ),
              ),
            ),
            Row(
              children: [
                FilterChip(
                  label: const Text('Ouvert maintenant'),
                  selected: _openOnly,
                  onSelected: (v) => setState(() => _openOnly = v),
                  showCheckmark: false,
                  selectedColor: AppColors.primarySoft,
                  side: BorderSide(
                    color: _openOnly ? AppColors.primary : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _openOnly ? AppColors.primary : AppColors.textBody,
                  ),
                ),
                const Spacer(),
                Text(
                  '${shown.length} pharmacie${shown.length > 1 ? 's' : ''}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (shown.isEmpty)
              const EmptyState(
                icon: Icons.storefront_outlined,
                title: 'Aucune pharmacie trouvée',
              )
            else
              for (final p in shown) ...[
                _ShopCard(p: p, distance: dist(p)),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.p, this.distance});

  final Map<String, dynamic> p;

  /// Distance depuis ma position, en mètres (si connue).
  final double? distance;

  void _openShop(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => PharmacyShopView(
        pharmacyId: p['id'] as int,
        name: p['name'] as String,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final address = [
      p['address'],
      p['commune'],
      p['city'],
    ].where((s) => (s as String).isNotEmpty).toSet().join(', ');
    final phone = p['phone'] as String;
    final lat = p['lat'] as num?;
    final lon = p['lon'] as num?;
    final products = p['products'] as int? ?? 0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconTile(Icons.storefront_outlined, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p['name'] as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    Text(
                      address.isEmpty ? 'Adresse non renseignée' : address,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              StatusDot(
                p['status'] as String,
                color: p['is_open'] == true
                    ? AppColors.success
                    : AppColors.textSecondary,
              ),
              if (distance != null)
                StatusDot(
                  'À ${formatDistance(distance!)}',
                  color: AppColors.primary,
                ),
              StatusDot(
                products > 0
                    ? '$products produit${products > 1 ? 's' : ''} en vente'
                    : 'Catalogue en préparation',
                color: AppColors.primary,
              ),
            ],
          ),
          if ((p['landmark'] as String).isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Repère : ${p['landmark']}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openShop(context),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                  icon: const Icon(Icons.storefront_rounded, size: 18),
                  label: const Text('Voir la boutique'),
                ),
              ),
              if (lat != null && lon != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => openRoute(
                      context,
                      MapPlace.fromPharmacy(p),
                      onShop: () => _openShop(context),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                    ),
                    icon: const Icon(Icons.directions_outlined, size: 18),
                    label: const Text('Itinéraire'),
                  ),
                ),
              ],
              if (phone.isNotEmpty) ...[
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: 'Appeler',
                  onPressed: () => launchUrl(
                    Uri(scheme: 'tel', path: phone.replaceAll(' ', '')),
                  ),
                  style: IconButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size(42, 42),
                  ),
                  icon: const Icon(
                    Icons.call_outlined,
                    size: 19,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
