import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import 'aphya_logo.dart';

/// Mise en page des écrans d'accès (connexion, inscription, code) :
/// bandeau bleu avec l'icône APHYA, puis une feuille blanche qui défile.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.showBack = false,
    this.onBack,
    this.header,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool showBack;

  /// Action du bouton retour (par défaut : page précédente).
  final VoidCallback? onBack;

  /// Remplace le contenu du bandeau (icône + nom) si besoin.
  final Widget? header;

  static const double maxWidth = 480;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.navy,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, AppColors.navy],
            ),
          ),
          child: Stack(
            children: [
              // Fond : bleu en haut, blanc en bas (le blanc prolonge la feuille).
              const Positioned.fill(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: SizedBox()),
                    Expanded(child: ColoredBox(color: AppColors.surface)),
                  ],
                ),
              ),
              ListView(
                padding: EdgeInsets.zero,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  SizedBox(height: padding.top),
                  if (showBack)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4, top: 4),
                        child: IconButton(
                          tooltip: 'Retour',
                          onPressed:
                              onBack ?? () => Navigator.of(context).maybePop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, showBack ? 0 : 36, 24, 28),
                    child: header ?? const _BrandHeader(),
                  ),
                  Container(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.sizeOf(context).height * 0.55,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(30),
                      ),
                    ),
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: maxWidth),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          22,
                          28,
                          22,
                          24 + padding.bottom,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontFamily: AppTheme.titleFont,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                subtitle!,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  color: AppColors.textSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            ...children,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Hero(tag: 'aphya-icon', child: AphyaAppIcon(size: 64)),
      const SizedBox(height: 14),
      const Text(
        'APHYA',
        style: TextStyle(
          fontFamily: AppTheme.titleFont,
          color: Colors.white,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Sauver du temps, sauver des vies',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.82),
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );
}

/// Libellé au-dessus d'un champ, avec un lien facultatif à droite.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.textBody,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: action == null
          ? label
          // Wrap : le lien passe sous le libellé sur un petit écran ou en grande police.
          : Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                label,
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(action!),
                ),
              ],
            ),
    );
  }
}

/// Numéro congolais : indicatif +243 fixe et saisie « 82 000 00 00 ».
class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    this.validator,
    this.textInputAction = TextInputAction.next,
  });

  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final TextInputAction textInputAction;

  /// Numéro au format du serveur (0 + 9 chiffres), ou '' si vide.
  static String national(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return digits.isEmpty ? '' : '0$digits';
  }

  static String? validate(String? value, {bool required = true}) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return required ? 'Entrez votre numéro de téléphone' : null;
    }
    if (digits.length != 9) return 'Le numéro doit contenir 9 chiffres';
    return null;
  }

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.phone,
    textInputAction: textInputAction,
    autofillHints: const [AutofillHints.telephoneNumberNational],
    inputFormatters: [CongoPhoneFormatter()],
    validator: validator ?? validate,
    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    decoration: const InputDecoration(
      hintText: '82 000 00 00',
      prefixIcon: _CountryCode(),
      prefixIconConstraints: BoxConstraints(),
    ),
  );
}

class _CountryCode extends StatelessWidget {
  const _CountryCode();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: 14, right: 10),
    padding: const EdgeInsets.only(right: 10),
    decoration: const BoxDecoration(
      border: Border(right: BorderSide(color: AppColors.border)),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Flag(),
        SizedBox(width: 8),
        Text(
          '+243',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    ),
  );
}

/// Petit drapeau de la RD Congo, dessiné (aucune image à charger).
class _Flag extends StatelessWidget {
  const _Flag();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: const CustomPaint(size: Size(22, 15), painter: _FlagPainter()),
  );
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter();

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF007FFF));
    final band = Path()
      ..moveTo(0, s.height)
      ..lineTo(0, s.height * 0.78)
      ..lineTo(s.width * 0.82, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width, s.height * 0.22)
      ..lineTo(s.width * 0.18, s.height)
      ..close();
    canvas.drawPath(band, Paint()..color = const Color(0xFFF7D618));
    final red = Path()
      ..moveTo(0, s.height)
      ..lineTo(0, s.height * 0.9)
      ..lineTo(s.width * 0.9, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width, s.height * 0.1)
      ..lineTo(s.width * 0.1, s.height)
      ..close();
    canvas.drawPath(red, Paint()..color = const Color(0xFFCE1021));
    _star(canvas, Offset(s.width * 0.2, s.height * 0.27), s.height * 0.17);
  }

  void _star(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.45;
      final a = -1.5708 + i * 0.6283;
      final p = c + Offset(radius * math.cos(a), radius * math.sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = const Color(0xFFF7D618));
  }

  @override
  bool shouldRepaint(_FlagPainter old) => false;
}

/// Saisie d'un numéro congolais (9 chiffres) au format « 82 000 00 00 ».
class CongoPhoneFormatter extends TextInputFormatter {
  static const _spacesBefore = {2, 5, 7};

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    // Un 0 initial (« 0812… ») est retiré : l'indicatif +243 le remplace.
    if (digits.length > 9 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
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

/// Mot de passe avec bouton afficher / masquer.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.hint = 'Votre mot de passe',
    this.validator,
    this.onSubmitted,
    this.textInputAction = TextInputAction.done,
    this.newPassword = false,
    this.errorText,
  });

  final TextEditingController controller;
  final String hint;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;
  final bool newPassword;
  final String? errorText;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _hidden,
    textInputAction: widget.textInputAction,
    autofillHints: [
      widget.newPassword ? AutofillHints.newPassword : AutofillHints.password,
    ],
    validator: widget.validator,
    onFieldSubmitted: widget.onSubmitted,
    style: const TextStyle(fontSize: 16),
    decoration: InputDecoration(
      hintText: widget.hint,
      errorText: widget.errorText,
      errorMaxLines: 3,
      prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
      suffixIcon: IconButton(
        tooltip: _hidden
            ? 'Afficher le mot de passe'
            : 'Masquer le mot de passe',
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: AppColors.textHint,
          size: 21,
        ),
      ),
    ),
  );
}

/// Bouton principal qui affiche le cœur animé pendant l'attente.
class BusyButton extends StatelessWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onPressed,
    style: FilledButton.styleFrom(
      disabledBackgroundColor: busy
          ? AppColors.primary.withValues(alpha: 0.85)
          : null,
    ),
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: busy
          ? const AphyaLoader(key: ValueKey('busy'), size: 24, light: true)
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label),
                if (icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(icon, size: 20),
                ],
              ],
            ),
    ),
  );
}

/// Message d'erreur (ou d'information) dans un encadré, avec une icône.
class NoticeBox extends StatelessWidget {
  const NoticeBox(this.text, {super.key, this.error = true});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
    decoration: BoxDecoration(
      color: error ? AppColors.dangerSoft : AppColors.primarySoft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          error ? Icons.error_outline_rounded : Icons.info_outline_rounded,
          size: 20,
          color: error ? AppColors.dangerText : AppColors.primary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: error ? AppColors.dangerText : AppColors.navy,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}
