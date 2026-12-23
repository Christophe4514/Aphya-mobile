import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import 'aphya_logo.dart';
import '../utils/altgr_input.dart';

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

/// Pays proposés pour l'indicatif : chiffres attendus après l'indicatif (min, max).
class PhoneCountry {
  const PhoneCountry(this.dial, this.iso, this.name, this.min, this.max);

  final String dial;
  final String iso;
  final String name;
  final int min;
  final int max;

  String get flag =>
      iso.codeUnits.map((c) => String.fromCharCode(0x1F1E6 + c - 65)).join();

  static const congo = PhoneCountry('243', 'CD', 'RD Congo', 9, 9);

  static const all = [
    congo,
    PhoneCountry('242', 'CG', 'Congo-Brazzaville', 9, 9),
    PhoneCountry('244', 'AO', 'Angola', 9, 9),
    PhoneCountry('250', 'RW', 'Rwanda', 9, 9),
    PhoneCountry('257', 'BI', 'Burundi', 8, 8),
    PhoneCountry('256', 'UG', 'Ouganda', 9, 9),
    PhoneCountry('255', 'TZ', 'Tanzanie', 9, 9),
    PhoneCountry('254', 'KE', 'Kenya', 9, 9),
    PhoneCountry('260', 'ZM', 'Zambie', 9, 9),
    PhoneCountry('236', 'CF', 'Centrafrique', 8, 8),
    PhoneCountry('237', 'CM', 'Cameroun', 9, 9),
    PhoneCountry('241', 'GA', 'Gabon', 7, 8),
    PhoneCountry('225', 'CI', "Côte d'Ivoire", 10, 10),
    PhoneCountry('221', 'SN', 'Sénégal', 9, 9),
    PhoneCountry('223', 'ML', 'Mali', 8, 8),
    PhoneCountry('226', 'BF', 'Burkina Faso', 8, 8),
    PhoneCountry('229', 'BJ', 'Bénin', 8, 10),
    PhoneCountry('228', 'TG', 'Togo', 8, 8),
    PhoneCountry('224', 'GN', 'Guinée', 9, 9),
    PhoneCountry('235', 'TD', 'Tchad', 8, 8),
    PhoneCountry('227', 'NE', 'Niger', 8, 8),
    PhoneCountry('234', 'NG', 'Nigeria', 8, 10),
    PhoneCountry('233', 'GH', 'Ghana', 9, 9),
    PhoneCountry('27', 'ZA', 'Afrique du Sud', 9, 9),
    PhoneCountry('212', 'MA', 'Maroc', 9, 9),
    PhoneCountry('213', 'DZ', 'Algérie', 9, 9),
    PhoneCountry('216', 'TN', 'Tunisie', 8, 8),
    PhoneCountry('20', 'EG', 'Égypte', 9, 10),
    PhoneCountry('251', 'ET', 'Éthiopie', 9, 9),
    PhoneCountry('261', 'MG', 'Madagascar', 9, 9),
    PhoneCountry('33', 'FR', 'France', 9, 9),
    PhoneCountry('32', 'BE', 'Belgique', 8, 9),
    PhoneCountry('41', 'CH', 'Suisse', 9, 9),
    PhoneCountry('352', 'LU', 'Luxembourg', 6, 11),
    PhoneCountry('44', 'GB', 'Royaume-Uni', 9, 10),
    PhoneCountry('49', 'DE', 'Allemagne', 6, 13),
    PhoneCountry('34', 'ES', 'Espagne', 9, 9),
    PhoneCountry('39', 'IT', 'Italie', 6, 11),
    PhoneCountry('351', 'PT', 'Portugal', 9, 9),
    PhoneCountry('31', 'NL', 'Pays-Bas', 9, 9),
    PhoneCountry('1', 'US', 'États-Unis / Canada', 10, 10),
    PhoneCountry('55', 'BR', 'Brésil', 10, 11),
    PhoneCountry('86', 'CN', 'Chine', 10, 11),
    PhoneCountry('91', 'IN', 'Inde', 10, 10),
    PhoneCountry('971', 'AE', 'Émirats arabes unis', 8, 9),
    PhoneCountry('90', 'TR', 'Turquie', 10, 10),
    PhoneCountry('7', 'RU', 'Russie', 10, 10),
  ];

  /// « +33 6 12… » ou « 0033 6… » : (pays, chiffres après l'indicatif).
  /// null si le texte ne commence pas par un indicatif connu.
  static (PhoneCountry, String)? split(String text) {
    final raw = text.trim();
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (raw.startsWith('00')) {
      digits = digits.substring(2);
    } else if (!raw.startsWith('+')) {
      return null;
    }
    final byLength = [...all]
      ..sort((a, b) => b.dial.length.compareTo(a.dial.length));
    for (final c in byLength) {
      if (digits.startsWith(c.dial)) {
        return (c, digits.substring(c.dial.length));
      }
    }
    return null;
  }
}

/// Contrôleur d'un numéro : chiffres saisis + pays de l'indicatif.
class PhoneController extends TextEditingController {
  PhoneController({String text = ''}) {
    setFull(text);
  }

  PhoneCountry _country = PhoneCountry.congo;
  PhoneCountry get country => _country;
  set country(PhoneCountry value) {
    if (value == _country) return;
    _country = value;
    notifyListeners();
  }

  /// Chiffres après l'indicatif (le 0 de la forme nationale est retiré).
  String get digits {
    var d = text.replaceAll(RegExp(r'\D'), '');
    if (d.length > _country.min && d.startsWith('0')) d = d.substring(1);
    return d;
  }

