import 'package:flutter/material.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../api/api_client.dart';
import '../../api/api_config.dart';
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
    (title: 'Votre profil', subtitle: 'Vous êtes…', fields: <String>[]),
    (
      title: 'Qui êtes-vous ?',
      subtitle: 'Votre dossier Aphya Core.',
      fields: ['first_name', 'last_name', 'gender', 'date_of_birth'],
    ),
    (
      title: 'Vos coordonnées',
      subtitle: 'Pour vous connecter.',
      fields: ['phone', 'email', 'city'],
    ),
    (
      title: 'Votre mot de passe',
      subtitle: 'Il protège vos données.',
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
      k: k == 'phone' ? PhoneController() : TextEditingController(),
  };
  int _step = 0;

  /// Profil professionnel choisi (null : patient).
  _Pro? _pro;
  bool _proMode = false;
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
    final domain = text.split('@').last.toLowerCase();
    if (_tempDomains.contains(domain)) {
      return 'Les adresses e-mail temporaires ne sont pas acceptées';
    }
    if (_fakeDomains.contains(domain) ||
        RegExp(r'\.(test|example|invalid|localhost|local)$').hasMatch(domain)) {
      return "Cette adresse n'est pas réelle";
    }
    final fix = _typos[domain];
    if (fix != null) return 'Vouliez-vous dire …@$fix ?';
    return null;
  }

  // Le serveur fait le contrôle complet (domaine qui reçoit des e-mails, puis code
  // envoyé à l'adresse) ; ici, les erreurs les plus courantes, avant l'envoi.
  static const _tempDomains = {
    'yopmail.com',
    'yopmail.fr',
    'mailinator.com',
    'guerrillamail.com',
    '10minutemail.com',
    'temp-mail.org',
    'tempmail.com',
    'trashmail.com',
    'getnada.com',
    'maildrop.cc',
    'dispostable.com',
    'mail.tm',
    'jetable.org',
  };
  static const _fakeDomains = {
    'example.com',
    'example.net',
    'example.org',
    'exemple.com',
    'test.com',
  };
  static const _typos = {
    'gmial.com': 'gmail.com',
    'gmal.com': 'gmail.com',
    'gmail.co': 'gmail.com',
    'gmail.fr': 'gmail.com',
    'gamil.com': 'gmail.com',
    'gnail.com': 'gmail.com',
    'yaho.com': 'yahoo.com',
    'yahoo.co': 'yahoo.com',
    'hotmial.com': 'hotmail.com',
    'hotmail.co': 'hotmail.com',
    'outlok.com': 'outlook.com',
    'icloud.co': 'icloud.com',
  };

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
    if (_step == 0) return true;
    if (_step == 1 && (_gender == null || _birth == null)) return false;
    if (_step == 3 &&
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
    if (_step == 0 && _pro != null) {
      launchUrl(
        Uri.parse('${ApiConfig.baseUrl}${_pro!.path}'),
        mode: LaunchMode.inAppBrowserView,
      );
      return;
    }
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
        'phone': (_c['phone']! as PhoneController).international,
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
                  0 => _profile(),
                  1 => _identity(),
                  2 => _contact(),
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
            label: last
                ? 'Créer mon compte'
                : (_step == 0 && _pro != null)
                ? 'Continuer sur le site'
                : 'Continuer',
            icon: last
                ? null
                : (_step == 0 && _pro != null)
                ? Icons.open_in_new_rounded
                : Icons.arrow_forward_rounded,
            busy: _busy,
            onPressed: _next,
          ),
        ],
      ),
    );
  }

  Widget _gap() => const SizedBox(height: 16);

  Widget _profile() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _ProfileSwitch(
        pro: _proMode,
        onChanged: (pro) => setState(() {
          _proMode = pro;
          _pro = pro ? _Pro.values.first : null;
        }),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: _proMode
            ? Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _ProRoles(
                  selected: _pro ?? _Pro.values.first,
                  onChanged: (r) => setState(() => _pro = r),
                ),
              )
            : const SizedBox(width: double.infinity),
      ),
    ],
  );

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
      PhoneField(controller: _c['phone']! as PhoneController),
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
        'Créer un compte',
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

/// Métiers des professionnels : leur inscription (avec agrément) se fait sur le site.
enum _Pro {
  doctor('Médecin', Icons.medical_services_rounded, '/doctor/register/'),
  pharmacy('Pharmacie', Icons.local_pharmacy_rounded, '/pharmacy/register/'),
  bloodBank('Banque de sang', Icons.bloodtype_rounded, '/bloodbank/register/'),
  emergency('Urgences', Icons.emergency_rounded, '/emergency/register/');

  const _Pro(this.label, this.icon, this.path);

  final String label;
  final IconData icon;
  final String path;
}

/// Bascule « Patient / Professionnel » avec un curseur qui glisse.
class _ProfileSwitch extends StatelessWidget {
  const _ProfileSwitch({required this.pro, required this.onChanged});

  final bool pro;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(String label, IconData icon, bool value) {
      final selected = pro == value;
      final color = selected ? AppColors.primary : AppColors.textSecondary;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onChanged(value),
            child: SizedBox(
              height: 46,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 19, color: color),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: pro ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.10),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              option('Patient', Icons.person_rounded, false),
              option('Professionnel', Icons.badge_rounded, true),
            ],
          ),
        ],
      ),
    );
  }
}

/// Choix du métier, une fois « Professionnel » sélectionné.
class _ProRoles extends StatelessWidget {
  const _ProRoles({required this.selected, required this.onChanged});

  final _Pro selected;
  final ValueChanged<_Pro> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(_Pro role) {
      final on = role == selected;
      final radius = BorderRadius.circular(12);
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: Material(
            color: on ? AppColors.primarySoft : AppColors.surface,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: () => onChanged(role),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: on ? AppColors.primary : AppColors.border,
                    width: on ? 1.6 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      role.icon,
                      size: 18,
                      color: on ? AppColors.primary : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        role.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: on ? AppColors.primary : AppColors.textBody,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            chip(_Pro.doctor),
            const SizedBox(width: 10),
            chip(_Pro.pharmacy),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            chip(_Pro.bloodBank),
            const SizedBox(width: 10),
            chip(_Pro.emergency),
          ],
        ),
      ],
    );
  }
}
