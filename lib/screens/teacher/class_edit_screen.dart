import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/school_class.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/class_repository.dart';
import '../../router/routes_teacher.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/form_shell.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';

/// Ekran 16: Sinif olustur / duzenle / sil. [classId] null ise yeni sinif.
class ClassEditScreen extends StatefulWidget {
  const ClassEditScreen({super.key, this.classId});
  final String? classId;

  @override
  State<ClassEditScreen> createState() => _ClassEditScreenState();
}

class _ClassEditScreenState extends State<ClassEditScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final ClassRepository _repo = ClassRepository(context.read<AppServices>().db);
  // Kayit (record) icinde: AsyncBody null veriyi 'yukleniyor' sanar, bulunamayan sinif bos durum olsun.
  Future<({SchoolClass? value})>? _load;
  bool _busy = false;

  bool get _editing => widget.classId != null && widget.classId!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_editing) _load = _fetch();
  }

  Future<({SchoolClass? value})> _fetch() async {
    final c = await _repo.get(widget.classId!);
    if (c != null) _name.text = c.name;
    return (value: c);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String get _uid => context.read<AuthProvider>().user?.uid ?? '';

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      if (_editing) {
        await _repo.rename(widget.classId!, _name.text);
        if (!mounted) return;
        showMessage(context, 'Sınıf adı kaydedildi.');
        context.pop();
      } else {
        final r = await _repo.create(name: _name.text, teacherId: _uid);
        if (!mounted) return;
        showMessage(
          context,
          r.code == null
              ? 'Sınıf oluşturuldu. Katılma kodunu sınıf sayfasından oluştur.'
              : 'Sınıf oluşturuldu. Katılma kodu: ${r.code}',
        );
        context.pushReplacement(TeacherPaths.classDetail(r.classId));
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Sınıfı sil',
      message: 'Sınıf, öğrenci üyelikleri, ödevleri ve katılma kodları silinecek. Bu işlem geri alınamaz.',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repo.delete(classId: widget.classId!, teacherId: _uid);
      if (!mounted) return;
      showMessage(context, 'Sınıf silindi.');
      context.go(TeacherPaths.classes);
    } catch (e) {
      if (mounted) showError(context, e);
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _formBody() {
    final perms = context.watch<PermissionProvider>();
    final canSave = perms.can(Collections.classes, _editing ? Op.update : Op.create);
    final canDelete = _editing && perms.can(Collections.classes, Op.delete);
    return PageBody(
      scrollable: true,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('class-name'),
              controller: _name,
              decoration: const InputDecoration(labelText: 'Sınıf adı', hintText: 'Örnek: 9-A İngilizce'),
              maxLength: SchoolClass.maxNameLength,
              textInputAction: TextInputAction.done,
              validator: SchoolClass.validateName,
              onFieldSubmitted: (_) => canSave ? _save() : null,
            ),
            if (!_editing) ...[
              const SizedBox(height: 4),
              const Text('Kaydedince 6 karakterlik bir katılma kodu üretilir; öğrencilerin bu kodla katılır.'),
            ],
            const SizedBox(height: 16),
            if (canSave) BusyButton(label: _editing ? 'Kaydet' : 'Sınıfı oluştur', busy: _busy, onPressed: _save),
            if (canDelete) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('class-delete'),
                onPressed: _busy ? null : _delete,
                style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Sınıfı sil'),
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
      appBar: AppBar(title: Text(_editing ? 'Sınıfı düzenle' : 'Yeni sınıf')),
      body: !_editing
          ? _formBody()
          : FutureBuilder<({SchoolClass? value})>(
              future: _load,
              builder: (context, snap) => AsyncBody<({SchoolClass? value})>(
                snapshot: snap,
                onRetry: () => setState(() => _load = _fetch()),
                isEmpty: (r) => r.value == null,
                emptyMessage: 'Sınıf bulunamadı. Silinmiş olabilir.',
                emptyIcon: Icons.search_off,
                builder: (context, _) => _formBody(),
              ),
            ),
    );
  }
}
