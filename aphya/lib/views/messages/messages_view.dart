import 'dart:async';

import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/session.dart';
import '../../components/aphya_logo.dart';
import '../../components/pro_shell.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';

/// Messagerie entre un patient et les médecins de ses ordonnances (et inversement).
/// Les messages sont chiffrés en base ; les notifications ne contiennent pas le texte.
class MessagesView extends StatelessWidget {
  const MessagesView({super.key, this.embedded = false});

  /// Dans un onglet (pas d'AppBar propre).
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final api = SessionScope.of(context).api;
    final body = ApiLoader(
      load: () => api.get('messages/'),
      builder: (context, data, reload) {
        final items = listOf(data['items']);
        return ListView(
          padding: EdgeInsets.fromLTRB(16, embedded ? 0 : 12, 16, 32),
          children: [
            if (embedded)
              const TabHeader('Messages', eyebrow: 'Messagerie', padded: false),
            if (items.isEmpty)
              const EmptyState(
                icon: Icons.forum_outlined,
                title: 'Aucune conversation',
                message:
                    'Vous pouvez écrire aux personnes liées à une ordonnance APHYA.',
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (i, c) in items.indexed) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        leading: InitialsAvatar(_initials(c['name'] as String)),
                        title: Text(
                          c['name'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          (c['last'] as String).isEmpty
                              ? 'Aucun message'
                              : '${c['last_mine'] == true ? 'Vous : ' : ''}${c['last']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: (c['unread'] as int) > 0
                            ? CircleAvatar(
                                radius: 11,
                                backgroundColor: AppColors.primary,
                                child: Text(
                                  '${c['unread']}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              )
                            : Text(
                                c['date'] as String,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textHint,
                                ),
                              ),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ThreadView(
                                contactId: c['id'] as int,
                                name: c['name'] as String,
                              ),
                            ),
                          );
                          reload();
                        },
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
    if (embedded) return SafeArea(child: body);
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: body,
    );
  }
}

String _initials(String name) {
  final parts = name
      .replaceAll('Dr ', '')
      .split(' ')
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

class ThreadView extends StatefulWidget {
  const ThreadView({super.key, required this.contactId, required this.name});

  final int contactId;
  final String name;

  @override
  State<ThreadView> createState() => _ThreadViewState();
}

class _ThreadViewState extends State<ThreadView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, dynamic>>? _items;
  String? _error;
  bool _sending = false;
  Timer? _poll;

  String get _path => 'messages/${widget.contactId}/';

  @override
  void initState() {
    super.initState();
    _refresh();
    _poll = Timer.periodic(const Duration(seconds: 20), (_) => _refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _show(Map<String, dynamic> data) {
    if (!mounted) return;
    setState(() {
      _items = listOf(data['items']);
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _refresh() async {
    try {
      _show(await SessionScope.read(context).api.get(_path));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      _show(
        await SessionScope.read(context).api.post(_path, {'message': text}),
      );
      _input.clear();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: Column(
        children: [
          Expanded(
            child: _items == null
                ? Center(
                    child: _error == null ? const AphyaLoader() : Text(_error!),
                  )
                : _items!.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Écrivez le premier message.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    itemCount: _items!.length,
                    itemBuilder: (_, i) => _Bubble(m: _items![i]),
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Votre message',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: 'Envoyer',
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.m});

  final Map<String, dynamic> m;

  @override
  Widget build(BuildContext context) {
    final mine = m['mine'] == true;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .78,
        ),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : Colors.white,
          border: mine ? null : Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SelectableText(
              m['text'] as String,
              style: TextStyle(
                color: mine ? Colors.white : AppColors.textPrimary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${m['date']}${mine && m['read'] == true ? ' · lu' : ''}',
              style: TextStyle(
                fontSize: 10.5,
                color: mine ? Colors.white70 : AppColors.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
