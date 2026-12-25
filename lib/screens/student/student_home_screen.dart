import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/episode.dart';
import '../../models/study_stats.dart';
import '../../models/user_settings.dart';
import '../../models/word_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../providers/review_session.dart';
import '../../repositories/stream_utils.dart';
import '../../repositories/library_repository.dart';
import '../../repositories/stats_repository.dart';
import '../../repositories/user_settings_repository.dart';
import '../../repositories/word_repository.dart';
import '../../router/paths.dart';
import '../../router/routes_student.dart' show StudentPaths;
import '../../services/app_services.dart';
import '../../widgets/page_body.dart';
import '../../widgets/state_views.dart';
import '../content/content_widgets.dart';

class _Home {
  const _Home(this.due, this.today, this.settings, this.recent);
  final int due;
  final DailyStat today;
  final UserSettings settings;
  final List<Episode> recent;
}

/// Ekran 5 - Ogrenci ana sayfasi: bugunku tekrar sayisi, gunluk hedef ilerlemesi (tekrar / user_settings.dailyGoal),
/// son bolumler. Sekme sayfasi: Scaffold kurmaz.
class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  late Stream<_Home> _stream;

  @override
  void initState() {
    super.initState();
    _stream = _build();
  }

  Stream<_Home> _build() {
    final db = context.read<AppServices>().db;
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    final words = WordRepository(db);
    return combineLatestAll<Object?>([
      words.watchSaved(uid),
      words.watchKnown(uid),
      StatsRepository(db).watchToday(uid),
      UserSettingsRepository(db).watch(uid),
      LibraryRepository(db).watchEpisodes(uid),
    ]).map((v) {
      final known = {for (final k in v[1] as List<KnownWord>) k.lemma};
      final due = ReviewSession.dueCards(v[0] as List<SavedWord>, known, DateTime.now()).length;
      return _Home(due, v[2] as DailyStat, v[3] as UserSettings, (v[4] as List<Episode>).take(3).toList());
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<_Home>(
      stream: _stream,
      builder: (context, snap) => AsyncBody<_Home>(
        snapshot: snap,
        onRetry: () => setState(() => _stream = _build()),
        builder: (context, h) => _content(h),
      ),
    );
  }

  Widget _content(_Home h) {
    final theme = Theme.of(context);
    final user = context.watch<AuthProvider>().user;
    final canAdd = context.watch<PermissionProvider>().can(Collections.episodes, Op.create);
    final goal = h.settings.dailyGoal;
    final done = h.today.reviews;
    return PageBody(
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Merhaba, ${user?.displayName ?? ''}', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Bugünkü tekrar', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    h.due == 0 ? 'Bugün tekrar edecek kart yok.' : '${h.due} kart seni bekliyor.',
                    key: const Key('home-due'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: h.due == 0 ? null : () => context.go(StudentPaths.review),
                    child: const Text('Tekrara başla'),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Günlük hedef', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    done >= goal ? 'Hedef tamam: $done / $goal tekrar' : '$done / $goal tekrar',
                    key: const Key('home-goal'),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: goal == 0 ? 0 : (done / goal).clamp(0, 1), minHeight: 10),
                  ),
                  const SizedBox(height: 8),
                  Text('Bugün ${h.today.newWords} yeni kelime kaydettin.'),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => context.push(StudentPaths.stats),
                      child: const Text('İstatistiklerim'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Son bölümler', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          if (h.recent.isEmpty)
            EmptyView(
              message: 'Henüz bölüm eklemedin.',
              icon: Icons.video_library_outlined,
              actionLabel: canAdd ? 'Bölüm ekle' : null,
              onAction: canAdd ? () => context.push(Routes.episodeNew) : null,
            )
          else
            for (final e in h.recent)
              Card(
                child: ListTile(
                  title: Text(e.title),
                  subtitle: Text('${e.uniqueLemmas} kelime'),
                  trailing: e.difficulty == null ? null : LevelBadge(e.difficulty!),
                  onTap: () => context.push(Routes.episode(e.id)),
                ),
              ),
        ],
      ),
    );
  }
}
