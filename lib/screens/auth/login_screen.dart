import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../router/app_router.dart';
import '../../widgets/form_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    // Basariliysa gecisi yonlendirici yapar (status signedIn olunca rol ana sayfasi).
    context.read<AuthProvider>().signIn(_email.text, _password.text);
  }

  void _goTo(String path) {
    context.read<AuthProvider>().clearError();
    context.push(path);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return FormShell(
      title: 'Giriş yap',
      subtitle: 'Dizilerle kelime öğrenmeye devam et.',
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('login-email'),
                controller: _email,
                decoration: const InputDecoration(labelText: 'E-posta', prefixIcon: Icon(Icons.mail_outline)),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: validateEmail,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('login-password'),
                controller: _password,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Şifre',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Şifreyi göster' : 'Şifreyi gizle',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: validateLoginPassword,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () => _goTo(Routes.forgotPassword), child: const Text('Şifremi unuttum')),
              ),
              if (auth.errorMessage != null) ...[ErrorBox(auth.errorMessage!), const SizedBox(height: 12)],
              BusyButton(label: 'Giriş yap', busy: auth.busy, onPressed: _submit),
              const SizedBox(height: 12),
              TextButton(onPressed: () => _goTo(Routes.register), child: const Text('Hesabın yok mu? Kayıt ol')),
            ],
          ),
        ),
      ],
    );
  }
}
