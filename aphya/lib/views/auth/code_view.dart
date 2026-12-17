import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/dynamic_form.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

/// Deuxième étape de connexion : code reçu par e-mail
/// (vérification de l'adresse du patient ou connexion en deux étapes).
class CodeView extends StatefulWidget {
  const CodeView({super.key, required this.step});

  final LoginStep step;

  @override
  State<CodeView> createState() => _CodeViewState();
}

class _CodeViewState extends State<CodeView> {
  final _code = TextEditingController();
  late LoginStep _step = widget.step;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_code.text.length != 6) {
      setState(() => _error = 'Le code contient 6 chiffres.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    try {
      final next = await SessionScope.read(context).verifyCode(_step, _code.text);
      if (next == null) {
        navigator.popUntil((r) => r.isFirst);
      } else {
        _code.clear();
        setState(() {
          _step = next;
          _info = next.message;
        });
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      final msg = await SessionScope.read(context).resendCode(_step);
      setState(() {
        _info = msg;
        _error = null;
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_step.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          const Icon(
            Icons.mark_email_read_outlined,
            size: 44,
            color: AppColors.primary,
          ),
          const SizedBox(height: 14),
          Text(
            _step.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.titleFont,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _info ?? _step.message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 22),
          TextField(
            key: const ValueKey('code'),
            controller: _code,
            autofocus: true,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontSize: 26,
              letterSpacing: 10,
              fontWeight: FontWeight.w800,
            ),
            decoration: const InputDecoration(counterText: '', hintText: '••••••'),
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            ErrorBox(_error!),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'Vérification…' : 'Valider'),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: _resend, child: const Text('Renvoyer un code')),
        ],
      ),
    );
  }
}
