import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../core/text/lexicon.dart' show cefrLevels;
import '../../core/text/js_case.dart' show jsLower;
import '../../models/episode.dart';
import '../../models/show.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/library_repository.dart';
import '../../router/paths.dart';
import '../../services/app_services.dart';
import '../../widgets/firestore_list_view.dart';
import 'content_widgets.dart';

/// Ekran 6 - Kutuphane: kullanicinin bolumleri; baslik / dizi adinda arama, zorluk ve tur suzgeci.
/// ROLDEN BAGIMSIZ: ogretmenin 'Bolumler' sekmesi de bunu kullanir (rotayi lider baglar). Sekme sayfasi: Scaffold kurmaz.
/// Ilerleme (bilinmeyen X kelime) yalnizca episode_progress okuma izni olan rolde okunur; digerinde bolumun kelime sayisi.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _level; // null: hepsi
  String? _kind;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(LibraryEntry e) {
    if (_level != null && e.episode.difficulty != _level) return false;
    if (_kind != null && e.show?.kind != _kind) return false;
    if (_query.isEmpty) return true;
    final hay = jsLower('${e.episode.title} ${e.show?.title ?? ''}');
    return hay.contains(_query);
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.uid ?? '';
    final perms = context.watch<PermissionProvider>();
    final withProgress = perms.can(Collections.episodeProgress, Op.read);
    final canAdd = perms.can(Collections.episodes, Op.create);
    final repo = LibraryRepository(context.read<AppServices>().db);
    void add() => context.push(Routes.episodeNew);

    return FirestoreListView<LibraryEntry>(
      // izin yuklenince sorgu degisir (ilerleme eklenir): yeni Key yeni akis kurar
      key: ValueKey('library-$uid-$withProgress'),
      stream: () => repo.watchLibrary(uid, withProgress: withProgress),
      wide: true,
      filter: _matches,
      header: _Filters(
        search: _search,
        level: _level,
        kind: _kind,
        canAdd: canAdd,
        onAdd: add,
        onQuery: (q) => setState(() => _query = jsLower(q.trim())),
        onLevel: (l) => setState(() => _level = l),
        onKind: (k) => setState(() => _kind = k),
      ),
      emptyIcon: Icons.video_library_outlined,
      emptyMessage: 'Kütüphanen boş. Bir altyazı dosyası (.srt, .vtt, .txt) ekleyerek başla.',
      emptyActionLabel: canAdd ? 'İlk bölümünü ekle' : null,
      onEmptyAction: canAdd ? add : null,
      itemBuilder: (context, e) => _EpisodeTile(entry: e, withProgress: withProgress),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.search,
    required this.level,
    required this.kind,
    required this.canAdd,
    required this.onAdd,
    required this.onQuery,
    required this.onLevel,
    required this.onKind,
  });

  final TextEditingController search;
  final String? level;
  final String? kind;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<String> onQuery;
  final ValueChanged<String?> onLevel;
  final ValueChanged<String?> onKind;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('library-search'),
          controller: search,
          onChanged: onQuery,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Bölüm ya da dizi ara'),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButton<String?>(
              key: const Key('library-level'),
              value: level,
              onChanged: onLevel,
              items: [
                const DropdownMenuItem(value: null, child: Text('Tüm zorluklar')),
                for (final l in cefrLevels) DropdownMenuItem(value: l, child: Text('Zorluk $l')),
              ],
            ),
            DropdownButton<String?>(
              key: const Key('library-kind'),
              value: kind,
              onChanged: onKind,
              items: [
                const DropdownMenuItem(value: null, child: Text('Tüm türler')),
                for (final k in Show.kinds) DropdownMenuItem(value: k, child: Text(Show.kindLabel(k))),
              ],
            ),
          ],
        ),
        if (canAdd) ...[
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Bölüm ekle')),
        ],
      ],
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({required this.entry, required this.withProgress});
  final LibraryEntry entry;
  final bool withProgress;

  @override
  Widget build(BuildContext context) {
    final e = entry.episode;
    final where = [entry.show?.title ?? '', e.code].where((s) => s.isNotEmpty).join(' · ');
    final words = withProgress ? 'Bilinmeyen ${entry.unknownCount} kelime' : '${e.uniqueLemmas} kelime';
    final difficulty = e.difficulty;
    return Card(
      child: ListTile(
        title: Text(e.title),
        subtitle: Text(where.isEmpty ? words : '$where\n$words'),
        isThreeLine: where.isNotEmpty,
        trailing: difficulty == null ? null : LevelBadge(difficulty),
        onTap: () => context.push(Routes.episode(e.id)),
      ),
    );
  }
}
