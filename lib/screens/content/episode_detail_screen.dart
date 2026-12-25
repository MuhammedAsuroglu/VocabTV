import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../core/srs/word_state.dart';
import '../../core/text/meanings.dart';
import '../../models/episode.dart';
import '../../models/word_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/stream_utils.dart';
import '../../repositories/assignment_repository.dart';
import '../../repositories/library_repository.dart';
import '../../repositories/meaning_repository.dart';
import '../../repositories/word_repository.dart';
import '../../router/paths.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';
import 'content_widgets.dart';

class _Data {
  const _Data(this.episode, this.words, this.known, this.saved, this.meanings, this.corrections);
  final Episode? episode;
  final List<EpisodeWord> words;
  final Set<String> known;
  final Set<String> saved;
  final Meanings meanings;

  /// Ogretmen / admin duzeltmeleri (translations): paketteki anlamdan once gelir.
  final Map<String, String> corrections;

  String meaningOf(String lemma) => corrections[lemma] ?? meanings.meaningOf(lemma);
}

/// Ekran 8 - Bolum detayi: kelimeler seviyeye gore (secilen seviyenin listesi), her kelimede gecis sayisi, anlam,
/// 'Biliyorum' / 'Kaydet'. ROLDEN BAGIMSIZ: bilinen/kayitli kelime izni olmayan rol (ogretmen) listeyi dugmesiz gorur.
/// Ogrencide bilinen kelime sayisi episode_progress'e yazilir (kutuphanedeki 'bilinmeyen X kelime').
class EpisodeDetailScreen extends StatefulWidget {
  const EpisodeDetailScreen({super.key, required this.episodeId});
  final String episodeId;

  @override
  State<EpisodeDetailScreen> createState() => _EpisodeDetailScreenState();
}

class _EpisodeDetailScreenState extends State<EpisodeDetailScreen> {
  String? _level;
  (int, int)? _savedProgress; // son yazilan (bilinen, toplam): ayni degeri tekrar yazmamak icin
  final Set<String> _busy = {};

  LibraryRepository get _library => LibraryRepository(context.read<AppServices>().db);
  WordRepository get _words => WordRepository(context.read<AppServices>().db);
  String get _uid => context.read<AuthProvider>().user?.uid ?? '';

  Stream<_Data> _stream(bool personal, bool progress) {
    final uid = _uid;
    return combineLatestAll<Object?>([
      _library.watchEpisode(widget.episodeId),
      _library.watchEpisodeWords(widget.episodeId),
      personal ? _words.watchKnown(uid) : Stream.value(const <KnownWord>[]),
      personal ? _words.watchSaved(uid) : Stream.value(const <SavedWord>[]),
      Stream.fromFuture(WordData.meanings()),
      MeaningRepository(context.read<AppServices>().db).watchCorrections(),
    ]).map((v) {
      final data = _Data(
        v[0] as Episode?,
        v[1] as List<EpisodeWord>,
        {for (final k in v[2] as List<KnownWord>) k.lemma},
        {for (final s in v[3] as List<SavedWord>) s.lemma},
        v[4] as Meanings,
        v[5] as Map<String, String>,
      );
      if (progress && data.episode != null) _maybeSaveProgress(uid, data);
      return data;
    });
  }

  void _maybeSaveProgress(String uid, _Data d) {
    final total = d.words.length;
    final known = d.words.where((w) => d.known.contains(w.lemma)).length;
    if (_savedProgress == (known, total)) return;
    _savedProgress = (known, total);
    _library
        .saveProgress(
          EpisodeProgress(
            userId: uid,
            episodeId: widget.episodeId,
            knownCount: known,
            totalCount: total,
            done: total > 0 && known >= total,
          ),
        )
        .catchError((_) {}); // ilerleme yan bilgi: yazilamazsa ekran bozulmasin, sonraki acilista tekrar denenir
  }

