import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../core/srs/word_state.dart' show dueDays;
import '../../core/text/meanings.dart';
import '../../models/episode.dart';
import '../../models/word_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/library_repository.dart';
import '../../repositories/meaning_repository.dart';
import '../../repositories/word_repository.dart';
import '../../router/paths.dart';
import '../../services/app_services.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';
import 'content_widgets.dart';

class _Info {
  const _Info(this.level, this.translation, this.groups, this.episodes);
  final String level;
  final String translation;
  final List<MeaningGroup> groups;
  final List<(Episode, int)> episodes;
}

/// Ekran 9 - Kelime detayi: seviye, Turkce anlam (once translations/{lemma}_tr, yoksa paketteki anlamlar), diger anlamlar,
/// bilinen / kayitli durumu ve kart zamanlamasi, gectigi bolumler. Tam sayfa.
class WordDetailScreen extends StatefulWidget {
  const WordDetailScreen({super.key, required this.lemma});
  final String lemma;

  @override
  State<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends State<WordDetailScreen> {
  late Future<_Info> _info;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _info = _load();
  }

  String get _uid => context.read<AuthProvider>().user?.uid ?? '';
  WordRepository get _words => WordRepository(context.read<AppServices>().db);

  Future<_Info> _load() async {
    final db = context.read<AppServices>().db;
    final meanings = MeaningRepository(db);
    final r = await Future.wait<Object>([
      meanings.levelOf(widget.lemma),
      meanings.translationOf(widget.lemma),
      meanings.meaningGroups(widget.lemma),
      LibraryRepository(db).episodesWithWord(_uid, widget.lemma),
    ]);
    return _Info(r[0] as String, r[1] as String, r[2] as List<MeaningGroup>, r[3] as List<(Episode, int)>);
  }

  Future<void> _act(Future<void> Function() action, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showMessage(context, done);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.lemma)),
      body: FutureBuilder<_Info>(
        future: _info,
        builder: (context, snap) => AsyncBody<_Info>(
          snapshot: snap,
          onRetry: () => setState(() => _info = _load()),
          builder: (context, info) => PageBody(scrollable: true, child: _content(info)),
        ),
      ),
    );
  }

  Widget _content(_Info info) {
    final theme = Theme.of(context);
    final perms = context.watch<PermissionProvider>();
    final personal = perms.can(Collections.knownWords, Op.read) && perms.can(Collections.savedWords, Op.read);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(widget.lemma, style: theme.textTheme.headlineSmall),
            LevelBadge(info.level),
          ],
        ),
        const SizedBox(height: 12),
        Text('Türkçe', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(info.translation.isEmpty ? 'Anlamı bulunamadı.' : info.translation, style: theme.textTheme.bodyLarge),
        if (info.groups.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final g in info.groups)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('${_posLabel(g.pos)}: ${g.terms.join(', ')}'),
            ),
        ],
        if (personal) ...[
          const SizedBox(height: 16),
          StreamBuilder<(bool, SavedWord?)>(
            stream: _stateStream ??= _words.watchWord(_uid, widget.lemma),
            builder: (context, snap) => snap.hasData
                ? _stateCard(snap.data!.$1, snap.data!.$2, info, perms)
                : snap.hasError
                ? const Text('Kelime durumu yüklenemedi.')
                : const LinearProgressIndicator(),
          ),
        ],
        const SizedBox(height: 16),
        Text('Geçtiği bölümler', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        if (info.episodes.isEmpty)
          const Text('Bu kelime bölümlerinde geçmiyor.')
        else
          for (final (e, count) in info.episodes)
            Card(
              child: ListTile(
                title: Text(e.title),
                subtitle: Text('$count kez'),
                onTap: () => context.push(Routes.episode(e.id)),
              ),
            ),
      ],
    );
  }

  Stream<(bool, SavedWord?)>? _stateStream;

  Widget _stateCard(bool known, SavedWord? card, _Info info, PermissionProvider perms) {
    final uid = _uid;
    final lemma = widget.lemma;
    final String status;
    if (known) {
      status = card == null ? 'Bu kelimeyi biliyorsun.' : 'Bu kelimeyi biliyorsun; kartı Tekrar\'da askıda.';
    } else if (card != null) {
      status = 'Kartlarında · ${cardStateLabel(card.state)} · ${_dueText(card)}';
    } else {
      status = 'Yeni kelime: henüz bilinen ya da kayıtlı değil.';
    }
    final canKnow = perms.can(Collections.knownWords, Op.create);
    final canUnknow = perms.can(Collections.knownWords, Op.delete);
    final canSave = perms.can(Collections.savedWords, Op.create);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(status, key: const Key('word-status')),
            const SizedBox(height: 12),
            if (!known && canKnow)
              OutlinedButton(
                key: const Key('word-know'),
                onPressed: _busy ? null : () => _act(() => _words.markKnown(uid, lemma), 'Bilinenlere eklendi.'),
                child: const Text('Biliyorum'),
              ),
            if (known && canUnknow)
              OutlinedButton(
                key: const Key('word-unknow'),
                onPressed: _busy ? null : () => _act(() => _words.unmarkKnown(uid, lemma), 'Bilinenlerden çıkarıldı.'),
                child: const Text('Bilinenlerden çıkar'),
              ),
            // Kaydetmek 'ogrenmek istiyorum': bilinen kelime bilinenlerden cikar, askidaki kart Tekrar'a doner.
            if ((card == null || known) && canSave) ...[
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('word-save'),
                onPressed: _busy
                    ? null
                    : () => _act(
                        () => _words.saveWord(uid, lemma, translation: info.translation),
                        card == null ? 'Kartlarına kaydedildi.' : 'Kart Tekrar\'a döndü.',
                      ),
                child: Text(card == null ? 'Kartlarıma kaydet' : 'Yeniden öğren'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _dueText(SavedWord card) {
    if (card.state == 'new') return 'ilk tekrarını bekliyor';
    final days = card.due == null ? null : dueDays(card.due);
    if (days == null) return '';
    if (days <= 0) return 'tekrar zamanı geldi';
    return '$days gün sonra tekrar';
  }

  static String _posLabel(String pos) => switch (pos) {
    'noun' => 'isim',
    'verb' => 'fiil',
    'adj' => 'sıfat',
    'adv' => 'zarf',
    'pron' => 'zamir',
    'prep' => 'edat',
    'conj' => 'bağlaç',
    'intj' => 'ünlem',
    _ => 'diğer',
  };
}
