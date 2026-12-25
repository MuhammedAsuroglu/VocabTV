import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/assignment.dart';
import '../../models/assignment_content.dart';
import '../../models/class_model_utils.dart';
import '../../models/school_class.dart';
import '../../models/word_pack.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/assignment_content_repository.dart';
import '../../repositories/assignment_repository.dart';
import '../../repositories/class_repository.dart';
import '../../repositories/word_pack_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/form_shell.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';

/// Odevin icerigi nereden: hazir kelime paketi, yeni paket ya da ogretmenin kendi bolumu.
enum _Source { pack, newPack, episode }

class _Loaded {
  const _Loaded({required this.classes, required this.packs, required this.episodes, this.assignment});
  final List<SchoolClass> classes;
  final List<WordPack> packs;
  final List<ContentEpisode> episodes;
  final Assignment? assignment;
}

/// Ekran 18: Odev olustur / duzenle / sil. [assignmentId] null ise yeni odev; [classId] sinifi onceden secer.
class AssignmentEditScreen extends StatefulWidget {
  const AssignmentEditScreen({super.key, this.assignmentId, this.classId});
  final String? assignmentId;
  final String? classId;

  @override
  State<AssignmentEditScreen> createState() => _AssignmentEditScreenState();
}

class _AssignmentEditScreenState extends State<AssignmentEditScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _packTitle = TextEditingController();
  final _packWords = TextEditingController();

  late final AppServices _services = context.read<AppServices>();
  late final String _uid = context.read<AuthProvider>().user?.uid ?? '';
  late Future<_Loaded> _load = _fetch();

  String? _classId;
  _Source _source = _Source.pack;
  String? _packId;
  String? _episodeId;
  String _packLevel = 'A1';
  DateTime _due = DateTime.now().add(const Duration(days: 7));
  bool _busy = false;
  bool _filled = false;

  bool get _editing => widget.assignmentId != null && widget.assignmentId!.isNotEmpty;

  Future<_Loaded> _fetch() async {
    final db = _services.db;
    final classes = await ClassRepository(db).watchTeacherClasses(_uid).first;
    final packs = await WordPackRepository(db).list();
    final episodes = await AssignmentContentRepository(db).teacherEpisodes(_uid);
    final a = _editing ? await AssignmentRepository(db).get(widget.assignmentId!) : null;
    if (_editing && a != null && !episodes.any((e) => e.id == a.episodeId) && !a.episodeId.startsWith('pack_')) {
      // Baskasinin bolumu ya da silinmis bolum: secili kalsin ki kaydetmek icerigi degistirmesin.
      episodes.insert(0, ContentEpisode(id: a.episodeId, title: 'Mevcut içerik', ownerId: ''));
    }
    return _Loaded(classes: classes, packs: packs, episodes: episodes, assignment: a);
  }

  /// Veri ilk geldiginde form alanlarini bir kez doldurur.
  void _fill(_Loaded d) {
    if (_filled) return;
    _filled = true;
    final a = d.assignment;
    if (a == null) {
      final pre = widget.classId;
      _classId = d.classes.any((c) => c.id == pre) ? pre : (d.classes.length == 1 ? d.classes.first.id : null);
      if (d.packs.isEmpty) _source = d.episodes.isEmpty ? _Source.newPack : _Source.episode;
      return;
    }
    _classId = a.classId;
    _title.text = a.title;
    if (a.dueAt != null) _due = a.dueAt!;
    final packId = _packIdOf(a.episodeId);
    if (packId != null && d.packs.any((p) => p.id == packId)) {
      _source = _Source.pack;
      _packId = packId;
    } else {
      _source = _Source.episode;
      _episodeId = a.episodeId;
    }
  }

  /// 'pack_{packId}_{uid}' -> packId (ContentEpisode.packEpisodeId'nin tersi).
  String? _packIdOf(String episodeId) {
    final suffix = '_$_uid';
    if (!episodeId.startsWith('pack_') || !episodeId.endsWith(suffix)) return null;
    return episodeId.substring(5, episodeId.length - suffix.length);
  }

  @override
  void dispose() {
    _title.dispose();
    _packTitle.dispose();
    _packWords.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final first = _due.isBefore(today) ? _due : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: today.add(const Duration(days: 730)),
      helpText: 'Son tarih',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
    );
    if (picked != null) setState(() => _due = picked);
  }

  Future<String> _resolveEpisode(_Loaded d) async {
    final packs = WordPackRepository(_services.db);
    switch (_source) {
      case _Source.pack:
        final p = d.packs.firstWhere((p) => p.id == _packId);
        return packs.ensurePackEpisode(p, _uid);
      case _Source.newPack:
        final p = await packs.create(
          title: _packTitle.text,
          level: _packLevel,
          ownerId: _uid,
          lemmas: WordPack.parseLemmas(_packWords.text),
        );
        return packs.ensurePackEpisode(p, _uid);
      case _Source.episode:
        return _episodeId!;
    }
  }

  Future<void> _save(_Loaded d) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final episodeId = await _resolveEpisode(d);
      final repo = AssignmentRepository(_services.db);
      if (_editing) {
        await repo.update(widget.assignmentId!, title: _title.text, dueAt: _due, episodeId: episodeId);
        if (!mounted) return;
        showMessage(context, 'Ödev kaydedildi.');
      } else {
        final cls = d.classes.firstWhere((c) => c.id == _classId);
        await repo.create(schoolClass: cls, teacherId: _uid, episodeId: episodeId, title: _title.text, dueAt: _due);
        if (!mounted) return;
        showMessage(context, 'Ödev verildi. Sınıftaki öğrencilere bildirim gönderildi.');
      }
      context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Ödevi sil',
      message: 'Ödev öğrencilerin listesinden kalkar. Bu işlem geri alınamaz.',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await AssignmentRepository(_services.db).delete(widget.assignmentId!);
      if (!mounted) return;
      showMessage(context, 'Ödev silindi.');
      context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _contentFields(_Loaded d) {
    switch (_source) {
      case _Source.pack:
        return DropdownButtonFormField<String>(
          key: const Key('assignment-pack'),
          initialValue: _packId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Kelime paketi'),
          items: [
            for (final p in d.packs)
              DropdownMenuItem(
                value: p.id,
                child: Text('${p.title} · ${p.level} · ${p.lemmas.length} kelime', overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => setState(() {
            _packId = v;
            final p = d.packs.where((p) => p.id == v).firstOrNull;
            if (p != null && _title.text.trim().isEmpty) _title.text = p.title;
          }),
          validator: (v) => v == null ? 'Bir kelime paketi seç.' : null,
        );
      case _Source.newPack:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('pack-title'),
              controller: _packTitle,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Paket adı', hintText: 'Örnek: Deniz kelimeleri'),
              validator: (v) => (v?.trim().isEmpty ?? true) ? 'Paket adını yaz.' : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _packLevel,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Seviye'),
              items: [
                for (final l in WordPack.levels)
                  DropdownMenuItem(value: l, child: Text(l == 'UNKNOWN' ? 'Belirsiz' : l)),
              ],
              onChanged: (v) => setState(() => _packLevel = v ?? 'UNKNOWN'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pack-words'),
              controller: _packWords,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Kelimeler',
                hintText: 'Virgülle ya da her satıra bir kelime: storm, lighthouse, wave',
                alignLabelWithHint: true,
              ),
              validator: (v) {
                final n = WordPack.parseLemmas(v ?? '').length;
                if (n == 0) return 'En az bir kelime yaz.';
                if (n > WordPack.maxLemmas) return 'Bir pakette en fazla ${WordPack.maxLemmas} kelime olabilir.';
                return null;
              },
            ),
          ],
        );
      case _Source.episode:
        return DropdownButtonFormField<String>(
          key: const Key('assignment-episode'),
          initialValue: _episodeId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Bölüm'),
          items: [
            for (final e in d.episodes)
              DropdownMenuItem(
                value: e.id,
                child: Text(e.title, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => setState(() => _episodeId = v),
          validator: (v) => v == null ? 'Bir bölüm seç.' : null,
        );
    }
  }

  Widget _formBody(_Loaded d) {
    _fill(d);
    final perms = context.watch<PermissionProvider>();
    final canSave = perms.can(Collections.assignments, _editing ? Op.update : Op.create);
    final canDelete = _editing && perms.can(Collections.assignments, Op.delete);
    final canNewPack = perms.can(Collections.wordPacks, Op.create);
    final sources = [
      if (d.packs.isNotEmpty || _source == _Source.pack) _Source.pack,
      if (canNewPack) _Source.newPack,
      if (d.episodes.isNotEmpty || _source == _Source.episode) _Source.episode,
    ];
    return PageBody(
      scrollable: true,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              key: const Key('assignment-class'),
              initialValue: _classId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Sınıf',
                helperText: _editing ? 'Verilmiş ödevin sınıfı değiştirilemez.' : null,
              ),
              items: [
                for (final c in d.classes)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _editing ? null : (v) => setState(() => _classId = v),
              validator: (v) => v == null ? 'Bir sınıf seç.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('assignment-title'),
              controller: _title,
              maxLength: Assignment.maxTitleLength,
              decoration: const InputDecoration(labelText: 'Ödev başlığı'),
              validator: Assignment.validateTitle,
            ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              key: const Key('assignment-due'),
              onPressed: _pickDate,
              icon: const Icon(Icons.event),
              label: Text('Son tarih: ${formatDay(_due)}'),
            ),
            const SizedBox(height: 16),
            Text('İçerik', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (sources.length > 1)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in sources)
                    ChoiceChip(
                      label: Text(switch (s) {
                        _Source.pack => 'Kelime paketi',
                        _Source.newPack => 'Yeni paket',
                        _Source.episode => 'Bölüm',
                      }),
                      selected: _source == s,
                      onSelected: (_) => setState(() => _source = s),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            if (sources.isEmpty) const Text('Önce bir bölüm ekle ya da kelime paketi oluştur.') else _contentFields(d),
            const SizedBox(height: 20),
            if (canSave) BusyButton(label: _editing ? 'Kaydet' : 'Ödevi ver', busy: _busy, onPressed: () => _save(d)),
            if (canDelete) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : _delete,
                style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Ödevi sil'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Ödevi düzenle' : 'Ödev ver')),
      body: FutureBuilder<_Loaded>(
        future: _load,
        builder: (context, snap) => AsyncBody<_Loaded>(
          snapshot: snap,
          onRetry: () => setState(() => _load = _fetch()),
          isEmpty: (d) => d.classes.isEmpty || (_editing && d.assignment == null),
          emptyMessage: _editing ? 'Ödev bulunamadı. Silinmiş olabilir.' : 'Ödev vermek için önce bir sınıf oluştur.',
          emptyIcon: Icons.assignment_late_outlined,
          builder: (context, d) => _formBody(d),
        ),
      ),
    );
  }
}
