import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/session.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

/// Aphya Find : les pharmacies vérifiées, avec appel et itinéraire.
class FindView extends StatefulWidget {
  const FindView({super.key});

  @override
  State<FindView> createState() => _FindViewState();
}

class _FindViewState extends State<FindView> {
  String _filter = '';
  bool _openOnly = false;

  @override
  Widget build(BuildContext context) {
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
        return ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 14,
            16,
            28,
          ),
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
            const SizedBox(height: 10),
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
                _ShopCard(p: p),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.p});

  final Map<String, dynamic> p;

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
          if (phone.isNotEmpty || (lat != null && lon != null)) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (phone.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => launchUrl(
                        Uri(scheme: 'tel', path: phone.replaceAll(' ', '')),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                      ),
                      icon: const Icon(Icons.call_outlined, size: 18),
                      label: const Text('Appeler'),
                    ),
                  ),
                if (phone.isNotEmpty && lat != null) const SizedBox(width: 10),
                if (lat != null && lon != null)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(
                          'https://www.google.com/maps/dir/?api=1&destination=$lat,$lon',
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 42),
                      ),
                      icon: const Icon(Icons.directions_outlined, size: 18),
                      label: const Text('Itinéraire'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
