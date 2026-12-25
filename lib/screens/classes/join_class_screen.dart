import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/invite_code.dart';
import '../../providers/auth_provider.dart';
import '../../providers/join_class_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/invite_code_repository.dart';
import '../../router/routes_student.dart';
import '../../services/app_services.dart';
import '../../widgets/form_shell.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';

/// Ekran 13: Sinifa katil. Kod yaz -> sinif adini gor -> Katil.
class JoinClassScreen extends StatelessWidget {
  const JoinClassScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().user;
    return ChangeNotifierProvider(
      create: (ctx) => JoinClassProvider(
        InviteCodeRepository(ctx.read<AppServices>().db),
        studentId: user?.uid ?? '',
        studentName: user?.displayName ?? '',
      ),
      child: Scaffold(
        appBar: AppBar(title: const Text('Sınıfa katıl')),
        body: const _JoinBody(),
      ),
    );
  }
}

class _JoinBody extends StatefulWidget {
  const _JoinBody();

  @override
  State<_JoinBody> createState() => _JoinBodyState();
}

class _JoinBodyState extends State<_JoinBody> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join(JoinClassProvider p) async {
    await p.join();
    if (!mounted || !p.joined) return;
    showMessage(context, '"${p.preview?.label ?? ''}" sınıfına katıldın.');
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(StudentPaths.assignments);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<JoinClassProvider>();
    final canJoin = context.watch<PermissionProvider>().can(Collections.classMembers, Op.create);
    final preview = p.preview;
    return PageBody(
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Öğretmeninin verdiği 6 karakterlik kodu yaz.'),
          const SizedBox(height: 16),
          TextField(
            key: const Key('join-code'),
            controller: _code,
            enabled: preview == null && !p.busy,
            maxLength: InviteCode.length + 2, // bosluk/tire ile yazilabilsin; normalize temizler
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            style: const TextStyle(fontSize: 24, letterSpacing: 4, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(labelText: 'Katılma kodu', hintText: 'ABC234', counterText: ''),
            onSubmitted: (v) => canJoin ? p.lookup(v) : null,
          ),
          const SizedBox(height: 16),
          if (p.error != null) ...[ErrorBox(p.error!), const SizedBox(height: 16)],
          if (!canJoin)
            const ErrorBox('Hesabının sınıfa katılma izni yok.')
          else if (preview == null)
            BusyButton(label: 'Kodu kontrol et', busy: p.busy, onPressed: () => p.lookup(_code.text))
          else ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: Text(preview.label),
                subtitle: const Text('Bu sınıfa katılacaksın.'),
              ),
            ),
            const SizedBox(height: 16),
            BusyButton(label: 'Katıl', busy: p.busy, onPressed: () => _join(p)),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: p.busy ? null : p.reset, child: const Text('Başka kod yaz')),
          ],
        ],
      ),
    );
  }
}
