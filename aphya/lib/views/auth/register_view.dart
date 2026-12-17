import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/dynamic_form.dart';
import '../../utils/app_colors.dart';
import 'code_view.dart';

/// Inscription d'un patient : mêmes champs et mêmes contrôles que sur le site,
/// puis code de vérification envoyé par e-mail.
class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _form = GlobalKey<FormState>();
  final _c = {
    for (final k in [
      'first_name',
      'last_name',
      'email',
      'phone',
      'city',
      'password1',
      'password2',
    ])
      k: TextEditingController(),
  };
  String? _gender;
  DateTime? _birth;
  bool _busy = false;
  String? _error;
  Map<String, dynamic> _fieldErrors = const {};

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  String? _serverError(String name) {
    final list = _fieldErrors[name];
    return list is List && list.isNotEmpty ? '${list.first}' : null;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_gender == null || _birth == null) {
      setState(() => _error = 'Indiquez votre sexe et votre date de naissance.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = const {};
    });
    final navigator = Navigator.of(context);
    try {
      final step = await SessionScope.read(context).register({
        for (final e in _c.entries) e.key: e.value.text.trim(),
        'gender': _gender,
        'date_of_birth': _birth!.toIso8601String().substring(0, 10),
      });
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => CodeView(step: step)),
      );
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _fieldErrors = (e.data['errors'] as Map<String, dynamic>?) ?? const {};
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _text(
    String name,
    String label, {
    TextInputType? type,
    bool obscure = false,
    bool required = true,
    String? hint,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: _c[name],
      keyboardType: type,
      obscureText: obscure,
      validator: required ? _required : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: _serverError(name),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final birth = _birth;
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un compte patient')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            const Text(
              "Votre dossier Aphya Core, vos ordonnances et vos réservations au même endroit. "
              "Un code de vérification vous sera envoyé par e-mail.",
              style: TextStyle(color: AppColors.textSecondary, height: 1.45),
            ),
            const SizedBox(height: 18),
            _text('first_name', 'Prénom'),
            _text('last_name', 'Nom de famille'),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: InputDecoration(
                labelText: 'Sexe',
                errorText: _serverError('gender'),
              ),
              items: const [
                DropdownMenuItem(value: 'F', child: Text('Femme')),
                DropdownMenuItem(value: 'M', child: Text('Homme')),
              ],
              onChanged: (v) => setState(() => _gender = v),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime(1995),
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _birth = picked);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Date de naissance',
                  errorText: _serverError('date_of_birth'),
                  suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
                ),
                child: Text(
                  birth == null
                      ? 'Choisir'
                      : '${birth.day.toString().padLeft(2, '0')}/${birth.month.toString().padLeft(2, '0')}/${birth.year}',
                ),
              ),
            ),
            const SizedBox(height: 14),
            _text('email', 'E-mail', type: TextInputType.emailAddress),
            _text('phone', 'Téléphone', type: TextInputType.phone, hint: '0812345678'),
            _text('city', 'Ville', required: false),
            _text('password1', 'Mot de passe', obscure: true,
                hint: '8 caractères minimum, pas uniquement des chiffres'),
            _text('password2', 'Confirmer le mot de passe', obscure: true),
            if (_error != null) ...[ErrorBox(_error!), const SizedBox(height: 14)],
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Création…' : 'Créer mon compte'),
            ),
          ],
        ),
      ),
    );
  }
}
