import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/page.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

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

/// Numéro congolais accepté pour le Mobile Money (même règle que le serveur).
bool isCongoleseMobile(String phone) => RegExp(
  r'^(?:\+?243|0)?[89]\d{8}$',
).hasMatch(phone.replaceAll(RegExp(r'[\s.\-()]'), ''));

/// Ouvre le paiement Mobile Money d'une commande déjà réservée ([order] : détail
/// renvoyé par le serveur, avec `pay_to` et `operators`). Vrai si le paiement
/// a été transmis à la pharmacie.
Future<bool> showPaySheet(
  BuildContext context,
  Map<String, dynamic> order,
) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PaySheet(order: order),
    ) ??
    false;

/// Numéro(s) de la pharmacie, opérateur, numéro payeur et référence du SMS.
/// La feuille reste ouverte tant que le serveur n'a pas accepté : un refus ne
/// fait pas perdre ce que le patient a saisi.
class _PaySheet extends StatefulWidget {
  const _PaySheet({required this.order});

  final Map<String, dynamic> order;

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  late final int _orderId = widget.order['id'] as int;
  late final num _total = widget.order['total'] as num;
  late final _items = listOf(widget.order['items']);
  late final _payTo = listOf(widget.order['pay_to']);
  late final _operators = listOf(widget.order['operators']);
  bool _sending = false;
  String? _error;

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
    // Un numéro étranger ne peut pas payer : il n'est pas proposé.
    final mine = SessionScope.read(context).user?.phone ?? '';
    if (isCongoleseMobile(mine)) _phone.text = mine;
    _operator = operatorForPhone(_phone.text);
    _phone.addListener(() {
      if (_operatorPicked) return;
      final guess = operatorForPhone(_phone.text);
      if (guess != null && guess != _operator) {
        setState(() => _operator = guess);
      }
    });
  }

  int _boxes() => _items.fold<int>(0, (a, i) => a + (i['quantity'] as int));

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

  Future<void> _submit() async {
    final valid = _form.currentState?.validate() ?? false;
    if (_operator == null) {
      setState(() => _error = "Choisissez l'opérateur utilisé.");
      return;
    }
    if (!valid) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await SessionScope.read(
        context,
      ).api.post('patient/orders/$_orderId/pay/', {
        'payment_operator': _operator!,
        'payment_phone': _phone.text.trim(),
        'payment_reference': _ref.text
            .replaceAll(RegExp(r'\s+'), '')
            .toUpperCase(),
      });
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = e.message;
        });
      }
    }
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
                'Payer maintenant',
                style: TextStyle(
                  fontFamily: AppTheme.titleFont,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Commande #$_orderId réservée : vos médicaments sont mis de côté.',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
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
                                  '${widget.order['pharmacy']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${_items.length} produit${_items.length > 1 ? 's' : ''} · '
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
                            formatF(_total),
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
                        for (final i in _items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${i['quantity']} × ${i['name']}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                                Text(
                                  '${i['total']}',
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
                      '1. Envoyez ${formatF(_total)} à :',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () =>
                        _copy(_total.round().toString(), 'Montant copié.'),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Montant'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final a in _payTo)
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
                validator: (v) => isCongoleseMobile(v ?? '')
                    ? null
                    : 'Numéro congolais attendu, par exemple 0812345678.',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final o in _operators)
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
              if (_error != null) ...[
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_sending)
                const SizedBox(
                  height: 48,
                  child: Center(child: AphyaLoader(size: 28)),
                )
              else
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
