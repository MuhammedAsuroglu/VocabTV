import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../core/text/js_case.dart' show jsLower;
import '../../models/word_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/stream_utils.dart';
import '../../repositories/word_repository.dart';
import '../../router/paths.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/firestore_list_view.dart';
import '../../widgets/show_message.dart';

/// Kelimelerim satiri: kayitli kart ve/veya bilinen kelime. Bilinen kelimenin karti askida: durum 'Bilinen'.
class MyWord {
  const MyWord({required this.lemma, required this.status, this.card, this.known = false});
  final String lemma;
  final CardStatus status;
  final SavedWord? card;
  final bool known;

  String get translation => card?.translation ?? '';

  /// saved + known -> alfabetik tek liste.
  static List<MyWord> merge(List<SavedWord> saved, List<KnownWord> known) {
    final knownSet = {for (final k in known) k.lemma};
    final cards = {for (final s in saved) s.lemma: s};
    final lemmas = {...cards.keys, ...knownSet}.toList()..sort();
    return [
      for (final l in lemmas)
        MyWord(
          lemma: l,
          card: cards[l],
          known: knownSet.contains(l),
          status: knownSet.contains(l) ? CardStatus.known : cards[l]!.status,
        ),
    ];
  }
}

/// Ekran 11 - Kelimelerim: kayitli + bilinen kelimeler; arama, durum suzgeci (Yeni / Ogreniliyor / Olgun / Bilinen),
/// onayli silme. Sekme sayfasi: Scaffold kurmaz.
class MyWordsScreen extends StatefulWidget {
  const MyWordsScreen({super.key});

  @override
  State<MyWordsScreen> createState() => _MyWordsScreenState();
}

class _MyWordsScreenState extends State<MyWordsScreen> {
  final _search = TextEditingController();
  String _query = '';
  CardStatus? _status;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(MyWord w) {
    if (_status != null && w.status != _status) return false;
    if (_query.isEmpty) return true;
    return jsLower(w.lemma).contains(_query) || jsLower(w.translation).contains(_query);
  }

  Future<void> _delete(String uid, MyWord w) async {
    final ok = await showConfirmDialog(
      context,
      title: '"${w.lemma}" silinsin mi?',
      message: w.card != null
          ? 'Kart ve tekrar zamanlaması silinir. Geçmiş tekrar kayıtların kalır.'
          : 'Kelime bilinenlerinden çıkarılır.',
    );
    if (!ok || !mounted) return;
    final repo = WordRepository(context.read<AppServices>().db);
    try {
      if (w.card != null) await repo.deleteSaved(uid, w.lemma);
      if (w.known) await repo.unmarkKnown(uid, w.lemma);
      if (mounted) showMessage(context, 'Silindi.');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.uid ?? '';
    final perms = context.watch<PermissionProvider>();
    final canDelete = perms.can(Collections.savedWords, Op.delete) && perms.can(Collections.knownWords, Op.delete);
    final repo = WordRepository(context.read<AppServices>().db);
    return FirestoreListView<MyWord>(
      key: ValueKey('my-words-$uid'),
      stream: () =>
          combineLatestAll<Object?>([repo.watchSaved(uid), repo.watchKnown(uid)])
              .map((v) => MyWord.merge(v[0] as List<SavedWord>, v[1] as List<KnownWord>)),
      filter: _matches,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('words-search'),
            controller: _search,
            onChanged: (q) => setState(() => _query = jsLower(q.trim())),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Kelime ya da anlam ara'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Tümü'),
                selected: _status == null,
                onSelected: (_) => setState(() => _status = null),
              ),
              for (final s in CardStatus.values)
                ChoiceChip(
                  key: Key('status-${s.name}'),
                  label: Text(s.label),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                ),
            ],
          ),
        ],
      ),
      emptyIcon: Icons.bookmarks_outlined,
      emptyMessage: 'Henüz kelimen yok. Bir bölümde "Kaydet" ya da "Biliyorum" dediğin kelimeler burada görünür.',
      itemBuilder: (context, w) => Card(
        child: ListTile(
          title: Text(w.lemma),
          subtitle: Text(w.translation.isEmpty ? w.status.label : '${w.translation} · ${w.status.label}'),
          trailing: canDelete
              ? IconButton(
                  key: Key('delete-${w.lemma}'),
                  tooltip: 'Sil',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(uid, w),
                )
              : null,
          onTap: () => context.push(Routes.word(w.lemma)),
        ),
      ),
    );
  }
}
