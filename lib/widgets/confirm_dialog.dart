import 'package:flutter/material.dart';

/// Geri alinamayan islemler (silme, siniftan cikarma) once bununla sorulur.
/// Dugmeler fiil ile: 'Sil' / 'Vazgeç' (docs/05 metin dili).
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = 'Sil',
    this.cancelLabel = 'Vazgeç',
    this.destructive = true,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;

  /// true ise onay dugmesi hata renginde: kullanici neyi sildigini fark etsin.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(cancelLabel)),
        TextButton(
          key: const Key('confirm-dialog-ok'),
          onPressed: () => Navigator.of(context).pop(true),
          style: destructive ? TextButton.styleFrom(foregroundColor: scheme.error) : null,
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}

/// Onaylanirsa true; vazgecilir ya da disari dokunulursa false.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Sil',
  String cancelLabel = 'Vazgeç',
  bool destructive = true,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => ConfirmDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
    ),
  );
  return ok ?? false;
}
