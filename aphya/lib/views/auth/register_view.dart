import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/auth_widgets.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import 'code_view.dart';

/// Inscription d'un patient en trois étapes courtes (identité, coordonnées,
/// mot de passe). Mêmes champs et mêmes contrôles que sur le site ; un code de
/// vérification est ensuite envoyé par e-mail.
class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  static const _steps = [
    (
      title: 'Qui êtes-vous ?',
      subtitle: 'Ces informations ouvrent votre dossier Aphya Core.',
      fields: ['first_name', 'last_name', 'gender', 'date_of_birth'],
    ),
    (
      title: 'Vos coordonnées',
      subtitle: 'Pour vous connecter et recevoir vos codes et rappels.',
      fields: ['phone', 'email', 'city'],
    ),
    (
      title: 'Votre mot de passe',
      subtitle: 'Choisissez-le solide : il protège vos données de santé.',
      fields: ['password1', 'password2'],
    ),
  ];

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
  int _step = 0;
  bool _forward = true;
  String? _gender;
  DateTime? _birth;
  bool _busy = false;
  bool _tried = false;
  String? _error;
  Map<String, dynamic> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    // Les règles du mot de passe se cochent au fil de la saisie.
    _c['password1']!.addListener(_refresh);
    _c['password2']!.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  String? _email(String? v) {
    final text = (v ?? '').trim();
    if (text.isEmpty) return 'Champ obligatoire';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return 'Adresse e-mail invalide';
    }
    return null;
  }

  String? _serverError(String name) {
    final list = _fieldErrors[name];
    return list is List && list.isNotEmpty ? '${list.first}' : null;
  }

  bool get _passwordLong => _c['password1']!.text.length >= 8;
  bool get _passwordNotDigits =>
      _c['password1']!.text.isNotEmpty &&
      !RegExp(r'^\d+$').hasMatch(_c['password1']!.text);
  bool get _passwordsMatch =>
      _c['password2']!.text.isNotEmpty &&
      _c['password1']!.text == _c['password2']!.text;

  bool _stepValid() {
    setState(() => _tried = true);
    final ok = _form.currentState!.validate();
    if (_step == 0 && (_gender == null || _birth == null)) return false;
    if (_step == 2 &&
        !(_passwordLong && _passwordNotDigits && _passwordsMatch)) {
      return false;
    }
    return ok;
  }

  void _goTo(int step) => setState(() {
    _forward = step > _step;
    _step = step;
    _tried = false;
  });

  void _next() {
    if (!_stepValid()) return;
    FocusScope.of(context).unfocus();
    if (_step < _steps.length - 1) {
      _goTo(_step + 1);
    } else {
      _submit();
    }
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).maybePop();
    } else {
      _goTo(_step - 1);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = const {};
    });
    final navigator = Navigator.of(context);
    try {
      final step = await SessionScope.read(context).register({
        for (final e in _c.entries) e.key: e.value.text.trim(),
        'phone': PhoneField.national(_c['phone']!.text),
        'gender': _gender,
        'date_of_birth': _birth!.toIso8601String().substring(0, 10),
      });
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => CodeView(step: step)),
      );
    } on ApiException catch (e) {
      final errors = (e.data['errors'] as Map<String, dynamic>?) ?? const {};
      // Revient à la première étape qui contient une erreur.
      final first = _steps.indexWhere((s) => s.fields.any(errors.containsKey));
      setState(() {
        _error = e.message;
        _fieldErrors = errors;
        if (first >= 0 && first != _step) {
          _forward = false;
          _step = first;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_step];
    final last = _step == _steps.length - 1;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AuthScaffold(
        title: step.title,
        subtitle: step.subtitle,
        showBack: true,
        onBack: _back,
        header: _StepHeader(step: _step, count: _steps.length),
        children: [
          Form(
            key: _form,
            autovalidateMode: _tried
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final incoming = child.key == ValueKey(_step);
                final dx = (incoming == _forward) ? 0.12 : -0.12;
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: Offset(dx, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              child: KeyedSubtree(
                key: ValueKey(_step),
                child: switch (_step) {
                  0 => _identity(),
                  1 => _contact(),
                  _ => _security(),
                },
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            NoticeBox(_error!),
          ],
          const SizedBox(height: 22),
          BusyButton(
            label: last ? 'Créer mon compte' : 'Continuer',
            icon: last ? null : Icons.arrow_forward_rounded,
            busy: _busy,
            onPressed: _next,
          ),
          const SizedBox(height: 18),
          const Text(
            'Un code de vérification vous sera envoyé par e-mail.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _gap() => const SizedBox(height: 16);

  Widget _text(
    String name,
    String label, {
    TextInputType? type,
    String? hint,
    IconData? icon,
    FormFieldValidator<String>? validator,
    bool required = true,
    TextCapitalization caps = TextCapitalization.none,
    Iterable<String>? autofill,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FieldLabel(label),
      TextFormField(
        controller: _c[name],
        keyboardType: type,
        textCapitalization: caps,
        textInputAction: TextInputAction.next,
        autofillHints: autofill,
        validator: validator ?? (required ? _required : null),
        style: const TextStyle(fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          errorText: _serverError(name),
          prefixIcon: icon == null ? null : Icon(icon, size: 20),
        ),
      ),
    ],
  );

  Widget _identity() {
    final birth = _birth;
    final missingGender = _tried && _gender == null;
    final missingBirth = _tried && _birth == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _text(
          'first_name',
          'Prénom',
          hint: 'Grâce',
          caps: TextCapitalization.words,
          autofill: const [AutofillHints.givenName],
        ),
        _gap(),
        _text(
          'last_name',
          'Nom de famille',
          hint: 'Ilunga',
          caps: TextCapitalization.words,
          autofill: const [AutofillHints.familyName],
        ),
        _gap(),
        const FieldLabel('Sexe'),
        Row(
          children: [
            Expanded(
              child: _ChoiceTile(
                label: 'Femme',
                icon: Icons.female_rounded,
                selected: _gender == 'F',
                error: missingGender,
                onTap: () => setState(() => _gender = 'F'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ChoiceTile(
                label: 'Homme',
                icon: Icons.male_rounded,
                selected: _gender == 'M',
                error: missingGender,
                onTap: () => setState(() => _gender = 'M'),
              ),
            ),
          ],
        ),
        if (missingGender || _serverError('gender') != null)
          _FieldError(_serverError('gender') ?? 'Choisissez une option'),
        _gap(),
        const FieldLabel('Date de naissance'),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _birth ?? DateTime(1995),
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
              initialEntryMode: DatePickerEntryMode.calendarOnly,
              helpText: 'Date de naissance',
            );
            if (picked != null) setState(() => _birth = picked);
          },
          child: InputDecorator(
            isEmpty: birth == null,
            decoration: InputDecoration(
              hintText: 'JJ/MM/AAAA',
              errorText: missingBirth
                  ? 'Choisissez votre date de naissance'
                  : _serverError('date_of_birth'),
              prefixIcon: const Icon(Icons.cake_outlined, size: 20),
              suffixIcon: const Icon(Icons.expand_more_rounded),
            ),
            child: Text(
              birth == null
                  ? ''
                  : '${birth.day.toString().padLeft(2, '0')}/'
                        '${birth.month.toString().padLeft(2, '0')}/${birth.year}',
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _contact() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const FieldLabel('Numéro de téléphone'),
      PhoneField(controller: _c['phone']!),
      if (_serverError('phone') != null) _FieldError(_serverError('phone')!),
      _gap(),
      _text(
        'email',
        'E-mail',
        type: TextInputType.emailAddress,
        hint: 'nom@exemple.cd',
        icon: Icons.alternate_email_rounded,
        validator: _email,
        autofill: const [AutofillHints.email],
      ),
      _gap(),
      _text(
        'city',
        'Ville (facultatif)',
        hint: 'Kinshasa',
        icon: Icons.location_city_rounded,
        required: false,
        caps: TextCapitalization.words,
        autofill: const [AutofillHints.addressCity],
      ),
    ],
  );

  Widget _security() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const FieldLabel('Mot de passe'),
      PasswordField(
        controller: _c['password1']!,
        hint: 'Au moins 8 caractères',
        textInputAction: TextInputAction.next,
        newPassword: true,
        errorText: _serverError('password1'),
      ),
      _gap(),
      const FieldLabel('Confirmer le mot de passe'),
      PasswordField(
        controller: _c['password2']!,
        hint: 'Le même mot de passe',
        newPassword: true,
        errorText: _serverError('password2'),
        onSubmitted: (_) => _next(),
      ),
      const SizedBox(height: 14),
      _Rule('8 caractères au minimum', _passwordLong, _tried),
      _Rule('Pas uniquement des chiffres', _passwordNotDigits, _tried),
      _Rule('Les deux mots de passe sont identiques', _passwordsMatch, _tried),
    ],
  );
}

/// Bandeau de l'inscription : retour, « Étape x sur 3 » et barre de progression.
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Créer un compte patient',
        style: TextStyle(
          fontFamily: AppTheme.titleFont,
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Étape ${step + 1} sur $count',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.8),
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  height: 6,
                  color: Colors.white.withValues(alpha: 0.22),
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    widthFactor: i <= step ? 1 : 0,
                    heightFactor: 1,
                    child: const ColoredBox(color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ],
  );
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.error = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 52,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected
                    ? AppColors.primary
                    : error
                    ? AppColors.danger
                    : AppColors.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.primary : AppColors.textBody,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, left: 12),
    child: Text(
      text,
      style: const TextStyle(color: AppColors.danger, fontSize: 12),
    ),
  );
}

/// Règle du mot de passe, cochée quand elle est respectée.
class _Rule extends StatelessWidget {
  const _Rule(this.text, this.ok, this.tried);

  final String text;
  final bool ok;
  final bool tried;

  @override
  Widget build(BuildContext context) {
    final color = ok
        ? AppColors.success
        : tried
        ? AppColors.danger
        : AppColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              ok
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              key: ValueKey(ok),
              size: 18,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.5,
                color: ok ? AppColors.success : AppColors.textBody,
                fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
