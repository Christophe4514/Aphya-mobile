import 'package:flutter/material.dart';

import '../../components/lot_info.dart';

import '../../components/ui.dart';
import '../../utils/app_colors.dart';

/// Saisie du paiement au comptoir, avec les mêmes règles que le site :
/// espèces (montant reçu facultatif), Mobile Money (opérateur, numéro, référence SMS)
/// ou carte (numéro d'autorisation du terminal).
class PaymentForm extends StatefulWidget {
  const PaymentForm({
    super.key,
    required this.options,
    required this.total,
    required this.onSubmit,
    this.paperNeeded = false,
    this.submitLabel = 'Encaisser',
  });

  final Map<String, dynamic> options;
  final String total;
  final bool paperNeeded;
  final String submitLabel;
  final Future<void> Function(Map<String, dynamic> payment) onSubmit;

  @override
  State<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<PaymentForm> {
  String _method = 'cash';
  String _operator = '';
  bool _paper = false;
  bool _busy = false;
  final _received = TextEditingController();
  final _phone = TextEditingController();
  final _reference = TextEditingController();

  @override
  void dispose() {
    _received.dispose();
    _phone.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await widget.onSubmit({
        'payment_method': _method,
        if (_method == 'cash') 'amount_received': _received.text,
        if (_method == 'mobile_money') ...{
          'payment_operator': _operator,
          'payment_phone': _phone.text,
        },
        if (_method != 'cash') 'payment_reference': _reference.text,
        'paper_checked': _paper,
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final methods = listOf(widget.options['methods']);
    final operators = listOf(widget.options['operators']);
    final hint = methods.firstWhere(
      (m) => m['value'] == _method,
      orElse: () => const {},
    )['hint'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'À encaisser : ${widget.total}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final m in methods)
              ChoiceChip(
                label: Text(m['label'] as String),
                selected: _method == m['value'],
                onSelected: (_) =>
                    setState(() => _method = m['value'] as String),
              ),
          ],
        ),
        if (hint is String && hint.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            hint,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (_method == 'cash')
          TextField(
            controller: _received,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Montant reçu (facultatif)',
            ),
          ),
        if (_method == 'mobile_money') ...[
          DropdownButtonFormField<String>(
            initialValue: _operator.isEmpty ? null : _operator,
            decoration: const InputDecoration(labelText: 'Opérateur'),
            items: [
              for (final o in operators)
                DropdownMenuItem(
                  value: o['value'] as String,
                  child: Text(o['label'] as String),
                ),
            ],
            onChanged: (v) => setState(() => _operator = v ?? ''),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Numéro du payeur',
              hintText: '0812345678',
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (_method != 'cash')
          TextField(
            controller: _reference,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: _method == 'card'
                  ? "Numéro d'autorisation du terminal"
                  : 'Référence de la transaction (SMS)',
            ),
          ),
        if (widget.paperNeeded)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _paper,
            onChanged: (v) => setState(() => _paper = v ?? false),
            title: const Text("J'ai vérifié l'ordonnance papier du patient"),
          ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Enregistrement…' : widget.submitLabel),
        ),
      ],
    );
  }
}

/// Reçu d'une vente : articles, total, mode de paiement, monnaie à rendre.
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.sale});

  final Map<String, dynamic> sale;

  @override
  Widget build(BuildContext context) => AppCard(
    color: AppColors.successSoft,
    borderColor: const Color(0xFFBBF7D0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vente #${sale['id']} · ${sale['date']}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        for (final i in listOf(sale['items'])) ...[
          Text('${i['quantity']} × ${i['name']} — ${i['price']}'),
          LotInfo(i['lot'] as Map<String, dynamic>?, forPatient: false),
          const SizedBox(height: 4),
        ],
        const Divider(),
        Text(
          'Total ${sale['total']} · ${sale['payment']}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        if ((sale['reference'] as String).isNotEmpty)
          Text('Référence ${sale['reference']}'),
        if (sale['change'] != null)
          Text(
            'Monnaie à rendre : ${sale['change']}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.success,
            ),
          ),
      ],
    ),
  );
}
