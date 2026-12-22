import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/form_shell.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final ok = await context.read<AuthProvider>().sendPasswordReset(_email.text);
    if (mounted && ok) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return FormShell(
      title: 'Şifremi unuttum',
      showBack: true,
      subtitle: 'Hesabının e-posta adresini yaz, şifre sıfırlama bağlantısı gönderelim.',
      children: [
        if (_sent)
          // Kayitli olsun olmasin ayni mesaj: hesap varligi sizdirilmaz (docs/06).
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Bu adrese kayıtlı bir hesap varsa sıfırlama bağlantısı gönderildi. Gelen kutunu kontrol et.'),
            ),
          )
        else
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'E-posta', prefixIcon: Icon(Icons.mail_outline)),
                  keyboardType: TextInputType.emailAddress,
                  validator: validateEmail,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 16),
                if (auth.errorMessage != null) ...[ErrorBox(auth.errorMessage!), const SizedBox(height: 12)],
                BusyButton(label: 'Bağlantı gönder', busy: auth.busy, onPressed: _submit),
              ],
            ),
          ),
      ],
    );
  }
}
