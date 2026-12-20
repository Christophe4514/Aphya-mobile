import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../components/lot_info.dart';

import '../../api/api_client.dart';
import '../../api/cart.dart';
import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/page.dart';
import '../../components/product_image.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../main_shell.dart';
import '../pharma/catalog_widgets.dart';
import 'orders_view.dart';

/// Mon panier, comme sur le site : un panier par pharmacie, quantités,
/// contrôle ordonnance et allergies, puis « Réserver » (paiement au retrait)
/// ou « Acheter » (Mobile Money envoyé à la pharmacie, qui confirme la
/// réception). `buyPharmacyId` ouvre directement le paiement de cette pharmacie.
class CartView extends StatefulWidget {
  const CartView({super.key, this.buyPharmacyId});

  final int? buyPharmacyId;

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  /// Infos à jour du serveur pour chaque ligne (ordonnance, allergies).
  final Map<int, Map<String, dynamic>> _server = {};
  bool _checking = true;
  int? _busyPharmacy;
  String? _error;

  /// Numéros Mobile Money de chaque pharmacie et opérateurs acceptés.
  final Map<int, List<Map<String, dynamic>>> _payTo = {};
  List<Map<String, dynamic>> _operators = const [];
  bool _autoBuyDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _check();
      final id = widget.buyPharmacyId;
      if (!mounted || id == null || _autoBuyDone) return;
      _autoBuyDone = true;
      if (CartScope.read(context).byPharmacy.containsKey(id)) _buy(id);
    });
  }

  Future<void> _check() async {
    final cart = CartScope.read(context);
    if (cart.isEmpty) {
      setState(() => _checking = false);
      return;
    }
    try {
      final data = await SessionScope.read(
        context,
      ).api.post('patient/cart/', cart.payload());
      if (!mounted) return;
      final missing = (data['missing'] as List? ?? const []).length;
      cart.syncFrom(data);
      setState(() {
        _server.clear();
        _payTo.clear();
        _operators = listOf(data['operators']);
        for (final g in listOf(data['groups'])) {
          final ph = g['pharmacy'];
          if (ph is Map && ph['id'] is int) {
            _payTo[ph['id'] as int] = listOf(g['pay_to']);
          }
          for (final l in listOf(g['lines'])) {
            _server[l['stock_id'] as int] = l;
          }
        }
        _error = missing > 0
            ? '$missing produit${missing > 1 ? 's ne sont' : " n'est"} plus disponible${missing > 1 ? 's' : ''} : '
                  'retiré${missing > 1 ? 's' : ''} du panier.'
            : null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  /// Lignes de cette pharmacie à péremption proche (d'après le serveur).
  List<String> _nearExpiry(int pharmacyId) => [
    for (final l
        in CartScope.read(context).byPharmacy[pharmacyId] ?? const <CartLine>[])
      if (nearExpiryOf(_server[l.stockId] ?? const {}) case final n?)
        '${l.name} : expire le ${n['expiry']}',
  ];

  /// « Acheter » : feuille de paiement Mobile Money, puis commande payée.
  Future<void> _buy(int pharmacyId) async {
    final lines =
        CartScope.read(context).byPharmacy[pharmacyId] ?? const <CartLine>[];
    if (lines.isEmpty) return;
    final total = lines.fold<num>(0, (a, l) => a + l.price * l.quantity);
    final payTo = _payTo[pharmacyId] ?? const [];
    if (payTo.isEmpty) {
      showMessage(
        context,
        "Cette pharmacie n'a pas encore de numéro Mobile Money : réservez et payez au retrait.",
      );
      return;
    }
    final payment = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _BuySheet(
        lines: lines,
        pharmacy: lines.first.pharmacy,
        total: total,
        payTo: payTo,
        operators: _operators,
      ),
    );
    if (payment == null || !mounted) return;
    await _reserve(pharmacyId, payment: payment);
  }

  Future<void> _reserve(
    int pharmacyId, {
    bool confirm = false,
    bool confirmExpiry = false,
    Map<String, String>? payment,
  }) async {
    final cart = CartScope.read(context);
    final api = SessionScope.read(context).api;
    // Même règle que le site : un lot proche de la péremption se confirme
    // au moment de réserver.
    final near = _nearExpiry(pharmacyId);
    if (near.isNotEmpty && !confirmExpiry) {
      if (!await _confirmExpiry(near.join('\n'))) return;
      if (!mounted) return;
      confirmExpiry = true;
    }
    setState(() => _busyPharmacy = pharmacyId);
    try {
      final res = await api.post('patient/orders/', {
        ...cart.payload(pharmacyId),
        'confirm_allergy': confirm,
        'confirm_expiry': confirmExpiry,
        if (payment != null) ...{'mode': 'buy', ...payment},
      });
      if (!mounted) return;
      cart.removePharmacy(pharmacyId);
      showMessage(context, res['detail'] as String);
      final order = res['order'] as Map<String, dynamic>;
      final route = MaterialPageRoute<void>(
        builder: (_) => OrderDetailView(orderId: order['id'] as int),
      );
      if (cart.isEmpty) {
        Navigator.of(context).pushReplacement(route);
      } else {
        Navigator.of(context).push(route);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.needsExpiryConfirmation && !confirmExpiry) {
        // Le serveur a vu une date que le téléphone ne connaissait pas encore.
        await _check();
        if (!mounted) return;
        final ok = await _confirmExpiry(e.message);
        if (ok && mounted) {
          return _reserve(
            pharmacyId,
            confirm: confirm,
            confirmExpiry: true,
            payment: payment,
          );
        }
      } else if (e.needsConfirmation && !confirm) {
        final ok = await _confirmAllergy(e.message);
        if (ok && mounted) {
          return _reserve(
            pharmacyId,
            confirm: true,
            confirmExpiry: confirmExpiry,
            payment: payment,
          );
        }
      } else {
        showMessage(context, e.message);
      }
    } finally {
      if (mounted) setState(() => _busyPharmacy = null);
    }
  }

  Future<bool> _confirmExpiry(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(
            Icons.event_busy_rounded,
            color: AppColors.warning,
            size: 32,
          ),
          title: const Text('Péremption proche'),
          content: Text(
            '$message\n\nVérifiez que vous aurez fini le traitement avant cette date.',
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Continuer'),
            ),
          ],
        ),
      ) ??
      false;

  Future<bool> _confirmAllergy(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.danger,
            size: 32,
          ),
          title: const Text('Alerte allergie'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(c, true),
              child: const Text("J'ai eu l'avis d'un soignant"),
            ),
          ],
        ),
      ) ??
      false;

  void _goSearch() {
    MainShell.requestTab(1);
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final cart = CartScope.of(context);
    final groups = cart.byPharmacy;
    return AppPage(
      title: 'Mon panier',
      subtitle: 'Réservez (payé au retrait) ou achetez par Mobile Money.',
      actions: [
        if (!cart.isEmpty)
          TextButton.icon(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Vider le panier ?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Non'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Vider'),
                    ),
                  ],
                ),
              );
              if (ok == true) cart.clear();
            },
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Vider'),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          ),
      ],
      body: _checking
          ? const Center(child: AphyaLoader())
          : cart.isEmpty
          ? _Empty(onSearch: _goSearch)
          : RefreshIndicator(
              onRefresh: _check,
              child: PageList(
                top: 6,
                children: [
                  if (_error != null) ...[
                    AppCard(
                      color: AppColors.warningSoft,
                      borderColor: const Color(0xFFFED7AA),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (groups.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Une réservation = une pharmacie. Vous avez ${groups.length} pharmacies : '
                              'réservez chacune séparément.',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final entry in groups.entries) ...[
                    _PharmacyCart(
                      lines: entry.value,
                      server: _server,
                      busy: _busyPharmacy == entry.key,
                      onReserve: _busyPharmacy == null
                          ? () => _reserve(entry.key)
                          : null,
                      onBuy:
                          _busyPharmacy == null &&
                              (_payTo[entry.key] ?? const []).isNotEmpty
                          ? () => _buy(entry.key)
                          : null,
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onSearch});

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) => PageList(
    top: 30,
    children: [
      Center(
        child: Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(
            color: AppColors.primarySoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.shopping_basket_outlined,
            size: 44,
            color: AppColors.primary,
          ),
        ),
      ),
      const SizedBox(height: 18),
      const Text(
        'Votre panier est vide',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: AppTheme.titleFont,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Cherchez un médicament et réservez-le dans la pharmacie de votre choix.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.textSecondary, height: 1.45),
      ),
      const SizedBox(height: 20),
      Center(
        child: FilledButton.icon(
          onPressed: onSearch,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 26),
          ),
          icon: const Icon(Icons.search_rounded),
          label: const Text('Chercher'),
        ),
      ),
    ],
  );
}

