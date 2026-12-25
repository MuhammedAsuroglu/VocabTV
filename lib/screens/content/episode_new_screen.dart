import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/episode.dart';
import '../../models/episode_draft.dart';
import '../../models/show.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/library_repository.dart';
import '../../repositories/meaning_repository.dart';
import '../../router/paths.dart';
import '../../services/app_services.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';
import 'content_widgets.dart';

/// Secilen dosya: adi ve metni.
typedef PickedText = ({String name, String text});

/// Ekran 7 - Bolum ekle: dizi sec/olustur, baslik, sezon/bolum no, dosya sec -> 'Hazirla' (cihazda) -> ozet -> 'Kaydet'.
/// TELIF (NFR-02): dosya metni yalnizca bellekte; buluta sadece sayilar ve kelime listesi gider (episodes + episode_words).
/// ROLDEN BAGIMSIZ (ogrenci ve ogretmen). Tam sayfa: kendi Scaffold'u.
class EpisodeNewScreen extends StatefulWidget {
  const EpisodeNewScreen({super.key});

  /// Testte dosya secici yerine kullanilir (gercek secici platform penceresi acar).
  @visibleForTesting
  static Future<PickedText?> Function()? debugPicker;

  @override
  State<EpisodeNewScreen> createState() => _EpisodeNewScreenState();
}

const _newShow = '__new__';

