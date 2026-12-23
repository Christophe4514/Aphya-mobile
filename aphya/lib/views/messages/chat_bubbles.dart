import 'package:flutter/material.dart';

import '../find/route_map_view.dart';

import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import 'chat_common.dart';

/// Couleur des bulles envoyées (bleu clair APHYA) et reçues (blanc).
const mineBubble = Color(0xFFDCE8FF);

/// Une bulle de message : citation, contenu selon le type, note, heure et accusé de lecture.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.m,
    required this.contactName,
    required this.onLongPress,
    required this.onAction,
    required this.onQuoteTap,
    this.highlight = false,
  });

  final Map<String, dynamic> m;
  final String contactName;
  final VoidCallback onLongPress;
  final void Function(String action, [Map<String, dynamic>? extra]) onAction;
  final void Function(int id) onQuoteTap;
  final bool highlight;

  bool get mine => m['mine'] == true;

  @override
  Widget build(BuildContext context) {
    final deleted = m['kind'] == 'deleted';
    final reply = m['reply'] as Map<String, dynamic>?;
    final note = (m['note'] ?? '') as String;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: deleted ? null : onLongPress,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * .8,
          ),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 5),
          decoration: BoxDecoration(
            color: mine ? mineBubble : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(mine ? 16 : 4),
              bottomRight: Radius.circular(mine ? 4 : 16),
            ),
            boxShadow: [
              BoxShadow(
                color: highlight
                    ? AppColors.primary.withValues(alpha: .45)
                    : Colors.black.withValues(alpha: .06),
                blurRadius: highlight ? 0 : 2,
                spreadRadius: highlight ? 3 : 0,
                offset: highlight ? Offset.zero : const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (m['forwarded'] == true)
                const Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shortcut_rounded,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Transféré',
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              if (reply != null)
                GestureDetector(
                  onTap: () => onQuoteTap(reply['id'] as int),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 5),
                    padding: const EdgeInsets.fromLTRB(9, 5, 9, 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(8),
                      border: const Border(
                        left: BorderSide(color: AppColors.primary, width: 4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reply['name'] as String,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          reply['preview'] as String,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              if (deleted)
                Text(
                  mine
                      ? 'Vous avez supprimé ce message'
                      : 'Ce message a été supprimé',
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary,
                  ),
                )
              else
                _Content(m: m, onAction: onAction, contactName: contactName),
              if (note.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '📝 $note',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.warning,
                    ),
                  ),
                ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (m['pinned'] == true)
                    const Padding(
                      padding: EdgeInsets.only(right: 3),
                      child: Icon(
                        Icons.push_pin_rounded,
                        size: 12,
                        color: AppColors.textHint,
                      ),
                    ),
                  if (m['starred'] == true)
                    const Padding(
                      padding: EdgeInsets.only(right: 3),
                      child: Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  Text(
                    m['time'] as String,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (mine) ...[
                    const SizedBox(width: 3),
                    Icon(
                      m['read'] == true
                          ? Icons.done_all_rounded
                          : Icons.done_rounded,
                      size: 15,
                      color: m['read'] == true
                          ? AppColors.primary
                          : AppColors.textHint,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.m,
    required this.onAction,
    required this.contactName,
  });

  final Map<String, dynamic> m;
  final void Function(String action, [Map<String, dynamic>? extra]) onAction;
  final String contactName;

  bool get mine => m['mine'] == true;
  Map<String, dynamic> get d =>
      (m['data'] as Map?)?.cast<String, dynamic>() ?? const {};

  Widget _text() {
    final t = (m['text'] ?? '') as String;
    if (t.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(t, style: const TextStyle(fontSize: 15.5, height: 1.35)),
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (m['kind']) {
      case 'photo':
        final f = (m['file'] as Map).cast<String, dynamic>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => _zoom(context, absoluteUrl(f['link'] as String)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  absoluteUrl(f['link'] as String),
                  width: 240,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(
                    width: 240,
                    height: 120,
                    child: Icon(Icons.broken_image_outlined),
                  ),
                ),
              ),
            ),
            _text(),
          ],
        );
      case 'document':
        final f = (m['file'] as Map).cast<String, dynamic>();
        final pdf = f['ext'] == 'pdf';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => openLink(context, f['link'] as String),
              child: Container(
                width: 240,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .04),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      pdf
                          ? Icons.picture_as_pdf_rounded
                          : Icons.description_rounded,
                      color: pdf ? AppColors.danger : AppColors.primary,
                      size: 32,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f['name'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${fileSize(f['size'] as int)} · ${(f['ext'] as String).toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _text(),
          ],
        );
      case 'location':
        return _Card(
          icon: Icons.location_on_rounded,
          kind: 'Localisation',
          title: (d['label'] as String?)?.isNotEmpty == true
              ? d['label'] as String
              : 'Position partagée',
          actions: [
            _Btn('Voir sur la carte', Icons.map_rounded, () {
              final lat = double.tryParse('${d['lat']}');
              final lng = double.tryParse('${d['lng']}');
              if (lat == null || lng == null) return;
              openRoute(
                context,
                MapPlace(
                  name: (d['label'] as String?)?.isNotEmpty == true
                      ? d['label'] as String
                      : 'Position partagée',
                  lat: lat,
                  lon: lng,
                ),
              );
            }, filled: true),
          ],
          children: [
            Text(
              '${d['lat']}, ${d['lng']}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        );
      case 'contact':
        final phone = (d['phone'] ?? '') as String;
        return _Card(
          icon: Icons.contact_phone_rounded,
          kind: 'Contact',
          title: d['name'] as String,
          actions: [
            _Btn(
              'Appeler',
              Icons.call_rounded,
              () => openLink(context, 'tel:${phone.replaceAll(' ', '')}'),
            ),
            _Btn('Copier', Icons.copy_rounded, () => copyText(context, phone)),
          ],
          children: [
            Text(phone),
            if ((d['note'] ?? '').toString().isNotEmpty)
              Text(
                d['note'] as String,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
          ],
        );
      case 'dossier':
        final facts = (d['facts'] as List? ?? const []);
        return _Card(
          icon: Icons.medical_information_rounded,
          kind: 'Dossier médical',
          title: (d['name'] ?? '') as String,
          children: [
            for (final f in facts)
              _Fact((f as List)[0] as String, f[1] as String),
            _text(),
          ],
        );
      case 'prescription':
        return _Card(
          icon: Icons.receipt_long_rounded,
          kind: 'Ordonnance',
          title: '${d['doctor'] ?? ''} · ${d['date'] ?? ''}',
          children: [
            Text(
              ((d['items'] as List?) ?? const []).join(', '),
              style: const TextStyle(fontSize: 13.5),
            ),
            const SizedBox(height: 6),
            _Status((d['status'] ?? '') as String, null),
          ],
        );
      case 'poll':
        return _Poll(d: d, onAction: onAction);
      case 'event':
        return _event(context);
      case 'payment':
        return _payment(context);
      case 'call':
        final audio = d['mode'] == 'audio';
        return _Card(
          icon: audio ? Icons.call_rounded : Icons.videocam_rounded,
          kind: audio ? 'Appel vocal' : 'Appel vidéo',
          title: mine
              ? 'Vous avez lancé un appel'
              : 'Vous êtes invité à rejoindre',
          actions: [
            _Btn(
              'Rejoindre',
              Icons.login_rounded,
              () => openLink(context, d['url'] as String),
              filled: true,
            ),
          ],
        );
      default:
        return Text(
          (m['text'] ?? '') as String,
          style: const TextStyle(fontSize: 15.5, height: 1.35),
        );
    }
  }

  Widget _event(BuildContext context) {
    final status = (d['status'] ?? 'proposed') as String;
    final (label, tone) = switch (status) {
      'accepted' => ('Accepté', true),
      'declined' => ('Refusé', false),
      'cancelled' => ('Annulé', false),
      _ => ('En attente de réponse', null),
    };
    final actions = <Widget>[];
    if (status != 'cancelled') {
      if (!mine && status == 'proposed') {
        actions
          ..add(
            _Btn(
              'Accepter',
              Icons.check_rounded,
              () => onAction('accept'),
              filled: true,
            ),
          )
          ..add(
            _Btn('Refuser', Icons.close_rounded, () => onAction('decline')),
          );
      } else if (!mine) {
        actions.add(
          _Btn(
            status == 'accepted' ? 'Je ne viens plus' : "J'accepte",
            Icons.swap_horiz_rounded,
            () => onAction(status == 'accepted' ? 'decline' : 'accept'),
          ),
        );
      }
      if ((d['call_url'] ?? '').toString().isNotEmpty && status != 'declined') {
        actions.add(
          _Btn(
            'Rejoindre',
            Icons.videocam_rounded,
            () => openLink(context, d['call_url'] as String),
          ),
        );
      }
      if (mine) {
        actions.add(
          _Btn(
            'Annuler',
            Icons.event_busy_rounded,
            () => onAction('cancel_event'),
            danger: true,
          ),
        );
      }
    }
    return _Card(
      icon: Icons.event_rounded,
      kind: (d['kind_label'] ?? 'Événement') as String,
      title: d['title'] as String,
      actions: actions,
      children: [
        if ((d['description'] ?? '').toString().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(d['description'] as String),
          ),
        _Fact('Début', (d['start_label'] ?? d['start']) as String),
        if ((d['end'] ?? '').toString().isNotEmpty)
          _Fact('Fin', (d['end'] as String).replaceAll('T', ' à ')),
        if ((d['place'] ?? '').toString().isNotEmpty)
          _Fact('Lieu', d['place'] as String),
        if (d['video'] == true) const _Fact('Appel', 'Lien vidéo APHYA'),
        _Fact('Rappel', (d['reminder_label'] ?? '') as String),
        const SizedBox(height: 6),
        _Status(label, tone),
      ],
    );
  }

  Widget _payment(BuildContext context) {
    final status = (d['status'] ?? 'pending') as String;
    final (label, tone) = switch (status) {
      'paid' => ('Paiement déclaré', null),
      'confirmed' => ('Payé', true),
      'cancelled' => ('Annulée', false),
      _ => ('En attente', null),
    };
    final bank = d['method'] == 'bank';
    final amount = d['amount'] as num? ?? 0;
    final actions = <Widget>[
      if (!mine && status == 'pending')
        _Btn(
          "J'ai payé",
          Icons.check_rounded,
          () => onAction('paid'),
          filled: true,
        ),
      if (!mine && status == 'pending')
        _Btn(
          'Copier le n°',
          Icons.copy_rounded,
          () => copyText(context, (d['account'] ?? '') as String),
        ),
      if (mine && status == 'paid')
        _Btn(
          'Confirmer la réception',
          Icons.done_all_rounded,
          () => onAction('confirm_payment'),
          filled: true,
        ),
      if (mine && (status == 'pending' || status == 'paid'))
        _Btn(
          'Annuler',
          Icons.close_rounded,
          () => onAction('cancel_payment'),
          danger: true,
        ),
    ];
    return _Card(
      icon: Icons.payments_rounded,
      kind: 'Demande de paiement',
      title: d['currency'] == 'USD' ? '$amount USD' : formatCdf(amount),
      big: true,
      actions: actions,
      children: [
        if ((d['reason'] ?? '').toString().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(d['reason'] as String),
          ),
        _Fact(
          (d['method_label'] ?? '') as String,
          (d['provider'] ?? '') as String,
        ),
        _Fact(bank ? 'RIB' : 'Numéro', (d['account'] ?? '') as String),
        _Fact('Titulaire', (d['holder'] ?? '') as String),
        if ((d['reference'] ?? '').toString().isNotEmpty)
          _Fact('Référence', d['reference'] as String),
        const SizedBox(height: 6),
        _Status(label, tone),
      ],
    );
  }
}

void _zoom(BuildContext context, String url) {
  Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
        ),
        body: Center(child: InteractiveViewer(child: Image.network(url))),
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.kind,
    required this.title,
    this.children = const [],
    this.actions = const [],
    this.big = false,
  });

  final IconData icon;
  final String kind;
  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  final bool big;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 220),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 5),
            Text(
              kind.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: .5,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: big ? 22 : 15.5,
          ),
        ),
        const SizedBox(height: 4),
        ...children,
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: actions),
        ],
      ],
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1.5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13.5,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
        ),
      ],
    ),
  );
}

