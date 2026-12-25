import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../core/roles.dart';
import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/user_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/form_shell.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';
import 'observer_code_section.dart';

/// Ekran 28: ad ve (ogrencide) seviye duzenleme; ogrenci icin veli kodu ve bagli veliler.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final UserRepository _repo = UserRepository(context.read<AppServices>().db);
  late final String? _uid = context.read<AuthProvider>().user?.uid;
  Stream<AppUser?>? _stream;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _stream = _uid == null ? const Stream.empty() : _repo.watch(_uid);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: StreamBuilder<AppUser?>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.active && snap.data == null) {
            return const EmptyView(message: 'Profil bulunamadı.');
          }
          return AsyncBody<AppUser?>(
            snapshot: snap,
            onRetry: () => setState(_load),
            builder: (context, user) => PageBody(
              scrollable: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProfileForm(key: ValueKey(user!.uid), user: user, repo: _repo),
                  if (user.role == AppRole.student) ...[
                    const SizedBox(height: 24),
                    ObserverCodeSection(student: user),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({super.key, required this.user, required this.repo});
  final AppUser user;
  final UserRepository repo;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  static const _levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.displayName);
  late String? _level = _levels.contains(widget.user.level) ? widget.user.level : null;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    setState(() => _busy = true);
    try {
      await widget.repo.updateOwnProfile(widget.user.uid, displayName: _name.text, level: _level);
      await auth.refreshProfile();
      if (mounted) showMessage(context, 'Profil kaydedildi.');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final perms = context.watch<PermissionProvider>();
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(user.email, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: Chip(label: Text(user.role.label))),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('profile-name'),
            controller: _name,
            decoration: const InputDecoration(labelText: 'Ad soyad'),
            validator: validateDisplayName,
          ),
          if (user.role == AppRole.student) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('profile-level'),
              initialValue: _level,
              decoration: const InputDecoration(labelText: 'Seviyem'),
              hint: const Text('Seçilmedi'),
              items: [for (final l in _levels) DropdownMenuItem(value: l, child: Text(l))],
              onChanged: (v) => _level = v,
            ),
          ],
          const SizedBox(height: 16),
          if (perms.can(Collections.users, Op.update)) BusyButton(label: 'Kaydet', busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