  Future<void> _act(String lemma, Future<void> Function() action, String done) async {
    if (_busy.contains(lemma)) return;
    setState(() => _busy.add(lemma));
    try {
      await action();
      if (mounted) showMessage(context, done);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy.remove(lemma));
    }
  }

  Future<void> _delete(Episode e) async {
    final perms = context.read<PermissionProvider>();
    if (perms.can(Collections.assignments, Op.create)) {
      try {
        final n = await AssignmentRepository(context.read<AppServices>().db)
            .countUsingEpisode(teacherId: _uid, episodeId: e.id);
        if (!mounted) return;
        if (n > 0) {
          showMessage(context, 'Bu bölüm $n ödevde kullanılıyor. Önce ödevi sil ya da başka bölüm seç.', error: true);
          return;
        }
      } catch (err) {
        if (mounted) showError(context, err);
        return;
      }
    }
    if (!mounted) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Bölüm silinsin mi?',
      message: '"${e.title}" ve kelime listesi silinir. Kaydettiğin kelimeler kartlarında kalır.',
    );
    if (!ok || !mounted) return;
    try {
      final hasProgress = perms.can(Collections.episodeProgress, Op.delete);
      await _library.deleteEpisode(e.id, progressOf: hasProgress ? _uid : null);
      if (!mounted) return;
      showMessage(context, 'Bölüm silindi.');
      context.pop();
    } catch (err) {
      if (mounted) showError(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final perms = context.watch<PermissionProvider>();
    final personal = perms.can(Collections.knownWords, Op.read) && perms.can(Collections.savedWords, Op.read);
    final canKnow = perms.can(Collections.knownWords, Op.create);
    final canSave = perms.can(Collections.savedWords, Op.create);
    final progress = perms.can(Collections.episodeProgress, Op.create);
    return _Keyed(
      key: ValueKey('episode-${widget.episodeId}-$personal-$progress'),
      stream: () => _stream(personal, progress),
      builder: (context, data, retry) {
        final e = data?.episode;
        final canDelete = e != null && e.ownerId == _uid && perms.can(Collections.episodes, Op.delete);
        return Scaffold(
          appBar: AppBar(
            title: Text(e?.title ?? 'Bölüm'),
            actions: [
              if (canDelete)
                IconButton(tooltip: 'Bölümü sil', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(e)),
            ],
          ),
          body: retry(),
        );
      },
      body: (context, d) {
        if (d.episode == null) {
          return const EmptyView(message: 'Bölüm bulunamadı. Silinmiş olabilir.', icon: Icons.search_off);
        }
        return _body(d, personal && canKnow, personal && canSave);
      },
    );
  }

  Widget _body(_Data d, bool canKnow, bool canSave) {
    final e = d.episode!;
    final byLevel = <String, List<EpisodeWord>>{};
    for (final w in d.words) {
      byLevel.putIfAbsent(w.level, () => []).add(w);
    }
    final levels = [
      for (final l in storedLevels)
        if (byLevel.containsKey(l)) l,
    ];
    final level = levels.contains(_level) ? _level! : (levels.isEmpty ? null : levels.first);
    final list = level == null ? const <EpisodeWord>[] : byLevel[level]!;
    final known = d.words.where((w) => d.known.contains(w.lemma)).length;
    final difficulty = e.difficulty;
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.maxWidth > 760 ? (box.maxWidth - 728) / 2 : 16.0;
        return ListView(
          padding: EdgeInsets.fromLTRB(side, 12, side, 24),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (e.code.isNotEmpty) Text(e.code),
                Text('${d.words.length} kelime'),
                if (canKnow) Text('Bilinen $known kelime'),
                ?(difficulty == null ? null : LevelBadge(difficulty, prefix: 'Zorluk ')),
              ],
            ),
            const SizedBox(height: 12),
            if (levels.isEmpty)
              const EmptyView(message: 'Bu bölümde kelime yok.')
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final l in levels)
                    ChoiceChip(
                      key: Key('level-$l'),
                      label: Text('${levelLabel(l)} (${byLevel[l]!.length})'),
                      selected: l == level,
                      onSelected: (_) => setState(() => _level = l),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              for (final w in list) _wordTile(w, d, canKnow, canSave),
            ],
          ],
        );
      },
    );
  }

  Widget _wordTile(EpisodeWord w, _Data d, bool canKnow, bool canSave) {
    final state = wordState(w.lemma, d.known, d.saved);
    final meaning = d.meaningOf(w.lemma);
    final busy = _busy.contains(w.lemma);
    final uid = _uid;
    final actions = <Widget>[
      if (canKnow)
        state == WordState.known
            ? IconButton(
                key: Key('unknow-${w.lemma}'),
                tooltip: 'Bilinenlerden çıkar',
                icon: const Icon(Icons.check_circle),
                color: Colors.green.shade700,
                onPressed: busy
                    ? null
                    : () => _act(w.lemma, () => _words.unmarkKnown(uid, w.lemma), 'Bilinenlerden çıkarıldı.'),
              )
            : IconButton(
                key: Key('know-${w.lemma}'),
                tooltip: 'Biliyorum',
                icon: const Icon(Icons.check_circle_outline),
                onPressed: busy
                    ? null
                    : () => _act(w.lemma, () => _words.markKnown(uid, w.lemma), 'Bilinenlere eklendi.'),
              ),
      if (canSave)
        state == WordState.saved
            ? const IconButton(tooltip: 'Kayıtlı', icon: Icon(Icons.bookmark), onPressed: null)
            : IconButton(
                key: Key('save-${w.lemma}'),
                tooltip: 'Kaydet',
                icon: const Icon(Icons.bookmark_add_outlined),
                onPressed: busy
                    ? null
                    : () => _act(w.lemma, () async {
                        final tr = await MeaningRepository(context.read<AppServices>().db).translationOf(w.lemma);
                        await _words.saveWord(uid, w.lemma, translation: tr, episodeId: widget.episodeId);
                      }, 'Kartlarına kaydedildi.'),
              ),
    ];
    return Card(
      child: ListTile(
        title: Text(w.lemma),
        subtitle: Text(meaning.isEmpty ? '${w.count} kez' : '$meaning · ${w.count} kez'),
        trailing: actions.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, children: actions),
        onTap: () => context.push(Routes.word(w.lemma)),
      ),
    );
  }
}

/// Akisi bir kez kurup (Key degisince yeniden) yukleniyor / hata / veri durumunu ceken yardimci; AppBar basligi da veriye
/// bagli oldugu icin FirestoreListView yerine.
class _Keyed extends StatefulWidget {
  const _Keyed({super.key, required this.stream, required this.builder, required this.body});
  final Stream<_Data> Function() stream;
  final Widget Function(BuildContext context, _Data? data, Widget Function() body) builder;
  final Widget Function(BuildContext context, _Data data) body;

  @override
  State<_Keyed> createState() => _KeyedState();
}

class _KeyedState extends State<_Keyed> {
  late Stream<_Data> _stream = widget.stream();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<_Data>(
      stream: _stream,
      builder: (context, snap) => widget.builder(
        context,
        snap.data,
        () => AsyncBody<_Data>(
          snapshot: snap,
          onRetry: () => setState(() => _stream = widget.stream()),
          builder: widget.body,
        ),
      ),
    );
  }
}
