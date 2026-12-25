import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/observer_link_repository.dart';
import '../../router/routes_observer.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/form_shell.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';

/// Ekran 21: ogrencinin verdigi 6 haneli kodla baglanma.
class ObserverLinkScreen extends StatefulWidget {
  const ObserverLinkScreen({super.key});

  @override
  State<ObserverLinkScreen> createState() => _ObserverLinkScreenState();
}

class _ObserverLinkScreenState extends State<ObserverLinkScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  late final ObserverLinkRepository _repo = ObserverLinkRepository(context.read<AppServices>().db);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final uid = context.read<AuthProvider>().user!.uid;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final invite = await _repo.findInvite(_code.text);
      if (!mounted) return;
      if (invite == null) {
        setState(() => _error = 'Bu kodla veli bağlantısı bulunamadı. Kodu kontrol edip tekrar dene.');
        return;
      }
      if (await _repo.findLink(uid, invite.studentId) != null) {
        if (mounted) setState(() => _error = '${invite.label} zaten bağlı.');
        return;
      }
      if (!mounted) return;
      // Onay penceresi beklerken arkada gosterge donmesin (pencere zaten cift dokunmayi engelliyor).
      setState(() => _busy = false);
      final ok = await showConfirmDialog(
        context,
        title: 'Öğrenci bağlansın mı?',
        message: '${invite.label} adlı öğrencinin ilerlemesini görebileceksin.',
        confirmLabel: 'Bağlan',
        destructive: false,
      );
      if (!ok || !mounted) return;
      setState(() => _busy = true);
      await _repo.link(observerId: uid, invite: invite);
      if (!mounted) return;
      showMessage(context, '${invite.label} bağlandı.');
      context.canPop() ? context.pop() : context.go(ObserverPaths.home);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canLink = context.watch<PermissionProvider>().can(Collections.observerLinks, Op.create);
    return Scaffold(
      appBar: AppBar(title: const Text('Öğrenci bağla')),
      body: PageBody(
        scrollable: true,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Öğrenci, Profil sayfasındaki "Veli kodu oluştur" düğmesiyle kod alır.'),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('observer-code'),
                controller: _code,
                maxLength: ObserverLinkRepository.codeLength,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Veli kodu'),
                onFieldSubmitted: (_) => _submit(),
                validator: (v) =>
                    (v?.trim().length ?? 0) == ObserverLinkRepository.codeLength ? null : 'Kod 6 karakterli olmalı.',
              ),
              if (_error != null) ...[ErrorBox(_error!), const SizedBox(height: 12)],
              if (canLink) BusyButton(label: 'Bağlan', busy: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
