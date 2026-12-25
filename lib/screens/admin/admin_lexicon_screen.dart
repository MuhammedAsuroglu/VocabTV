import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/admin_word.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/admin_content_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/firestore_list_view.dart';
import '../../widgets/show_message.dart';
import 'admin_word_dialogs.dart';
import 'search_text.dart';

/// Ekran 25: sozluk (lexicon) ve ceviri (translations) ekle / duzenle / sil, arama.
class AdminLexiconScreen extends StatefulWidget {
  const AdminLexiconScreen({super.key});

  @override
  State<AdminLexiconScreen> createState() => _AdminLexiconScreenState();
}

class _AdminLexiconScreenState extends State<AdminLexiconScreen> {
  late final AdminContentRepository _repo = AdminContentRepository(context.read<AppServices>().db);
  bool _translations = false;
  String _query = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _actor => context.read<AuthProvider>().user!.uid;

  Future<void> _guard(Future<void> Function() action, String done) async {
    try {
      await action();
      if (mounted) showMessage(context, done);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _editWord([AdminWord? current]) async {
    final actor = _actor;
    final word = await showDialog<AdminWord>(context: context, builder: (_) => AdminWordDialog(current: current));
    if (word == null || !mounted) return;
    try {
      // Ekleme var olan kelimenin ustune sessizce yazmasin.
      if (current == null && await _repo.wordExists(word.lemma)) {
        if (mounted) showMessage(context, 'Bu kelime zaten var. Listeden düzenle.', error: true);
        return;
      }
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    await _guard(() => _repo.saveWord(actor, word), 'Kelime kaydedildi.');
  }

  Future<void> _editTranslation([AdminTranslation? current]) async {
    final actor = _actor;
    final t = await showDialog<AdminTranslation>(
        context: context, builder: (_) => AdminTranslationDialog(current: current));
    if (t == null || !mounted) return;
    try {
      if (current == null && await _repo.translationExists(t.id)) {
        if (mounted) showMessage(context, 'Bu kelimenin çevirisi zaten var. Listeden düzenle.', error: true);
        return;
      }
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    await _guard(() => _repo.saveTranslation(actor, t), 'Çeviri kaydedildi.');
  }

  Future<void> _delete(String lemma, Future<void> Function(String actor) delete) async {
    final actor = _actor;
    final ok = await showConfirmDialog(context, title: 'Silinsin mi?', message: '"$lemma" kaydı silinecek.');
    if (ok) await _guard(() => delete(actor), 'Silindi.');
  }

  @override
  Widget build(BuildContext context) {
    final perms = context.watch<PermissionProvider>();
    final coll = _translations ? Collections.translations : Collections.lexicon;
    final canCreate = perms.can(coll, Op.create);
    final canUpdate = perms.can(coll, Op.update);
    final canDelete = perms.can(coll, Op.delete);
    final q = foldForSearch(_query.trim());
    bool matches(String s) => foldForSearch(s).contains(q);

    Widget tile(String title, String subtitle, VoidCallback onEdit, VoidCallback onDelete) => Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (canUpdate) IconButton(tooltip: 'Düzenle', icon: const Icon(Icons.edit_outlined), onPressed: onEdit),
                if (canDelete) IconButton(tooltip: 'Sil', icon: const Icon(Icons.delete_outline), onPressed: onDelete),
              ],
            ),
          ),
        );

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Kelimeler')),
            ButtonSegment(value: true, label: Text('Çeviriler')),
          ],
          selected: {_translations},
          onSelectionChanged: (s) => setState(() {
            _translations = s.first;
            _search.clear();
            _query = '';
          }),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('lexicon-search'),
          controller: _search,
          decoration: const InputDecoration(labelText: 'Ara', prefixIcon: Icon(Icons.search)),
          onChanged: (v) => setState(() => _query = v),
        ),
        if (canCreate) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => _translations ? _editTranslation() : _editWord(),
            icon: const Icon(Icons.add),
            label: Text(_translations ? 'Çeviri ekle' : 'Kelime ekle'),
          ),
        ],
      ],
    );

    // Anahtar sekmeye gore: FirestoreListView akisi yalnizca yeni State'te yeniden kurar.
    if (_translations) {
      return FirestoreListView<AdminTranslation>(
        key: const ValueKey('translations'),
        stream: _repo.watchTranslations,
        filter: (t) => matches(t.lemma) || matches(t.text),
        emptyMessage: 'Henüz çeviri yok.',
        header: header,
        itemBuilder: (context, t) => tile(
          t.lemma,
          '${t.text} (${t.lang})',
          () => _editTranslation(t),
          () => _delete(t.lemma, (actor) => _repo.deleteTranslation(actor, t)),
        ),
      );
    }
    return FirestoreListView<AdminWord>(
      key: const ValueKey('words'),
      stream: _repo.watchWords,
      filter: (w) => matches(w.lemma),
      emptyMessage: 'Henüz eklenmiş kelime yok.',
      header: header,
      itemBuilder: (context, w) => tile(
        w.lemma,
        [w.level, w.pos].where((s) => s.isNotEmpty).join(' · '),
        () => _editWord(w),
        () => _delete(w.lemma, (actor) => _repo.deleteWord(actor, w)),
      ),
    );
  }
}