  /// Numéro complet envoyé au serveur (« +243812345678 »), ou '' si vide.
  String get international => digits.isEmpty ? '' : '+${_country.dial}$digits';

  /// Remplit à partir d'un numéro complet ou national.
  void setFull(String raw) {
    final parts = PhoneCountry.split(raw);
    if (parts != null) {
      _country = parts.$1;
      text = PhonePasteFormatter.group(parts.$1, parts.$2);
    } else {
      text = PhonePasteFormatter.group(
        _country,
        raw.replaceAll(RegExp(r'\D'), ''),
      );
    }
    notifyListeners();
  }
}

/// Numéro avec indicatif : liste des pays devant le champ (+243 par défaut).
/// Coller « +33 6 12 34 56 78 » remplace l'indicatif choisi par celui du numéro.
class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    this.validator,
    this.textInputAction = TextInputAction.next,
    this.autofocus = false,
  });

  final PhoneController controller;

  /// Met le curseur dans le champ à l'ouverture de l'écran.
  final bool autofocus;
  final FormFieldValidator<String>? validator;
  final TextInputAction textInputAction;

  /// Contrôle de longueur selon le pays ; le serveur vérifie ensuite que le
  /// numéro existe dans le plan de numérotation du pays.
  static String? check(PhoneController c, {bool required = true}) {
    final n = c.digits.length;
    if (n == 0) return required ? 'Entrez votre numéro de téléphone' : null;
    final p = c.country;
    final expected = p.min == p.max ? '${p.min}' : '${p.min} à ${p.max}';
    if (n < p.min || n > p.max) {
      return 'Pour ${p.name} (+${p.dial}), le numéro a $expected chiffres';
    }
    return null;
  }

  Future<void> _pickCountry(BuildContext context) async {
    final picked = await showModalBottomSheet<PhoneCountry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _CountrySheet(selected: controller.country),
    );
    if (picked != null) controller.country = picked;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: TextInputType.phone,
      textInputAction: textInputAction,
      autofillHints: const [AutofillHints.telephoneNumber],
      inputFormatters: [PhonePasteFormatter(controller)],
      validator: validator ?? (_) => check(controller),
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: controller.country == PhoneCountry.congo
            ? '82 000 00 00'
            : 'Numéro sans l’indicatif',
        prefixIcon: _CountryCode(
          country: controller.country,
          onTap: () => _pickCountry(context),
        ),
        prefixIconConstraints: const BoxConstraints(),
      ),
    ),
  );
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.selected});

  final PhoneCountry selected;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase().replaceAll('+', '');
    final list = PhoneCountry.all
        .where(
          (c) =>
              q.isEmpty ||
              c.name.toLowerCase().contains(q) ||
              c.dial.startsWith(q),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * .8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 14),
            const Text(
              'Indicatif du pays',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: TextField(
                autofocus: false,
                onChanged: (v) => setState(() => _q = v),
                decoration: const InputDecoration(
                  hintText: 'Rechercher un pays ou un indicatif',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final c = list[i];
                  final on = c == widget.selected;
                  return ListTile(
                    leading: Text(c.flag, style: const TextStyle(fontSize: 22)),
                    title: Text(c.name),
                    trailing: Text(
                      '+${c.dial}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: on ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                    selected: on,
                    onTap: () => Navigator.pop(context, c),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountryCode extends StatelessWidget {
  const _CountryCode({required this.country, required this.onTap});

  final PhoneCountry country;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      margin: const EdgeInsets.only(left: 12, right: 10),
      padding: const EdgeInsets.only(right: 8, top: 12, bottom: 12),
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (country == PhoneCountry.congo)
            const _Flag()
          else
            Text(country.flag, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Text(
            '+${country.dial}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const Icon(
            Icons.arrow_drop_down_rounded,
            color: AppColors.textSecondary,
            size: 20,
          ),
        ],
      ),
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

/// Saisie d'un numéro : chiffres groupés (« 82 000 00 00 » pour la RD Congo).
/// Un numéro collé avec son indicatif (« +33… », « 0033… ») change le pays.
class PhonePasteFormatter extends TextInputFormatter {
  PhonePasteFormatter(this.controller);

  final PhoneController controller;

  static String group(PhoneCountry country, String digits) {
    if (digits.length > country.min && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length > country.max + 1) {
      digits = digits.substring(0, country.max + 1);
    }
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final space = country == PhoneCountry.congo
          ? const {2, 5, 7}.contains(i)
          : i > 0 && i % 3 == 0;
      if (space) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var country = controller.country;
    // Chiffres arabes, persans, pleine chasse… : lus comme 0-9.
    newValue = newValue.copyWith(text: asciiDigits(newValue.text));
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final parts = PhoneCountry.split(newValue.text);
    if (parts == null && newValue.text.trimLeft().startsWith('+')) {
      // Indicatif en cours de frappe (« +3 ») : on attend la suite.
      final typed = '+$digits';
      return TextEditingValue(
        text: typed,
        selection: TextSelection.collapsed(offset: typed.length),
      );
    }
    if (parts != null) {
      // Numéro collé avec son indicatif : il remplace celui affiché.
      country = parts.$1;
      digits = parts.$2;
      if (country != controller.country) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => controller.country = country,
        );
      }
    }
    final text = group(country, digits);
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
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;
  final bool newPassword;
  final String? errorText;
  final bool autofocus;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    autofocus: widget.autofocus,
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