class _Status extends StatelessWidget {
  const _Status(this.label, this.ok);

  final String label;
  final bool? ok;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (ok) {
      true => (AppColors.successSoft, AppColors.success),
      false => (AppColors.dangerSoft, AppColors.dangerText),
      null => (AppColors.warningSoft, AppColors.warning),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn(
    this.label,
    this.icon,
    this.onTap, {
    this.filled = false,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      visualDensity: VisualDensity.compact,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    if (filled) {
      return FilledButton.icon(
        style: style,
        onPressed: onTap,
        icon: Icon(icon, size: 17),
        label: Text(label),
      );
    }
    return OutlinedButton.icon(
      style: style.copyWith(
        foregroundColor: WidgetStatePropertyAll(
          danger ? AppColors.danger : AppColors.primary,
        ),
        backgroundColor: const WidgetStatePropertyAll(Colors.white),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(label),
    );
  }
}

class _Poll extends StatelessWidget {
  const _Poll({required this.d, required this.onAction});

  final Map<String, dynamic> d;
  final void Function(String action, [Map<String, dynamic>? extra]) onAction;

  @override
  Widget build(BuildContext context) {
    final options = (d['options'] as List? ?? const []).cast<String>();
    final results = (d['results'] as List? ?? const []).cast<int>();
    final mineVotes = (d['mine'] as List? ?? const []).cast<int>();
    final total = results.fold<int>(0, (a, b) => a + b);
    final multiple = d['multiple'] == true;
    final voters = (d['voters'] ?? 0) as int;
    return _Card(
      icon: Icons.poll_rounded,
      kind: multiple ? 'Sondage · plusieurs choix' : 'Sondage',
      title: d['question'] as String,
      children: [
        for (final (i, o) in options.indexed)
          _PollOption(
            label: o,
            count: i < results.length ? results[i] : 0,
            ratio: total == 0 ? 0 : (results[i] / total),
            selected: mineVotes.contains(i),
            onTap: () {
              var next = [...mineVotes];
              if (multiple) {
                next.contains(i) ? next.remove(i) : next.add(i);
              } else {
                next = next.contains(i) ? [] : [i];
              }
              onAction('vote', {'options': next});
            },
          ),
        Text(
          '$voters participant${voters > 1 ? 's' : ''}',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _PollOption extends StatelessWidget {
  const _PollOption({
    required this.label,
    required this.count,
    required this.ratio,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final double ratio;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: ratio.clamp(0, 1),
                child: Container(
                  color: AppColors.primary.withValues(alpha: .12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: selected ? AppColors.primary : AppColors.textHint,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(label)),
                  Text(
                    '$count',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