class _EpisodeNewScreenState extends State<EpisodeNewScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _showTitle = TextEditingController();
  final _season = TextEditingController();
  final _number = TextEditingController();
  String? _showId;
  String _kind = 'series';
  PickedText? _file;
  EpisodeDraft? _draft;
  bool _preparing = false;
  bool _saving = false;
  late final Stream<List<Show>> _shows;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    _shows = LibraryRepository(context.read<AppServices>().db).watchShows(uid);
  }

  @override
  void dispose() {
    _title.dispose();
    _showTitle.dispose();
    _season.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<PickedText?> _pick() async {
    final override = EpisodeNewScreen.debugPicker;
    if (override != null) return override();
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['srt', 'vtt', 'txt']);
    if (files.isEmpty) return null;
    final bytes = await files.first.readAsBytes();
    // Cogu altyazi UTF-8; degilse (eski Windows dosyalari) latin1 ile okunur ki dosya hic acilmamazlik yapmasin.
    var text = utf8.decode(bytes, allowMalformed: true);
    if (text.contains('\uFFFD')) text = latin1.decode(bytes);
    return (name: files.first.name, text: text);
  }

  Future<void> _choose() async {
    try {
      final f = await _pick();
      if (f == null || !mounted) return;
      setState(() {
        _file = f;
        _draft = null; // yeni dosya: eski ozet gecersiz
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _prepare() async {
    final file = _file;
    if (file == null) return;
    setState(() => _preparing = true);
    try {
      final lex = await MeaningRepository(context.read<AppServices>().db).lexicon();
      await Future<void>.delayed(Duration.zero); // ilerleme gostergesi once cizilsin
      final draft = EpisodeDraft.analyze(file.text, lex);
      if (!mounted) return;
      setState(() => _draft = draft);
      if (draft.isEmpty) showMessage(context, 'Dosyada kelime bulunamadı. Başka bir dosya seç.', error: true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  (String, String)? _createdShow; // (baslik|tur, showId)

  int? _int(TextEditingController c) => int.tryParse(c.text.trim());

  Future<void> _save(bool newShow) async {
    final draft = _draft;
    if (draft == null || draft.isEmpty || _saving) return;
    if (!_form.currentState!.validate()) return;
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    final repo = LibraryRepository(context.read<AppServices>().db);
    setState(() => _saving = true);
    try {
      var showId = _showId ?? '';
      if (newShow) {
        // Dizi yazilip bolum yazilamazsa 'Kaydet'e yeniden basinca ikinci ayni dizi olusmasin.
        final key = '${_showTitle.text.trim()}|$_kind';
        if (_createdShow?.$1 != key) {
          _createdShow = (key, await repo.createShow(uid: uid, title: _showTitle.text, kind: _kind));
        }
        showId = _createdShow!.$2;
      }
      final id = await repo.saveEpisode(
        uid: uid,
        showId: showId,
        title: _title.text,
        season: _int(_season),
        number: _int(_number),
        draft: draft,
      );
      if (!mounted) return;
      showMessage(context, 'Bölüm kaydedildi.');
      context.pushReplacement(Routes.episode(id));
    } catch (e) {
      if (mounted) {
        showError(context, e);
        setState(() => _saving = false);
      }
    }
  }

  static String? _titleRule(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Başlık yaz.';
    if (t.length > 100) return 'Başlık en fazla 100 karakter olabilir.';
    return null;
  }

  static String? _numberRule(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final n = int.tryParse(t);
    return n == null || n < 0 || n > 9999 ? 'Sayı yaz.' : null;
  }

  @override
  Widget build(BuildContext context) {
    final perms = context.watch<PermissionProvider>();
    Widget body;
    if (perms.loading) {
      body = const LoadingView();
    } else if (!perms.can(Collections.episodes, Op.create) || !perms.can(Collections.shows, Op.create)) {
      body = const EmptyView(message: 'Bölüm eklemeye yetkin yok.', icon: Icons.lock_outline);
    } else {
      body = StreamBuilder<List<Show>>(
        stream: _shows,
        builder: (context, snap) =>
            AsyncBody<List<Show>>(snapshot: snap, builder: (context, shows) => _formBody(shows)),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Bölüm ekle')),
      body: body,
    );
  }

  Widget _formBody(List<Show> shows) {
    if (_showId != null && _showId != _newShow && !shows.any((s) => s.id == _showId)) _showId = null;
    final selected = _showId ?? (shows.isEmpty ? _newShow : null);
    final newShow = selected == _newShow;
    final draft = _draft;
    return PageBody(
      scrollable: true,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              key: const Key('episode-show'),
              initialValue: selected,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Dizi / film'),
              items: [
                for (final s in shows)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(s.title, overflow: TextOverflow.ellipsis),
                  ),
                const DropdownMenuItem(value: _newShow, child: Text('Yeni dizi / film ekle')),
              ],
              validator: (v) => v == null ? 'Dizi / film seç.' : null,
              onChanged: (v) => setState(() => _showId = v),
            ),
            if (newShow) ...[
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('episode-show-title'),
                controller: _showTitle,
                decoration: const InputDecoration(labelText: 'Dizi / film adı'),
                validator: _titleRule,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _kind,
                decoration: const InputDecoration(labelText: 'Tür'),
                items: [for (final k in Show.kinds) DropdownMenuItem(value: k, child: Text(Show.kindLabel(k)))],
                onChanged: (v) => setState(() => _kind = v ?? 'series'),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('episode-title'),
              controller: _title,
              decoration: const InputDecoration(labelText: 'Bölüm başlığı'),
              validator: _titleRule,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('episode-season'),
                    controller: _season,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Sezon (isteğe bağlı)'),
                    validator: _numberRule,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('episode-number'),
                    controller: _number,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Bölüm no (isteğe bağlı)'),
                    validator: _numberRule,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('episode-pick'),
              onPressed: _preparing || _saving ? null : _choose,
              icon: const Icon(Icons.upload_file),
              label: Text(
                _file == null ? 'Dosya seç (.srt, .vtt, .txt)' : _file!.name,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            const Text('Dosya yalnızca bu cihazda işlenir; altyazı metni hiçbir yere gönderilmez.'),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('episode-prepare'),
              onPressed: _file == null || _preparing || _saving ? null : _prepare,
              child: const Text('Hazırla'),
            ),
            if (_preparing)
              const Padding(
                padding: EdgeInsets.all(16),
                child: LoadingView(message: 'Kelimeler hazırlanıyor…'),
              ),
            if (draft != null && !draft.isEmpty) ...[
              const SizedBox(height: 16),
              _DraftSummary(draft: draft),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('episode-save'),
                onPressed: _saving ? null : () => _save(newShow),
                child: Text(_saving ? 'Kaydediliyor…' : 'Kaydet'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DraftSummary extends StatelessWidget {
  const _DraftSummary({required this.draft});
  final EpisodeDraft draft;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Özet', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        StatGrid(
          children: [
            StatTile(label: 'cümle', value: '${draft.sentenceCount}'),
            StatTile(label: 'kelime geçişi', value: '${draft.tokenCount}'),
            StatTile(label: 'farklı kelime', value: '${draft.uniqueLemmas}'),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LevelDistribution(counts: draft.levelCounts, levels: storedLevels),
          ),
        ),
      ],
    );
  }
}
