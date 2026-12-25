import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/user_settings.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/user_settings_repository.dart';
import '../../router/paths.dart';
import '../../services/app_services.dart';
import '../../widgets/form_shell.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';

/// Ekran 29: gunluk hedef ve tema. Tema burada yalnizca KAYDEDILIR; uygulamaya uygulanmasi app.dart'ta.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final UserSettingsRepository _repo = UserSettingsRepository(context.read<AppServices>().db);
  late final String? _uid = context.read<AuthProvider>().user?.uid;
  Future<UserSettings>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _future = _uid == null ? null : _repo.get(_uid);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: FutureBuilder<UserSettings>(
        future: _future,
        builder: (context, snap) => AsyncBody<UserSettings>(
          snapshot: snap,
          onRetry: () => setState(_load),
          builder: (context, settings) => PageBody(
            scrollable: true,
            child: _SettingsForm(uid: _uid!, initial: settings, repo: _repo),
          ),
        ),
      ),
    );
  }
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({required this.uid, required this.initial, required this.repo});
  final String uid;
  final UserSettings initial;
  final UserSettingsRepository repo;

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  final _form = GlobalKey<FormState>();
  late final _goal = TextEditingController(text: '${widget.initial.dailyGoal}');
  late String _theme = widget.initial.theme;
  bool _busy = false;

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  String? _validateGoal(String? value) {
    final v = int.tryParse(value ?? '');
    return v == null || v < UserSettings.minDailyGoal || v > UserSettings.maxDailyGoal
        ? '${UserSettings.minDailyGoal}-${UserSettings.maxDailyGoal} arası bir sayı gir.'
        : null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      // copyWith: ekranda olmayan reminderHour silinmesin (tam dokuman yaziliyor).
      await widget.repo.save(widget.uid, widget.initial.copyWith(dailyGoal: int.parse(_goal.text), theme: _theme));
      if (mounted) showMessage(context, 'Ayarlar kaydedildi.');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSave = context.watch<PermissionProvider>().can(Collections.userSettings, Op.update);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('settings-goal'),
            controller: _goal,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Günlük hedef (kart)', helperText: '5 ile 200 arası'),
            validator: _validateGoal,
          ),
          const SizedBox(height: 16),
          Text('Tema', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'system', label: Text('Sistem')),
              ButtonSegment(value: 'light', label: Text('Açık')),
              ButtonSegment(value: 'dark', label: Text('Koyu')),
            ],
            selected: {_theme},
            onSelectionChanged: (s) => setState(() => _theme = s.first),
          ),
          const SizedBox(height: 24),
          if (canSave) BusyButton(label: 'Kaydet', busy: _busy, onPressed: _save),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.push(Routes.about),
            icon: const Icon(Icons.info_outline),
            label: const Text('Hakkında ve kaynaklar'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.read<AuthProvider>().signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Oturumu kapat'),
          ),
        ],
      ),
    );
  }
}
