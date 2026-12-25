import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/srs/scheduler.dart' as srs;
import '../../models/word_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/review_session.dart';
import '../../repositories/word_repository.dart';
import '../../router/routes_student.dart' show StudentPaths;
import '../../services/app_services.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';
import '../content/content_widgets.dart';

/// Ekran 10 - Tekrar: bugun vakti gelen kartlar (saved_words; bilinen kelimenin karti askida). On yuz kelime, dokununca
/// arka yuz anlam; 4 dugme (Tekrar / Zor / Iyi / Kolay) altinda sonraki aralik. Her cevap tek toplu yazmada saved_words +
/// review_logs + daily_stats (WordRepository.answer). Bitince ozet. Sekme sayfasi: Scaffold kurmaz.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final WordRepository _repo = WordRepository(context.read<AppServices>().db);
  late final ReviewSession _session = ReviewSession(_repo);
  late Future<void> _loading;
  bool? _visible; // sekme gorunur mu (kabuk gizli sekmede TickerMode'u kapatir)

  @override
  void initState() {
    super.initState();
    _loading = _load();
    _session.addListener(_onSession);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && _visible == false) _refresh();
    _visible = visible;
  }

  /// Sessiz yenileme: hata olursa eldeki sira kalir (ilk yukleme ve 'Tekrar dene' hatayi zaten gosterir).
  Future<void> _refresh() async {
    try {
      final (saved, known) = await _fetch();
      if (mounted) _session.resume(saved, known);
    } catch (_) {}
  }

  @override
  void dispose() {
    _session.removeListener(_onSession);
    _session.dispose();
    super.dispose();
  }

  void _onSession() {
    final e = _session.error;
    if (e != null && mounted) showError(context, e);
  }

  Future<(List<SavedWord>, Set<String>)> _fetch() async {
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    return (await _repo.loadSaved(uid), await _repo.loadKnownLemmas(uid));
  }

  Future<void> _load() async {
    final (saved, known) = await _fetch();
    if (mounted) _session.start(saved, known);
  }

  void _reload() => setState(() => _loading = _load());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snap) {
        // FutureBuilder<void> veride null tasir: AsyncBody'nin 'veri var' denetimi icin bitti mi'ye bakilir.
        final done = snap.connectionState == ConnectionState.done;
        if (snap.hasError) {
          return ErrorView(
            message: 'Kartlar yüklenemedi. İnternet bağlantını kontrol edip tekrar dene.',
            onRetry: _reload,
          );
        }
        if (!done) return const LoadingView();
        return ListenableBuilder(listenable: _session, builder: (context, _) => _content());
      },
    );
  }

  Widget _content() {
    final s = _session;
    if (s.done && s.reviewed == 0) {
      return EmptyView(
        message: 'Bugün tekrar yok. Bölümlerden kelime kaydedince kartların burada çıkar.',
        icon: Icons.style_outlined,
        actionLabel: 'Kütüphaneye git',
        onAction: () => context.go(StudentPaths.library),
      );
    }
    if (s.done) return _summary(s);
    final card = s.current!;
    final theme = Theme.of(context);
    final previews = s.previews;
    return PageBody(
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Kalan ${s.remaining} kart', key: const Key('review-remaining')),
          const SizedBox(height: 8),
          Card(
            child: InkWell(
              key: const Key('review-card'),
              borderRadius: BorderRadius.circular(12),
              onTap: s.flipped ? null : s.flip,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
                child: Column(
                  children: [
                    Text(card.lemma, style: theme.textTheme.headlineMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    if (s.flipped)
                      Text(
                        card.translation.isEmpty ? 'Anlam kaydedilmemiş.' : card.translation,
                        key: const Key('review-back'),
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      )
                    else
                      const Text('Anlamını hatırla, sonra karta dokun.', textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!s.flipped)
            FilledButton(key: const Key('review-flip'), onPressed: s.flip, child: const Text('Cevabı göster'))
          else
            _ratingButtons(previews, s.busy),
        ],
      ),
    );
  }

  static const _labels = {srs.again: 'Tekrar', srs.hard: 'Zor', srs.good: 'İyi', srs.easy: 'Kolay'};

  Widget _ratingButtons(Map<int, String> previews, bool busy) {
    return LayoutBuilder(
      builder: (context, box) {
        // dar ekranda 2x2, genis ekranda tek sira: 360 px'te dugme yazisi kesilmesin
        final columns = box.maxWidth >= 480 ? 4 : 2;
        final width = (box.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in srs.ratings) SizedBox(width: width, child: _rateButton(r, previews[r] ?? '', busy)),
          ],
        );
      },
    );
  }

  Widget _rateButton(int r, String preview, bool busy) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_labels[r]!),
          Text(intervalLabel(preview), style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
    final onPressed = busy ? null : () => _session.answer(r);
    // 'Iyi' en sik cevap: vurgulu (altyazi sarisi), digerleri cerceveli
    return r == srs.good
        ? FilledButton(key: Key('rate-$r'), onPressed: onPressed, child: child)
        : OutlinedButton(key: Key('rate-$r'), onPressed: onPressed, child: child);
  }

  Widget _summary(ReviewSession s) {
    final accuracy = s.reviewed == 0 ? 0 : (s.correct * 100) ~/ s.reviewed; // asagi yuvarlama
    return PageBody(
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Bugünlük bitti', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          StatGrid(
            children: [
              StatTile(label: 'cevap', value: '${s.reviewed}'),
              StatTile(label: 'doğru oranı', value: '%$accuracy'),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton(key: const Key('review-reload'), onPressed: _reload, child: const Text('Yeniden yükle')),
        ],
      ),
    );
  }
}
