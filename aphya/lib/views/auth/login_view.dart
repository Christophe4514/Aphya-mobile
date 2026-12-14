import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../components/aphya_logo.dart';
import '../../components/sos_button.dart';
import '../../models/user_role.dart';
import '../../utils/app_colors.dart';
import '../../utils/feedback.dart';
import '../main_shell.dart';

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

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validatePhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Entrez votre numéro de téléphone';
    if (digits.length != 9) return 'Le numéro doit contenir 9 chiffres';
    return null;
  }

  String? _validatePassword(String? value) =>
      (value == null || value.isEmpty) ? 'Entrez votre mot de passe' : null;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    // TODO: brancher l'authentification réelle (service d'API).
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => MainShell(role: _role)),
    );
  }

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
                    color: AppColors.navy,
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
                        const AphyaLogo(size: 44),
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
                        const SizedBox(height: 36),
                        _EmergencyBanner(
                          onSos: () => showComingSoon(
                            context,
                            'Appel des secours sans compte',
                          ),
                        ),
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
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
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
            const _FieldLabel('Numéro de téléphone'),
            const SizedBox(height: 8),
            TextFormField(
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
                  onPressed: () =>
                      showComingSoon(context, 'Mot de passe oublié'),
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
            const SizedBox(height: 22),
            FilledButton(onPressed: _submit, child: const Text('Se connecter')),
            const SizedBox(height: 18),
            const _OrDivider(),
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: () => showComingSoon(context, 'Connexion par SMS'),
              child: const Text('Recevoir un code par SMS'),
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
          onPressed: () => showComingSoon(context, 'Création de compte'),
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
                color: selected ? AppColors.primary : const Color(0xFF4A5468),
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

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'ou',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}

class _EmergencyBanner extends StatelessWidget {
  const _EmergencyBanner({required this.onSos});

  final VoidCallback onSos;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.danger,
            size: 30,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Urgence ? Appeler les secours sans compte',
              style: TextStyle(
                color: AppColors.dangerText,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SosButton(onPressed: onSos),
        ],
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