class _PharmacyCart extends StatelessWidget {
  const _PharmacyCart({
    required this.lines,
    required this.server,
    required this.busy,
    required this.onReserve,
    required this.onBuy,
  });

  final List<CartLine> lines;
  final Map<int, Map<String, dynamic>> server;
  final bool busy;
  final VoidCallback? onReserve;
  final VoidCallback? onBuy;

  @override
  Widget build(BuildContext context) {
    final cart = CartScope.of(context);
    final total = lines.fold<num>(0, (a, l) => a + l.price * l.quantity);
    final boxes = lines.fold<int>(0, (a, l) => a + l.quantity);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                const IconTile(Icons.local_pharmacy_rounded, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lines.first.pharmacy,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      Text(
                        '${lines.length} produit${lines.length > 1 ? 's' : ''} · $boxes boîte${boxes > 1 ? 's' : ''}',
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
          ),
          const Divider(height: 1),
          for (final (i, l) in lines.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            _Line(line: l, info: server[l.stockId], cart: cart),
          ],
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    Text(
                      formatF(total),
                      style: const TextStyle(
                        fontFamily: AppTheme.titleFont,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (busy)
                  const SizedBox(
                    height: 48,
                    child: Center(child: AphyaLoader(size: 28)),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onReserve,
                          icon: const Icon(
                            Icons.event_available_rounded,
                            size: 19,
                          ),
                          label: const Text('Réserver'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: onBuy,
                          icon: const Icon(
                            Icons.shopping_bag_rounded,
                            size: 19,
                          ),
                          label: const Text('Acheter'),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                Text(
                  onBuy == null
                      ? 'Réserver : vous payez au retrait. Achat Mobile Money indisponible pour cette pharmacie.'
                      : 'Réserver : vous payez au retrait. Acheter : vous payez maintenant par Mobile Money.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.35,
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

/// Opérateur Mobile Money deviné d'après un numéro congolais
/// (Vodacom → M-Pesa, Orange, Airtel, Africell → Afrimoney).
String? operatorForPhone(String phone) {
  var d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('243')) d = d.substring(3);
  if (d.startsWith('0')) d = d.substring(1);
  if (d.length < 2) return null;
  return switch (d.substring(0, 2)) {
    '81' || '82' || '83' => 'mpesa',
    '80' || '84' || '85' || '89' => 'orange',
    '97' || '98' || '99' => 'airtel',
    '90' => 'afrimoney',
    _ => null,
  };
}

/// Paiement Mobile Money : numéro(s) de la pharmacie, opérateur, numéro
/// payeur et référence du SMS de confirmation.
class _BuySheet extends StatefulWidget {
  const _BuySheet({
    required this.lines,
    required this.pharmacy,
    required this.total,
    required this.payTo,
    required this.operators,
  });

  final List<CartLine> lines;
  final String pharmacy;
  final num total;
  final List<Map<String, dynamic>> payTo;
  final List<Map<String, dynamic>> operators;

  @override
  State<_BuySheet> createState() => _BuySheetState();
}

class _BuySheetState extends State<_BuySheet> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _ref = TextEditingController();
  String? _operator;

  /// Le patient a choisi l'opérateur lui-même : on ne le devine plus.
  bool _operatorPicked = false;
  bool _showLines = false;

  @override
  void initState() {
    super.initState();
    _phone.text = SessionScope.read(context).user?.phone ?? '';
    _operator = operatorForPhone(_phone.text);
    _phone.addListener(() {
      if (_operatorPicked) return;
      final guess = operatorForPhone(_phone.text);
      if (guess != null && guess != _operator) {
        setState(() => _operator = guess);
      }
    });
  }

  int _boxes() => widget.lines.fold<int>(0, (a, l) => a + l.quantity);

  void _copy(String text, String done) {
    Clipboard.setData(ClipboardData(text: text));
    showMessage(context, done);
  }

  @override
  void dispose() {
    _phone.dispose();
    _ref.dispose();
    super.dispose();
  }

  void _submit() {
    if (_operator == null) {
      showMessage(context, "Choisissez l'opérateur utilisé.");
      return;
    }
    if (!(_form.currentState?.validate() ?? false)) return;
    Navigator.pop(context, {
      'payment_operator': _operator!,
      'payment_phone': _phone.text.trim(),
      'payment_reference': _ref.text
          .replaceAll(RegExp(r'\s+'), '')
          .toUpperCase(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Acheter maintenant',
                style: TextStyle(
                  fontFamily: AppTheme.titleFont,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              // Récapitulatif : ce que le patient paie, ligne par ligne.
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _showLines = !_showLines),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.pharmacy,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${widget.lines.length} produit${widget.lines.length > 1 ? 's' : ''} · '
                                  '${_boxes()} boîte${_boxes() > 1 ? 's' : ''}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatF(widget.total),
                            style: const TextStyle(
                              fontFamily: AppTheme.titleFont,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Icon(
                            _showLines
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                      if (_showLines) ...[
                        const Divider(height: 16),
                        for (final l in widget.lines)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${l.quantity} × ${l.name}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                                Text(
                                  formatF(l.price * l.quantity),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 24),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '1. Envoyez ${formatF(widget.total)} à :',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => _copy(
                      widget.total.round().toString(),
                      'Montant copié.',
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Montant'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final a in widget.payTo)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${a['number']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              [a['provider'], a['holder']]
                                  .where((e) => '${e ?? ''}'.isNotEmpty)
                                  .join(' · '),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copier',
                        onPressed: () =>
                            _copy('${a['number']}', 'Numéro copié.'),
                        icon: const Icon(Icons.copy_rounded, size: 19),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                '2. Indiquez le paiement effectué :',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Numéro qui a payé',
                  prefixIcon: Icon(Icons.phone_android_rounded),
                ),
                validator: (v) =>
                    (v ?? '').replaceAll(RegExp(r'\D'), '').length < 9
                    ? 'Numéro incomplet.'
                    : null,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final o in widget.operators)
                    ChoiceChip(
                      label: Text('${o['label']}'),
                      selected: _operator == o['value'],
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onSelected: (_) => setState(() {
                        _operatorPicked = true;
                        _operator = o['value'] as String;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ref,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Référence du SMS de confirmation',
                  prefixIcon: Icon(Icons.receipt_long_rounded),
                ),
                validator: (v) => (v ?? '').trim().length < 4
                    ? 'Recopiez la référence reçue par SMS.'
                    : null,
              ),
              const SizedBox(height: 10),
              const Text(
                'La pharmacie vérifie la réception puis confirme votre achat. '
                'Vous retirez ensuite vos médicaments sans payer.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text("J'ai payé, valider l'achat"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.line, required this.info, required this.cart});

  final CartLine line;
  final Map<String, dynamic>? info;
  final Cart cart;

  @override
  Widget build(BuildContext context) {
    final alerts = (info?['alerts'] as List? ?? const []).cast<String>();
    final rx = (info?['prescription'] ?? '') as String;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductThumb(url: line.image, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    if (line.molecule.isNotEmpty)
                      Text(
                        line.molecule,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatF(line.price)} / boîte',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    if (info?['lot'] is Map)
                      LotInfo(
                        (info!['lot'] as Map).cast<String, dynamic>(),
                        warn: nearExpiryOf(info!) != null,
                      ),
                    if (nearExpiryOf(info ?? const {}) case final n?)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Tag(
                          'Expire le ${n['expiry']}',
                          color: AppColors.warning,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                formatF(line.price * line.quantity),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              IconButton(
                tooltip: 'Retirer',
                visualDensity: VisualDensity.compact,
                onPressed: () => cart.remove(line.stockId),
                icon: const Icon(
                  Icons.close_rounded,
                  size: 19,
                  color: AppColors.textHint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _Stepper(
                value: line.quantity,
                max: line.max,
                onChanged: (v) => cart.setQuantity(line.stockId, v),
              ),
              const SizedBox(width: 10),
              if (rx.isNotEmpty)
                Flexible(
                  child: Tag(
                    rx,
                    color: rx.startsWith('Couvert')
                        ? AppColors.success
                        : AppColors.warning,
                    icon: Icons.description_outlined,
                  ),
                )
              else if (line.rx)
                const Flexible(
                  child: Tag('Sur ordonnance', color: AppColors.warning),
                ),
            ],
          ),
          for (final a in alerts)
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 17,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      a,
                      style: const TextStyle(
                        color: AppColors.dangerText,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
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

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, String tip, VoidCallback? onTap) => IconButton(
      tooltip: tip,
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      icon: Icon(icon, size: 18),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(
            value <= 1 ? Icons.delete_outline_rounded : Icons.remove_rounded,
            'Diminuer',
            () => onChanged(value - 1),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          btn(
            Icons.add_rounded,
            'Augmenter',
            value >= max ? null : () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}
