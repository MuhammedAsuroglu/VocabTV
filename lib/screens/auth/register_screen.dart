import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/roles.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/form_shell.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();
  AppRole _role = AppRole.student;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _password2]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    context.read<AuthProvider>().register(
          email: _email.text,
          password: _password.text,
          displayName: _name.text,
          role: _role,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return FormShell(
      title: 'Kayıt ol',
      showBack: true,
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Hesap türü', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              // Ogretmen/yonetici rolu burada yok: onlari yalnizca yonetici verir (docs/06).
              SegmentedButton<AppRole>(
                segments: [
                  for (final r in AppRole.values.where((r) => r.selfRegisterable))
                    ButtonSegment(value: r, label: Text(r == AppRole.student ? 'Öğrenci' : 'Veli')),
                ],
                selected: {_role},
                onSelectionChanged: (s) => setState(() => _role = s.first),
              ),
              const SizedBox(height: 4),
              Text(
                _role == AppRole.student
                    ? 'Bölüm ekler, kelime çalışırsın.'
                    : 'Öğrencinin verdiği kodla ilerlemesini görürsün.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('register-name'),
                controller: _name,
                decoration: const InputDecoration(labelText: 'Ad soyad', prefixIcon: Icon(Icons.person_outline)),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: validateDisplayName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('register-email'),
                controller: _email,
                decoration: const InputDecoration(labelText: 'E-posta', prefixIcon: Icon(Icons.mail_outline)),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: validateEmail,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('register-password'),
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Şifre',
                  helperText: 'En az 8 karakter, harf ve rakam',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                textInputAction: TextInputAction.next,
                validator: validatePassword,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('register-password2'),
                controller: _password2,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Şifre (tekrar)', prefixIcon: Icon(Icons.lock_outline)),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: (v) => v == _password.text ? null : 'Şifreler aynı değil.',
              ),
              const SizedBox(height: 16),
              if (auth.errorMessage != null) ...[ErrorBox(auth.errorMessage!), const SizedBox(height: 12)],
              BusyButton(label: 'Kayıt ol', busy: auth.busy, onPressed: _submit),
            ],
          ),
        ),
      ],
    );
  }
}
