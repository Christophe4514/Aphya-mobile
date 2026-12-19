import 'package:flutter/material.dart';

import '../../api/session.dart';
import '../../components/page.dart';
import '../../components/ui.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';

/// Aphya Bot : vérifie un médicament avec le dossier (allergies, maladies, ordonnances).
class BotView extends StatefulWidget {
  const BotView({super.key, this.standalone = false});

  /// Ouvert depuis un autre écran (flèche de retour en haut).
  final bool standalone;

  @override
  State<BotView> createState() => _BotViewState();
}

class _BotViewState extends State<BotView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Message>[];
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _busy) return;
    _input.clear();
    setState(() {
      _messages.add(_Message.user(text));
      _busy = true;
    });
    try {
      final res = await SessionScope.read(
        context,
      ).api.post('patient/bot/', {'text': text});
      setState(() => _messages.add(_Message.bot(res)));
    } catch (e) {
      setState(() => _messages.add(_Message.error(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = SessionScope.of(context).user?.firstName ?? '';
    final body = _body(name);
    return widget.standalone ? AppPage(body: body) : body;
  }

  Widget _body(String name) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(
              16,
              widget.standalone ? 0 : MediaQuery.paddingOf(context).top + 14,
              16,
              12,
            ),
            children: [
              _Intro(name: name, onPick: _ask),
              for (final m in _messages) ...[
                _Bubble(m),
                const SizedBox(height: 10),
              ],
              if (_busy)
                const Text(
                  'Aphya Bot vérifie…',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _ask(),
                    decoration: const InputDecoration(
                      hintText: 'Un médicament, par exemple « Amoxicilline »',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Envoyer',
                  onPressed: _busy ? null : _ask,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.name, required this.onPick});

  final String name;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('Aphya Bot'),
        const SizedBox(height: 4),
        const Text(
          'Votre assistant santé',
          style: TextStyle(
            fontFamily: AppTheme.titleFont,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Bonjour $name. Avant de prendre un médicament, demandez-moi : je le compare à vos allergies, '
          'vos maladies et vos ordonnances en cours. Je ne pose pas de diagnostic.',
          style: const TextStyle(color: AppColors.textSecondary, height: 1.45),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in const [
              'Paracétamol',
              'Amoxicilline',
              'Ibuprofène',
              'Antipaludéen',
            ])
              ActionChip(
                label: Text(s),
                onPressed: () => onPick(s),
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.border),
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textBody,
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _Message {
  _Message.user(this.text) : fromBot = false, data = null, isError = false;
  _Message.bot(this.data) : fromBot = true, text = '', isError = false;
  _Message.error(this.text) : fromBot = true, data = null, isError = true;

  final bool fromBot;
  final String text;
  final Map<String, dynamic>? data;
  final bool isError;
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);

  final _Message m;

  @override
  Widget build(BuildContext context) {
    if (!m.fromBot) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            m.text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
    if (m.isError) {
      return AppCard(
        child: Text(m.text, style: const TextStyle(color: AppColors.danger)),
      );
    }
    final d = m.data!;
    final alerts = listOf(d['alerts']);
    final rx = listOf(d['prescriptions']);
    final available = listOf(d['available']);
    final danger = alerts.any((a) => a['level'] == 'danger');
    return AppCard(
      borderColor: danger ? const Color(0xFFFECACA) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                danger ? Icons.warning_amber_rounded : Icons.verified_outlined,
                color: danger ? AppColors.danger : AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  d['verdict'] as String,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: danger
                        ? AppColors.dangerText
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          for (final a in alerts) ...[
            const SizedBox(height: 8),
            Text(
              a['text'] as String,
              style: TextStyle(
                color: a['level'] == 'danger'
                    ? AppColors.dangerText
                    : AppColors.textBody,
                height: 1.4,
              ),
            ),
          ],
          for (final r in rx) ...[
            const SizedBox(height: 8),
            Text(
              'Prescrit par ${r['doctor']} le ${r['date']} : ${[r['dosage'], r['duration']].where((s) => (s as String).isNotEmpty).join(', ')}.',
              style: const TextStyle(color: AppColors.textBody, height: 1.4),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            available.isEmpty
                ? 'Pas encore disponible dans les pharmacies APHYA.'
                : 'Disponible : ${available.map((a) => '${a['name']} à ${formatCdf(a['price'] as num)} (${a['pharmacy']})').join(' ; ')}.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
