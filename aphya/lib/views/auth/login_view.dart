import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api_client.dart';
import '../../api/api_config.dart';
import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../models/user_role.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import 'code_view.dart';
import 'register_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  static const double _maxContentWidth = 520;

  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  UserRole _role = UserRole.patient;
  bool _obscurePassword = true;
  bool _useEmail = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validatePhone(String? value) {
    if (_useEmail) {
      return (value ?? '').trim().isEmpty
          ? "Entrez votre e-mail ou nom d'utilisateur"
          : null;
    }
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Entrez votre numéro de téléphone';
    if (digits.length != 9) return 'Le numéro doit contenir 9 chiffres';
    return null;
  }

  String? _validatePassword(String? value) =>
      (value == null || value.isEmpty) ? 'Entrez votre mot de passe' : null;

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final identifier = _useEmail
        ? _phoneController.text.trim()
        : '0${_phoneController.text.replaceAll(RegExp(r'\D'), '')}';
    try {
      // En cas de succès, l'écran d'accueil remplace la connexion (voir _Gate dans main.dart).
      final step = await SessionScope.read(context).login(
        identifier: identifier,
        password: _passwordController.text,
        role: _role,
      );
      if (step != null && mounted) {
        _passwordController.clear();
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CodeView(step: step)),
        );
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
    _phoneController.clear();
    _error = null;
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topInset + 168,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, AppColors.navy],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(36),
                    ),
                  ),
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, topInset + 36, 16, 24),
                    child: Column(
                      children: [
                        const AphyaLogo(size: 38, light: true),
                        const SizedBox(height: 14),
                        Text(
                          'Sauver du temps, sauver des vies',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 26),
                        _buildCard(),
                        const SizedBox(height: 22),
                        _buildSignupRow(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Connexion',
              style: TextStyle(
                fontFamily: AppTheme.titleFont,
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Je me connecte en tant que :',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            _RoleSelector(
              selected: _role,
              onChanged: (role) => setState(() => _role = role),
            ),
            const SizedBox(height: 22),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _FieldLabel(
                  _useEmail
                      ? "E-mail ou nom d'utilisateur"
                      : 'Numéro de téléphone',
                ),
                TextButton(
                  onPressed: _toggleIdentifier,
                  child: Text(
                    _useEmail
                        ? 'Utiliser mon téléphone'
                        : "Utiliser mon e-mail",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_useEmail)
              TextFormField(
                key: const ValueKey('email'),
                controller: _phoneController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [
                  AutofillHints.email,
                  AutofillHints.username,
                ],
                validator: _validatePhone,
                style: const TextStyle(fontSize: 16),
                decoration: const InputDecoration(hintText: 'nom@exemple.cd'),
              )
            else
              TextFormField(
                key: const ValueKey('phone'),
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                inputFormatters: [_CongoPhoneFormatter()],
                validator: _validatePhone,
                style: const TextStyle(fontSize: 16),
                decoration: const InputDecoration(
                  hintText: '82 000 00 00',
                  prefixIcon: _CountryCodePrefix(),
                  prefixIconConstraints: BoxConstraints(),
                ),
              ),
            const SizedBox(height: 18),
            // Wrap : le lien passe à la ligne sur petit écran / grande police.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const _FieldLabel('Mot de passe'),
                TextButton(
                  onPressed: () => _openSite('/password-reset/'),
                  child: const Text('Mot de passe oublié ?'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: _validatePassword,
              onFieldSubmitted: (_) => _submit(),
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Votre mot de passe',
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'Afficher le mot de passe'
                      : 'Masquer le mot de passe',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.textHint,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.dangerText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Se connecter'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignupRow() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Pas encore de compte ? ',
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
        TextButton(
          onPressed: () => _role == UserRole.patient
              ? Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RegisterView()),
                )
              : _openSite('/register/select/'),
          style: TextButton.styleFrom(
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          child: const Text('Créer un compte'),
        ),
      ],
    );
  }
}

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({required this.selected, required this.onChanged});

  final UserRole selected;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    const roles = UserRole.values;
    Widget chip(UserRole role) => Expanded(
      child: _RoleChip(
        label: role.label,
        selected: role == selected,
        onTap: () => onChanged(role),
      ),
    );

    return Column(
      children: [
        for (var i = 0; i < roles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          Row(
            children: [
              chip(roles[i]),
              const SizedBox(width: 12),
              if (i + 1 < roles.length) chip(roles[i + 1]) else const Spacer(),
            ],
          ),
        ],
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 46,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.primary : AppColors.textBody,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    );
  }
}

class _CountryCodePrefix extends StatelessWidget {
  const _CountryCodePrefix();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 66,
      height: 48,
      margin: const EdgeInsets.only(left: 1, right: 12),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.horizontal(left: Radius.circular(9)),
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: const Text(
        '+243',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Saisie d'un numéro congolais (9 chiffres) au format « 82 000 00 00 ».
class _CongoPhoneFormatter extends TextInputFormatter {
  static const _spacesBefore = {2, 5, 7};

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 9) digits = digits.substring(0, 9);

    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (_spacesBefore.contains(i)) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
