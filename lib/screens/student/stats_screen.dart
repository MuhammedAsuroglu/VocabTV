import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/study_stats.dart';
import '../../models/word_card.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/stream_utils.dart';
import '../../repositories/stats_repository.dart';
import '../../repositories/word_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/page_body.dart';
import '../../widgets/state_views.dart';
import '../content/content_widgets.dart';

class _Stats {
  const _Stats(this.days, this.saved, this.known);
  final List<DailyStat> days;
  final int saved;
  final int known;
}

/// Ekran 12 - Istatistiklerim: son 7 / 30 gunun daily_stats ozeti (tekrar, dogru orani, yeni kelime), gunluk tekrar
/// cubuklari, toplam bilinen / kayitli kelime. Tam sayfa.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int _days = 7;
  late Stream<_Stats> _stream;

  @override
  void initState() {
    super.initState();
    _stream = _build();
  }

  Stream<_Stats> _build() {
    final db = context.read<AppServices>().db;
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    final words = WordRepository(db);
    return combineLatestAll<Object?>([
      StatsRepository(db).watchRange(uid, _days),
      words.watchSaved(uid),
      words.watchKnown(uid),
    ]).map((v) => _Stats(v[0] as List<DailyStat>, (v[1] as List<SavedWord>).length, (v[2] as List<KnownWord>).length));
  }

  void _setDays(int d) => setState(() {
    _days = d;
    _stream = _build();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İstatistiklerim')),
      body: StreamBuilder<_Stats>(
        stream: _stream,
        builder: (context, snap) => AsyncBody<_Stats>(
          snapshot: snap,
          onRetry: () => setState(() => _stream = _build()),
          builder: (context, s) => _content(s),
        ),
      ),
    );
  }

  Widget _content(_Stats s) {
    final theme = Theme.of(context);
    final reviews = s.days.fold<int>(0, (n, d) => n + d.reviews);
    final correct = s.days.fold<int>(0, (n, d) => n + d.correct);
    final newWords = s.days.fold<int>(0, (n, d) => n + d.newWords);
    final period = DailyStat(userId: '', date: '', reviews: reviews, correct: correct);
    final max = s.days.fold<int>(0, (m, d) => d.reviews > m ? d.reviews : m);
    return PageBody(
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('Son 7 gün')),
              ButtonSegment(value: 30, label: Text('Son 30 gün')),
            ],
            selected: {_days},
            onSelectionChanged: (v) => _setDays(v.first),
          ),
          const SizedBox(height: 16),
          StatGrid(
            children: [
              StatTile(label: 'bilinen kelime', value: '${s.known}'),
              StatTile(label: 'kayıtlı kart', value: '${s.saved}'),
              StatTile(label: 'tekrar', value: '$reviews'),
              StatTile(label: 'doğru oranı', value: period.accuracy == null ? '-' : '%${period.accuracy}'),
            ],
          ),
          const SizedBox(height: 8),
          Text('Bu dönemde $newWords yeni kelime kaydettin.'),
          const SizedBox(height: 16),
          Text('Günlük tekrar', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (reviews == 0 && newWords == 0)
            const EmptyView(message: 'Bu dönemde çalışma yok. Tekrar yaptıkça burada görünür.', icon: Icons.bar_chart)
          else
            for (final d in s.days.reversed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(width: 64, child: Text(shortDate(d.date))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: max == 0 ? 0 : d.reviews / max,
                          minHeight: 10,
                          color: theme.colorScheme.primary,
                          backgroundColor: AppColors.muted.withValues(alpha: 0.15),
                        ),
                      ),
                    ),
                    SizedBox(width: 48, child: Text('${d.reviews}', textAlign: TextAlign.right)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
