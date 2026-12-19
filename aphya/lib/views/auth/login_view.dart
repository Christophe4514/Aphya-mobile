import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api_client.dart';
import '../../api/api_config.dart';
import '../../api/session.dart';
import '../../components/auth_widgets.dart';
import '../../models/user_role.dart';
import '../../utils/app_colors.dart';
import 'code_view.dart';
import 'register_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();

  UserRole _role = UserRole.patient;
  bool _useEmail = false;
  bool _busy = false;
  bool _submitted = false;
  String? _error;

  bool get _isPro => _role != UserRole.patient;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) => (value ?? '').trim().isEmpty
      ? "Entrez votre e-mail ou nom d'utilisateur"
      : null;

  String? _validatePassword(String? value) =>
      (value == null || value.isEmpty) ? 'Entrez votre mot de passe' : null;

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final identifier = _useEmail
        ? _identifier.text.trim()
        : PhoneField.national(_identifier.text);
    try {
      // En cas de succès, l'accueil remplace cet écran (voir _Gate dans main.dart).
      final step = await SessionScope.read(
        context,
      ).login(identifier: identifier, password: _password.text, role: _role);
      if (step != null && mounted) {
        _password.clear();
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => CodeView(step: step)));
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openSite(String path) => launchUrl(
    Uri.parse('${ApiConfig.baseUrl}$path'),
    mode: LaunchMode.externalApplication,
  );

  void _toggleIdentifier() => setState(() {
    _useEmail = !_useEmail;
    _identifier.clear();
    _error = null;
  });

  void _setRole(UserRole role) => setState(() {
    _role = role;
    _error = null;
  });

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Connexion',
      subtitle: 'Heureux de vous revoir. Choisissez votre profil.',
      children: [
        Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProfileSwitch(
                  pro: _isPro,
                  onChanged: (pro) =>
                      _setRole(pro ? UserRole.doctor : UserRole.patient),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _isPro
                      ? Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _ProRoles(
                            selected: _role,
                            onChanged: _setRole,
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                const SizedBox(height: 22),
                FieldLabel(
                  _useEmail
                      ? "E-mail ou nom d'utilisateur"
                      : 'Numéro de téléphone',
                  action: _useEmail
                      ? 'Utiliser mon téléphone'
                      : 'Utiliser mon e-mail',
                  onAction: _toggleIdentifier,
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _useEmail
                      ? TextFormField(
                          key: const ValueKey('email'),
                          controller: _identifier,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [
                            AutofillHints.email,
                            AutofillHints.username,
                          ],
                          validator: _validateEmail,
                          style: const TextStyle(fontSize: 16),
                          decoration: const InputDecoration(
                            hintText: 'nom@exemple.cd',
                            prefixIcon: Icon(
                              Icons.alternate_email_rounded,
                              size: 20,
                            ),
                          ),
                        )
                      : PhoneField(
                          key: const ValueKey('phone'),
                          controller: _identifier,
                        ),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Mot de passe'),
                PasswordField(
                  controller: _password,
                  validator: _validatePassword,
                  onSubmitted: (_) => _submit(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: TextButton(
                      onPressed: () => _openSite('/password-reset/'),
                      child: const Text('Mot de passe oublié ?'),
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  child: _error == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: NoticeBox(_error!),
                        ),
                ),
                const SizedBox(height: 20),
                BusyButton(
                  label: 'Se connecter',
                  busy: _busy,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Pas encore de compte ? ',
              style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
            ),
            TextButton(
              onPressed: () => _isPro
                  ? _openSite('/register/select/')
                  : Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RegisterView()),
                    ),
              style: TextButton.styleFrom(
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: const Text('Créer un compte'),
            ),
          ],
        ),
      ],
    );
  }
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
                  Icon(
                    icon,
                    size: 19,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                        fontFamily: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

  final UserRole selected;
  final ValueChanged<UserRole> onChanged;

  static const _roles = [
    (UserRole.doctor, Icons.medical_services_rounded),
    (UserRole.pharmacy, Icons.local_pharmacy_rounded),
    (UserRole.bloodBank, Icons.bloodtype_rounded),
    (UserRole.emergency, Icons.emergency_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    Widget chip((UserRole, IconData) r) {
      final (role, icon) = r;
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
                height: 44,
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
                      icon,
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
            chip(_roles[0]),
            const SizedBox(width: 10),
            chip(_roles[1]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            chip(_roles[2]),
            const SizedBox(width: 10),
            chip(_roles[3]),
          ],
        ),
      ],
    );
  }
}
