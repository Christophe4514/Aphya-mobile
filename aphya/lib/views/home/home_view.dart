import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/sos_sheet.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../cycle/cycle_view.dart';
import '../messages/messages_view.dart';
import '../orders/orders_view.dart';
import '../prescriptions/prescriptions_view.dart';
import '../profile/notifications_view.dart';
import '../profile/profile_view.dart';
import '../treatments/treatments_view.dart';

/// Accueil patient, comme sur le site : salutation, recherche, urgence,
/// prise à confirmer, raccourcis groupés et ordonnances à servir.
class HomeView extends StatelessWidget {
  const HomeView({super.key, required this.onOpenTab});

  /// Ouvre un onglet : 1 Aphya Core, 2 AphyaPharma (avec une recherche), 3 Aphya Find, 4 Aphya Bot.
  final void Function(int tab, {String? query}) onOpenTab;

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    return ApiLoader(
      load: () => session.api.get('patient/home/'),
      builder: (context, data, reload) {
        final due = listOf(data['due']);
        final prescriptions = listOf(data['prescriptions']);
        final dossier = data['dossier'] as Map<String, dynamic>;
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            _Hero(
              greeting: data['greeting'] as String,
              firstName: data['first_name'] as String,
              unread: data['unread'] as int,
              onSearch: (q) => onOpenTab(2, query: q),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SosCard(),
                  if (due.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _DueCard(
                      intake: due.first,
                      more: due.length - 1,
                      onDone: reload,
                    ),
                  ],
                  const SectionTitle('Ma santé'),
                  _ActionGrid(
                    actions: [
                      _Action(
                        Icons.folder_open_rounded,
                        'Aphya Core',
                        'Dossier médical',
                        () => onOpenTab(1),
                      ),
                      _Action(
                        Icons.description_outlined,
                        'Mes ordonnances',
                        'Codes et suivi',
                        () => _push(context, const PrescriptionsView()),
                      ),
                      _Action(
                        Icons.notifications_active_outlined,
                        'Mes traitements',
                        'Prises du jour',
                        () => _push(context, const TreatmentsView()),
                      ),
                      _Action(
                        Icons.forum_outlined,
                        'Messages',
                        'Mes médecins',
                        () => _push(context, const MessagesView()),
                      ),
                      if (session.user?.isFemale ?? false)
                        _Action(
                          Icons.calendar_month_outlined,
                          'Mon cycle',
                          'Suivi des règles',
                          () => _push(context, const CycleView()),
                        ),
                      _Action(
                        Icons.smart_toy_outlined,
                        'Aphya Bot',
                        'Vérifier un médicament',
                        () => onOpenTab(4),
                      ),
                    ],
                  ),
                  const SectionTitle('Pharmacie'),
                  _ActionGrid(
                    actions: [
                      _Action(
                        Icons.medication_outlined,
                        'AphyaPharma',
                        'Trouver un médicament',
                        () => onOpenTab(2),
                      ),
                      _Action(
                        Icons.map_outlined,
                        'Aphya Find',
                        'Pharmacies proches',
                        () => onOpenTab(3),
                      ),
                      _Action(
                        Icons.shopping_bag_outlined,
                        'Mes commandes',
                        'Réservations',
                        () => _push(context, const OrdersView()),
                      ),
                    ],
                  ),
                  SectionTitle(
                    'Ordonnances à servir',
                    action: prescriptions.isEmpty ? null : 'Tout voir',
                    onAction: () => _push(context, const PrescriptionsView()),
                  ),
                  if (prescriptions.isEmpty)
                    const EmptyState(
                      icon: Icons.description_outlined,
                      title: 'Aucune ordonnance en attente',
                      message: 'Les ordonnances de vos médecins arrivent ici.',
                    )
                  else
                    for (final rx in prescriptions) ...[
                      PrescriptionTile(
                        rx: rx,
                        onTap: () => _push(context, const PrescriptionsView()),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SectionTitle('Mon dossier'),
                  _DossierCard(dossier: dossier, onOpen: () => onOpenTab(1)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}

class _Hero extends StatefulWidget {
  const _Hero({
    required this.greeting,
    required this.firstName,
    required this.unread,
    required this.onSearch,
  });

  final String greeting;
  final String firstName;
  final int unread;
  final ValueChanged<String> onSearch;

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submit() {
    widget.onSearch(_search.text.trim());
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final user = SessionScope.of(context).user!;
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 12,
        16,
        22,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.navy],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AphyaLogo(size: 24, light: true),
              const Spacer(),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationsView()),
                ),
                icon: Badge(
                  isLabelVisible: widget.unread > 0,
                  label: Text('${widget.unread}'),
                  backgroundColor: AppColors.danger,
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const ProfileView())),
                child: InitialsAvatar(user.initials, size: 38, light: true),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '${widget.greeting}, ${widget.firstName}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'De quoi avez-vous besoin ?',
            style: TextStyle(
              fontFamily: AppTheme.titleFont,
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Trouvez, réservez et récupérez votre médicament.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: 'Paracétamol, Amoxicilline…',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textHint,
              ),
              suffixIcon: Padding(
                padding: const EdgeInsets.all(6),
                child: IconButton.filled(
                  tooltip: 'Rechercher',
                  onPressed: _submit,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SosCard extends StatelessWidget {
  const _SosCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.dangerSoft,
      borderColor: const Color(0xFFFECACA),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          const IconTile(
            Icons.emergency_outlined,
            color: AppColors.danger,
            background: Colors.white,
            size: 42,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Une urgence ?',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.dangerText,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Votre Pass santé et votre personne à prévenir, en un geste.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.dangerText,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: () => showSosSheet(context),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(68, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text(
              'SOS',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _DueCard extends StatefulWidget {
  const _DueCard({
    required this.intake,
    required this.more,
    required this.onDone,
  });

  final Map<String, dynamic> intake;
  final int more;
  final Future<void> Function() onDone;

  @override
  State<_DueCard> createState() => _DueCardState();
}

class _DueCardState extends State<_DueCard> {
  bool _busy = false;

  Future<void> _record(String action) async {
    setState(() => _busy = true);
    final session = SessionScope.read(context);
    try {
      final res = await session.api.post(
        'patient/treatments/${widget.intake['id']}/',
        {'action': action},
      );
      if (mounted) showMessage(context, res['message'] as String);
      await widget.onDone();
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.intake;
    return AppCard(
      borderColor: AppColors.primaryLine,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.notifications_active_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              SizedBox(width: 6),
              Text(
                'À prendre maintenant',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  i['time'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i['medication'] as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      i['dosage'] as String,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    if (widget.more > 0)
                      Text(
                        'Et ${widget.more} autre${widget.more > 1 ? 's' : ''} prise${widget.more > 1 ? 's' : ''}',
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _record('taken'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text("J'ai pris"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _record('skipped'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('Pas prise'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Action {
  const _Action(this.icon, this.title, this.subtitle, this.onTap);

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({required this.actions});

  final List<_Action> actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final width = (c.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final a in actions)
              SizedBox(
                width: width,
                child: AppCard(
                  onTap: a.onTap,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconTile(a.icon, size: 40),
                      const SizedBox(height: 12),
                      Text(
                        a.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        a.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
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
}

class _DossierCard extends StatelessWidget {
  const _DossierCard({required this.dossier, required this.onOpen});

  final Map<String, dynamic> dossier;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final percent = dossier['percent'] as int;
    final missing = (dossier['missing'] as List).cast<String>();
    return AppCard(
      onTap: onOpen,
      child: Row(
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: percent / 100,
                  strokeWidth: 5,
                  backgroundColor: AppColors.primarySoft,
                  color: AppColors.primary,
                ),
                Text(
                  '$percent %',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aphya Core : ${dossier['done']}/${dossier['total']} sections',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  missing.isEmpty
                      ? 'Votre dossier est complet.'
                      : 'À compléter : ${missing.take(2).join(', ')}${missing.length > 2 ? '…' : ''}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        ],
      ),
    );
  }
}
