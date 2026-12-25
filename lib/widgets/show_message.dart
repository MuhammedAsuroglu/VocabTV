import 'package:flutter/material.dart';

import '../services/error_messages.dart';

/// Kisa bilgi mesaji (SnackBar). Kaydet/sil gibi eylemlerin sonucunu bildirmek icin; ekranlar kendi
/// SnackBar'ini kurmaz ki gorunum ve sure her yerde ayni olsun.
void showMessage(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final scheme = Theme.of(context).colorScheme;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? scheme.error : null,
      behavior: SnackBarBehavior.floating,
    ));
}

/// Yakalanan hatayi Turkce mesaja cevirip gosterir; ham hata metni gosterilmez.
/// Kullanim: try { await repo.save(...); } catch (e) { if (context.mounted) showError(context, e); }
void showError(BuildContext context, Object error) => showMessage(context, userMessageFor(error), error: true);
