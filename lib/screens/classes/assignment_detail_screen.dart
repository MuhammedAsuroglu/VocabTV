import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/assignment.dart';
import '../../models/assignment_content.dart';
import '../../models/assignment_progress.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/assignment_content_repository.dart';
import '../../repositories/assignment_repository.dart';
import '../../router/paths.dart';
import '../../services/app_services.dart';
import '../../widgets/state_views.dart';
import 'class_widgets.dart';

/// Ogrencinin odev detayi (ekran 14'un alt sayfasi): odevdeki kelimeler ve kacini bildigi.
/// 'Bildiklerim' known_words'ten okunur; yuzde degisince assignment_progress yazilir (ogretmen raporu bunu okur).
class AssignmentDetailScreen extends StatefulWidget {
  const AssignmentDetailScreen({super.key, required this.assignmentId});
  final String assignmentId;

  @override
  State<AssignmentDetailScreen> createState() => _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState extends State<AssignmentDetailScreen> {
  late final AppServices _services = context.read<AppServices>();
  late final String _uid = context.read<AuthProvider>().user?.uid ?? '';
  late final AssignmentRepository _repo = AssignmentRepository(_services.db);
  late Stream<({Assignment? value})> _stream = _watch();

  /// Son yazilan (bilinen, toplam): ayni sayilar icin tekrar yazilmaz.
  (int, int)? _synced;

  Stream<({Assignment? value})> _watch() => _repo.watch(widget.assignmentId).map((a) => (value: a));

  void _sync(Assignment a, AssignmentWords w) {
    final key = (w.knownCount, w.total);
    if (_synced == key) return;
    _synced = key;
    // Arka planda: yazma basarisiz olsa da ogrenci kelimelerini gorebilsin (sonraki acilista tekrar denenir).
    _repo.syncProgress(assignment: a, studentId: _uid, known: w.knownCount, total: w.total).catchError((Object _) {
      _synced = null;
      return 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ödev')),
      body: StreamBuilder<({Assignment? value})>(
        stream: _stream,
        builder: (context, snap) => AsyncBody<({Assignment? value})>(
          snapshot: snap,
          onRetry: () => setState(() => _stream = _watch()),
          isEmpty: (r) => r.value == null,
          emptyMessage: 'Ödev bulunamadı. Öğretmenin silmiş olabilir.',
          emptyIcon: Icons.search_off,
          builder: (context, r) =>
              _Words(key: ValueKey(r.value!.episodeId), assignment: r.value!, uid: _uid, onWords: _sync),
        ),
      ),
    );
  }
}

class _Words extends StatefulWidget {
  const _Words({super.key, required this.assignment, required this.uid, required this.onWords});
  final Assignment assignment;
  final String uid;
  final void Function(Assignment a, AssignmentWords w) onWords;

  @override
  State<_Words> createState() => _WordsState();
}

class _WordsState extends State<_Words> {
  late Stream<AssignmentWords> _stream = _watch();

  Stream<AssignmentWords> _watch() =>
      AssignmentContentRepository(context.read<AppServices>().db).watchAssignmentWords(widget.assignment, widget.uid);

  @override
  Widget build(BuildContext context) {
    final a = widget.assignment;
    return StreamBuilder<AssignmentWords>(
      stream: _stream,
      builder: (context, snap) => AsyncBody<AssignmentWords>(
        snapshot: snap,
        onRetry: () => setState(() => _stream = _watch()),
        builder: (context, w) {
          if (w.total > 0) {
            WidgetsBinding.instance.addPostFrameCallback((_) => widget.onWords(a, w));
          }
          final percent = AssignmentProgress.percentOf(w.knownCount, w.total);
          final late = a.isOverdue(DateTime.now()) && percent < 100;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(a.title, style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      DueLabel(dueAt: a.dueAt, prefix: w.episodeTitle, late: late),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bildiklerim: ${w.knownCount} / ${w.total} kelime',
                                key: const Key('assignment-known'),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              PercentBar(percent: percent, late: late, width: 160),
                              const SizedBox(height: 8),
                              const Text(
                                'Bir kelimeye dokun, anlamına bak ve "biliyorum" de; sayı kendiliğinden artar.',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SectionTitle('Kelimeler'),
                      if (w.lemmas.isEmpty)
                        const InlineEmpty(message: 'Bu ödevde henüz kelime yok.')
                      else
                        for (final lemma in w.lemmas)
                          Card(
                            child: ListTile(
                              leading: Icon(
                                w.known.contains(lemma) ? Icons.check_circle : Icons.radio_button_unchecked,
                                color: w.known.contains(lemma) ? cefrColors['A1'] : AppColors.muted,
                              ),
                              title: Text(lemma),
                              subtitle: Text(w.known.contains(lemma) ? 'Biliyorum' : 'Henüz bilinmiyor'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => context.push(Routes.word(lemma)),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
