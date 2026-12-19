import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/ui.dart';
import '../../models/user_role.dart';
import '../../utils/app_colors.dart';
import 'chat_bubbles.dart';
import 'chat_common.dart';
import 'chat_forms.dart';
import 'contact_info_view.dart';

/// Une discussion : appels en haut, messages épinglés, bulles, bouton + et saisie.
class ChatView extends StatefulWidget {
  const ChatView({super.key, required this.contactId, required this.name});

  final int contactId;
  final String name;

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final _input = TextEditingController();
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _keys = <int, GlobalKey>{};
  Map<String, dynamic>? _data;
  String? _error;
  bool _sending = false;
  bool _searching = false;
  Map<String, dynamic>? _reply;
  int _pinIndex = 0;
  int? _flash;
  Timer? _poll;
  Timer? _debounce;

  String get _path => 'messages/${widget.contactId}/';
  List<Map<String, dynamic>> get _items => listOf(_data?['items']);
  Map<String, dynamic> get _contact =>
      (_data?['contact'] as Map?)?.cast<String, dynamic>() ??
      {'name': widget.name, 'initials': '?', 'subtitle': ''};
  Map<String, dynamic> get _meta =>
      (_data?['meta'] as Map?)?.cast<String, dynamic>() ?? {};

  @override
  void initState() {
    super.initState();
    _refresh(scroll: true);
    _poll = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!_searching && ModalRoute.of(context)?.isCurrent == true) _refresh();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _debounce?.cancel();
    _input.dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _show(Map<String, dynamic> data, {bool scroll = false}) {
    if (!mounted) return;
    final atEnd =
        !_scroll.hasClients ||
        _scroll.position.maxScrollExtent - _scroll.offset < 120;
    final grew = listOf(data['items']).length != _items.length;
    setState(() {
      _data = data;
      _error = null;
    });
    if (scroll || (grew && atEnd)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
  }

  Future<void> _refresh({bool scroll = false}) async {
    try {
      final q = _search.text.trim();
      _show(
        await SessionScope.read(
          context,
        ).api.get(_path, query: q.isEmpty ? null : {'q': q}),
        scroll: scroll,
      );
    } on ApiException catch (e) {
      if (mounted && _data == null) setState(() => _error = e.message);
    }
  }

  /// Envoie un message de n'importe quel type (utilisé aussi par les fenêtres).
  Future<Map<String, dynamic>> _send(
    String kind,
    Map<String, dynamic> body,
  ) async {
    final data = await SessionScope.read(context).api.post(_path, {
      'kind': kind,
      if (_reply != null) 'reply_to': _reply!['id'],
      ...body,
    });
    _search.clear();
    _searching = false;
    setState(() => _reply = null);
    _show(data, scroll: true);
    return data;
  }

  Future<void> _sendText() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _send('text', {'message': text});
      _input.clear();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendFile(String kind, String name, List<int> bytes) async {
    String? caption = '';
    if (kind == 'photo') {
      caption = await askText(
        context,
        'Légende (facultatif)',
        action: 'Envoyer',
        optional: true,
      );
      if (caption == null) return;
    }
    if (!mounted) return;
    showMessage(context, 'Envoi en cours…');
    try {
      final data = await SessionScope.read(context).api.upload(
        _path,
        {
          'kind': kind,
          'message': caption,
          if (_reply != null) 'reply_to': '${_reply!['id']}',
        },
        [UploadFile('file', name, bytes)],
      );
      setState(() => _reply = null);
      _show(data, scroll: true);
      if (mounted) {
        showMessage(
          context,
          kind == 'photo' ? 'Photo envoyée.' : 'Document envoyé.',
        );
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2200,
        imageQuality: 85,
      );
      if (x == null) return;
      var name = x.name;
      if (!RegExp(
        r'\.(jpe?g|png|webp)$',
        caseSensitive: false,
      ).hasMatch(name)) {
        name = '$name.jpg';
      }
      await _sendFile('photo', name, await x.readAsBytes());
    } catch (_) {
      if (mounted) showMessage(context, "Impossible d'ouvrir les photos.");
    }
  }

  Future<void> _pickDocument() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'doc',
        'docx',
        'xls',
        'xlsx',
        'txt',
        'jpg',
        'jpeg',
        'png',
      ],
    );
    if (file == null) return;
    await _sendFile('document', file.name, await file.xFile.readAsBytes());
  }

  Future<void> _call(String mode) async {
    try {
      final data = await _send('call', {
        'data': {'mode': mode},
      });
      if (mounted) await openLink(context, (data['call_url'] ?? '') as String);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _act(
    Map<String, dynamic> m,
    String action, [
    Map<String, dynamic>? extra,
  ]) async {
    try {
      final r = await SessionScope.read(context).api.post(
        'messages/${widget.contactId}/m/${m['id']}/',
        {'action': action, ...?extra},
      );
      if (mounted) showMessage(context, r['detail'] as String);
      await _refresh();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _onCardAction(
    Map<String, dynamic> m,
    String action, [
    Map<String, dynamic>? extra,
  ]) async {
    if (action == 'paid') {
      final ref = await askText(
        context,
        'Référence de la transaction',
        action: 'Confirmer',
        hint: 'Ex. : MP2612ABC',
      );
      if (ref == null) return;
      extra = {'reference': ref};
    }
    await _act(m, action, extra);
  }

  void _goto(int id) {
    final key = _keys[id];
    if (key?.currentContext == null) {
      showMessage(context, 'Message introuvable.');
      return;
    }
    Scrollable.ensureVisible(
      key!.currentContext!,
      alignment: .4,
      duration: const Duration(milliseconds: 350),
    );
    setState(() => _flash = id);
    Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _flash = null);
    });
  }

  // ------------------------------------------------------------- menu « + »
  void _attachMenu() {
    final patient = SessionScope.read(context).user?.role == UserRole.patient;
    final items = <(String, IconData, Color, VoidCallback)>[
      (
        'Caméra',
        Icons.photo_camera_rounded,
        AppColors.textPrimary,
        () => _pickImage(ImageSource.camera),
      ),
      (
        'Photos',
        Icons.photo_library_rounded,
        AppColors.primary,
        () => _pickImage(ImageSource.gallery),
      ),
      (
        'Document',
        Icons.description_rounded,
        const Color(0xFF7C3AED),
        _pickDocument,
      ),
      (
        'Localisation',
        Icons.location_on_rounded,
        AppColors.success,
        () => locationForm(context, _send),
      ),
      (
        'Contact',
        Icons.contact_phone_rounded,
        const Color(0xFF0891B2),
        () => contactForm(context, _send),
      ),
      if (patient)
        (
          'Dossier médical',
          Icons.medical_information_rounded,
          AppColors.danger,
          () => dossierForm(context, _send),
        ),
      (
        'Ordonnance',
        Icons.receipt_long_rounded,
        const Color(0xFF9333EA),
        () => prescriptionForm(context, _send, listOf(_meta['prescriptions'])),
      ),
      (
        'Sondage',
        Icons.poll_rounded,
        const Color(0xFFD97706),
        () => pollForm(context, _send),
      ),
      (
        'Événement',
        Icons.event_rounded,
        const Color(0xFFE11D48),
        () => eventForm(context, _send, _meta, _contact['name'] as String),
      ),
      (
        'Paiement',
        Icons.payments_rounded,
        const Color(0xFF059669),
        () => paymentForm(context, _send, _meta),
      ),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            mainAxisSpacing: 14,
            childAspectRatio: .82,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final (label, icon, color, run) in items)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    run();
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 27,
                        backgroundColor: color,
                        child: Icon(icon, color: Colors.white, size: 25),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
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

  // ------------------------------------------------------------- appui long
  void _messageMenu(Map<String, dynamic> m) {
    final text = ((m['text'] ?? '') as String).isNotEmpty
        ? m['text'] as String
        : m['preview'] as String;
    final starred = m['starred'] == true;
    final pinned = m['pinned'] == true;
    final options = <(String, IconData, VoidCallback, bool)>[
      (
        'Répondre',
        Icons.reply_rounded,
        () => setState(() => _reply = m),
        false,
      ),
      ('Transférer', Icons.shortcut_rounded, () => _forward(m), false),
      ('Copier', Icons.copy_rounded, () => copyText(context, text), false),
      (
        (m['note'] ?? '').toString().isEmpty
            ? 'Ajouter une note'
            : 'Modifier la note',
        Icons.sticky_note_2_outlined,
        () async {
          final note = await askText(
            context,
            'Note personnelle (visible par vous seul)',
            initial: (m['note'] ?? '') as String,
            action: 'Enregistrer',
            optional: true,
          );
          if (note != null) _act(m, 'note', {'note': note});
        },
        false,
      ),
      ('Infos', Icons.info_outline_rounded, () => _info(m), false),
      (
        starred ? 'Retirer des importants' : 'Important',
        starred ? Icons.star_rounded : Icons.star_border_rounded,
        () => _act(m, starred ? 'unstar' : 'star'),
        false,
      ),
      (
        pinned ? 'Désépingler' : 'Épingler',
        pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
        () => _act(m, pinned ? 'unpin' : 'pin'),
        false,
      ),
      ('Traduire', Icons.translate_rounded, () => _translate(text), false),
      ('Supprimer', Icons.delete_outline_rounded, () => _delete(m), true),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  m['preview'] as String,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
              for (final (label, icon, run, danger) in options) ...[
                if (danger)
                  const Divider(
                    height: 10,
                    thickness: 6,
                    color: AppColors.surfaceMuted,
                  ),
                ListTile(
                  title: Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      color: danger ? AppColors.danger : null,
                    ),
                  ),
                  trailing: Icon(
                    icon,
                    color: danger ? AppColors.danger : AppColors.textSecondary,
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    run();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _info(Map<String, dynamic> m) async {
    try {
      final d = await SessionScope.read(
        context,
      ).api.get('messages/${widget.contactId}/m/${m['id']}/');
      if (!mounted) return;
      await showChatSheet<void>(
        context,
        title: 'Infos du message',
        builder: (_, _) => Column(
          children: [
            SheetChoice(
              Icons.done_all_rounded,
              'Lu',
              subtitle: ((d['read'] ?? '') as String).isEmpty
                  ? '—'
                  : d['read'] as String,
            ),
            SheetChoice(
              Icons.done_rounded,
              'Envoyé',
              subtitle: d['sent'] as String,
            ),
            SheetChoice(
              Icons.person_outline_rounded,
              'De',
              subtitle: d['from'] as String,
            ),
            if ((d['pinned'] ?? '').toString().isNotEmpty)
              SheetChoice(
                Icons.push_pin_rounded,
                'Épinglé par ${d['pinned_by']}',
                subtitle: d['pinned'] as String,
              ),
            if (d['forwarded'] == true)
              const SheetChoice(Icons.shortcut_rounded, 'Message transféré'),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  void _translate(String text) {
    final langs = listOf(_meta['languages']);
    showChatSheet<void>(
      context,
      title: 'Traduire en…',
      builder: (ctx, _) => Column(
        children: [
          for (final l in langs)
            SheetChoice(
              Icons.translate_rounded,
              l['label'] as String,
              onTap: () {
                Navigator.of(ctx).pop();
                final t = Uri.encodeComponent(
                  text.length > 1500 ? text.substring(0, 1500) : text,
                );
                openLink(
                  context,
                  'https://translate.google.com/?sl=auto&tl=${l['value']}&op=translate&text=$t',
                );
              },
            ),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              "Le texte du message sera envoyé à Google Traduction, un service extérieur à APHYA. "
              "Évitez de traduire des informations médicales sensibles.",
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _forward(Map<String, dynamic> m) async {
    final api = SessionScope.read(context).api;
    List<Map<String, dynamic>> contacts;
    try {
      contacts = listOf((await api.get('messages/'))['items']);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
      return;
    }
    if (!mounted) return;
    final chosen = <int>{};
    final r = await showChatSheet<Map<String, dynamic>>(
      context,
      title: 'Transférer à…',
      action: 'Transférer',
      onAction: () async {
        if (chosen.isEmpty) {
          throw SheetError('Choisissez au moins une conversation.');
        }
        try {
          return await api.post(
            'messages/${widget.contactId}/m/${m['id']}/forward/',
            {'to': chosen.toList()},
          );
        } on ApiException catch (e) {
          throw SheetError(e.message);
        }
      },
      builder: (_, setSheet) => Column(
        children: [
          for (final c in contacts)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: chosen.contains(c['id']),
              onChanged: (v) => setSheet(
                () => v == true
                    ? chosen.add(c['id'] as int)
                    : chosen.remove(c['id']),
              ),
              secondary: PersonAvatar(c, size: 40),
              title: Text(c['name'] as String),
            ),
        ],
      ),
    );
    if (r != null && mounted) {
      showMessage(context, r['detail'] as String);
      _refresh();
    }
  }

  void _delete(Map<String, dynamic> m) {
    showChatSheet<void>(
      context,
      title: 'Supprimer le message ?',
      builder: (ctx, _) => Column(
        children: [
          if (m['can_delete_for_all'] == true)
            SheetChoice(
              Icons.groups_outlined,
              'Supprimer pour tout le monde',
              color: AppColors.danger,
              onTap: () {
                Navigator.of(ctx).pop();
                _act(m, 'delete_all');
              },
            ),
          SheetChoice(
            Icons.person_outline_rounded,
            'Supprimer pour moi',
            color: AppColors.danger,
            onTap: () {
              Navigator.of(ctx).pop();
              _act(m, 'delete_me');
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openInfo() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ContactInfoView(
          contactId: widget.contactId,
          onCall: _call,
          onSearch: () => setState(() => _searching = true),
          onGoto: _goto,
        ),
      ),
    );
    _refresh();
  }

  // ------------------------------------------------------------- affichage
  @override
  Widget build(BuildContext context) {
    final c = _contact;
    final pinned = listOf(_data?['pinned']);
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5FB),
      appBar: AppBar(
        titleSpacing: 0,
        title: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Rechercher dans la discussion',
                  border: InputBorder.none,
                ),
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 350),
                    () => _refresh(scroll: true),
                  );
                },
              )
            : InkWell(
                onTap: _openInfo,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      PersonAvatar(c, size: 38),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c['name'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              (c['subtitle'] ?? '') as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        actions: _searching
            ? [
                IconButton(
                  tooltip: 'Fermer la recherche',
                  onPressed: () {
                    _search.clear();
                    setState(() => _searching = false);
                    _refresh(scroll: true);
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ]
            : [
                IconButton(
                  tooltip: 'Appel vidéo',
                  onPressed: () => _call('video'),
                  icon: const Icon(Icons.videocam_outlined),
                ),
                IconButton(
                  tooltip: 'Appel vocal',
                  onPressed: () => _call('audio'),
                  icon: const Icon(Icons.call_outlined),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Plus',
                  onSelected: (v) => v == 'search'
                      ? setState(() => _searching = true)
                      : _openInfo(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'info',
                      child: Text('Infos du contact'),
                    ),
                    PopupMenuItem(value: 'search', child: Text('Rechercher')),
                  ],
                ),
              ],
      ),
      body: Column(
        children: [
          if (pinned.isNotEmpty) _pinnedBar(pinned),
          Expanded(child: _thread()),
          if (_reply != null) _replyBar(),
          _composer(),
        ],
      ),
    );
  }

  Widget _pinnedBar(List<Map<String, dynamic>> pinned) {
    final p = pinned[pinned.length - 1 - (_pinIndex % pinned.length)];
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () {
          _goto(p['id'] as int);
          setState(() => _pinIndex++);
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.push_pin_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  p['preview'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (pinned.length > 1)
                Text(
                  '${(_pinIndex % pinned.length) + 1}/${pinned.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thread() {
    if (_data == null) {
      return Center(
        child: _error == null
            ? const AphyaLoader()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
      );
    }
    final items = _items;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.forum_outlined,
                size: 44,
                color: AppColors.primaryLine,
              ),
              const SizedBox(height: 10),
              Text(
                _searching
                    ? 'Aucun message trouvé.'
                    : 'Écrivez le premier message.',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              const Text(
                "Messages chiffrés sur nos serveurs. En cas d'urgence, appelez les secours.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
            ],
          ),
        ),
      );
    }
    final rows = <Widget>[];
    String day = '';
    for (final m in items) {
      if (m['day'] != day) {
        day = m['day'] as String;
        rows.add(
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                day,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        );
      }
      final id = m['id'] as int;
      rows.add(
        KeyedSubtree(
          key: _keys.putIfAbsent(id, GlobalKey.new),
          child: ChatBubble(
            m: m,
            contactName: _contact['name'] as String,
            highlight: _flash == id,
            onLongPress: () => _messageMenu(m),
            onAction: (a, [extra]) => _onCardAction(m, a, extra),
            onQuoteTap: _goto,
          ),
        ),
      );
    }
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      child: Column(children: rows),
    );
  }

  Widget _replyBar() {
    final r = _reply!;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 0, 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(10),
          border: const Border(
            left: BorderSide(color: AppColors.primary, width: 4),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r['mine'] == true ? 'Vous' : _contact['name'] as String,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    r['preview'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Annuler la réponse',
              onPressed: () => setState(() => _reply = null),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _composer() => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
      color: Colors.white,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            tooltip: 'Joindre',
            onPressed: _data == null ? null : _attachMenu,
            icon: const Icon(
              Icons.add_rounded,
              size: 28,
              color: AppColors.primary,
            ),
          ),
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 5,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Votre message',
                counterText: '',
                filled: true,
                fillColor: AppColors.surfaceMuted,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            tooltip: 'Envoyer',
            onPressed: _sending ? null : _sendText,
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    ),
  );
}
