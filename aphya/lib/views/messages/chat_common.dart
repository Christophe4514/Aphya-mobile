import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api_config.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../../utils/altgr_input.dart';

/// Photo de profil, ou initiales sur un dégradé bleu.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar(this.person, {super.key, this.size = 48});

  final Map<String, dynamic> person;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = (person['photo'] ?? '') as String;
    final initials = (person['initials'] ?? '?') as String;
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF60A5FA), AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: photo.isNotEmpty
          ? Image.network(
              photo,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _initials(initials),
            )
          : _initials(initials),
    );
  }

  Widget _initials(String text) => Text(
    text,
    style: TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w800,
      fontSize: size * .36,
    ),
  );
}

/// Adresse complète d'un chemin du serveur (/api/…), sinon l'adresse telle quelle.
String absoluteUrl(String url) =>
    url.startsWith('/') ? '${ApiConfig.baseUrl}$url' : url;

/// Ouvre un lien. Pages et fichiers (http/https) : dans l'application
/// (onglet intégré, avec bouton de retour). Téléphone, SMS, e-mail, WhatsApp :
/// dans l'application concernée.
Future<void> openLink(
  BuildContext context,
  String url, {
  bool external = false,
}) async {
  if (url.isEmpty) return;
  final uri = Uri.parse(absoluteUrl(url));
  final web = uri.scheme == 'http' || uri.scheme == 'https';
  final wa = uri.host.contains('wa.me') || uri.host.contains('whatsapp');
  var ok = false;
  if (web && !external && !wa) {
    try {
      ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
    } catch (_) {
      ok = false;
    }
  }
  if (!ok) {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
  if (!ok && context.mounted) {
    showMessage(context, "Impossible d'ouvrir le lien.");
  }
}

Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showMessage(context, 'Copié.');
}

/// Fenêtre moderne qui monte du bas : poignée, « Annuler », titre, action.
Future<T?> showChatSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext context, StateSetter setSheet) builder,
  String? action,
  Future<T?> Function()? onAction,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => _Sheet<T>(
      title: title,
      builder: builder,
      action: action,
      onAction: onAction,
    ),
  );
}

class _Sheet<T> extends StatefulWidget {
  const _Sheet({
    required this.title,
    required this.builder,
    this.action,
    this.onAction,
  });

  final String title;
  final Widget Function(BuildContext context, StateSetter setSheet) builder;
  final String? action;
  final Future<T?> Function()? onAction;

  @override
  State<_Sheet<T>> createState() => _SheetState<T>();
}

class _SheetState<T> extends State<_Sheet<T>> {
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.onAction!();
      if (mounted) Navigator.of(context).pop(result);
    } on SheetError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Annuler'),
                  ),
                  Expanded(
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.titleFont,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  if (widget.action != null)
                    TextButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              widget.action!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    )
                  else
                    const SizedBox(width: 72),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.dangerText),
                        ),
                      ),
                    StatefulBuilder(builder: widget.builder),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Erreur à afficher dans la fenêtre sans la fermer.
class SheetError implements Exception {
  SheetError(this.message);
  final String message;
}

/// Grand pictogramme et phrase d'explication en haut d'une fenêtre.
class SheetHero extends StatelessWidget {
  const SheetHero(this.icon, this.text, {super.key, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      children: [
        Icon(icon, size: 46, color: color ?? AppColors.primary),
        const SizedBox(height: 8),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
      ],
    ),
  );
}

/// Champ de saisie avec un libellé au-dessus, sur fond gris clair.
class SheetField extends StatelessWidget {
  const SheetField(
    this.label,
    this.controller, {
    super.key,
    this.hint,
    this.keyboard,
    this.maxLength = 200,
    this.lines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboard;
  final int maxLength;
  final int lines;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SheetLabel(label),
        TextField(
          controller: controller,
          inputFormatters: const [AsciiDigitsFormatter()],
          keyboardType: keyboard,
          maxLength: maxLength,
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: sheetInput(hint),
        ),
      ],
    ),
  );
}

InputDecoration sheetInput(String? hint) => InputDecoration(
  hintText: hint,
  counterText: '',
  filled: true,
  fillColor: AppColors.surfaceMuted,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide.none,
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.primary),
  ),
);

class SheetLabel extends StatelessWidget {
  const SheetLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6, left: 2),
    child: Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 13,
        color: AppColors.textSecondary,
      ),
    ),
  );
}

/// Liste déroulante sur fond gris clair.
class SheetSelect<T> extends StatelessWidget {
  const SheetSelect(
    this.label,
    this.value,
    this.items,
    this.onChanged, {
    super.key,
  });

  final String label;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SheetLabel(label),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          decoration: sheetInput(null),
          borderRadius: BorderRadius.circular(14),
          items: [
            for (final (v, l) in items)
              DropdownMenuItem(
                value: v,
                child: Text(l, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

/// Ligne « libellé — interrupteur ».
class SheetSwitch extends StatelessWidget {
  const SheetSwitch(this.label, this.value, this.onChanged, {super.key});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
        Switch(value: value, onChanged: onChanged),
      ],
    ),
  );
}

/// Choix dans une liste (ex. « Compte bancaire », « Argent mobile »).
class SheetChoice extends StatelessWidget {
  const SheetChoice(
    this.icon,
    this.label, {
    super.key,
    this.subtitle,
    this.onTap,
    this.color,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    onTap: onTap,
    leading: CircleAvatar(
      backgroundColor: (color ?? AppColors.primary).withValues(alpha: .1),
      child: Icon(icon, color: color ?? AppColors.primary, size: 21),
    ),
    title: Text(
      label,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: color == AppColors.danger ? AppColors.danger : null,
      ),
    ),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: trailing,
  );
}

String fileSize(int n) => n > 1048576
    ? '${(n / 1048576).toStringAsFixed(1)} Mo'
    : '${(n / 1024).round().clamp(1, 1024)} Ko';
