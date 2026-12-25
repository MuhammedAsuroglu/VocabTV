import 'package:flutter/material.dart';

import '../../models/admin_word.dart';

/// Lemma belge kimligi olur: bos ya da '/' icerirse Firestore yolu bozulur.
String? _validateLemma(String? v) {
  final s = v?.trim() ?? '';
  if (s.isEmpty) return 'Kelime gerekli.';
  if (s.contains('/') || s == '.' || s == '..') return 'Kelimede "/" olamaz.';
  return s.length > 60 ? 'En fazla 60 karakter.' : null;
}

String _normalize(String s) => s.trim().toLowerCase();

/// Kelime ekle/duzenle; [current] varsa lemma kilitli.
class AdminWordDialog extends StatefulWidget {
  const AdminWordDialog({super.key, this.current});
  final AdminWord? current;

  @override
  State<AdminWordDialog> createState() => _AdminWordDialogState();
}

class _AdminWordDialogState extends State<AdminWordDialog> {
  final _form = GlobalKey<FormState>();
  late final _lemma = TextEditingController(text: widget.current?.lemma);
  late final _pos = TextEditingController(text: widget.current?.pos);
  late String _level =
      AdminWord.levels.contains(widget.current?.level) ? widget.current!.level : AdminWord.levels.first;

  @override
  void dispose() {
    _lemma.dispose();
    _pos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _FormDialog(
      title: widget.current == null ? 'Kelime ekle' : 'Kelimeyi düzenle',
      formKey: _form,
      onSave: () => AdminWord(
        lemma: widget.current?.lemma ?? _normalize(_lemma.text),
        level: _level,
        pos: _pos.text.trim(),
      ),
      children: [
        TextFormField(
          key: const Key('word-lemma'),
          controller: _lemma,
          enabled: widget.current == null,
          decoration: const InputDecoration(labelText: 'Kelime (İngilizce)'),
          validator: _validateLemma,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: const Key('word-level'),
          initialValue: _level,
          decoration: const InputDecoration(labelText: 'Seviye'),
          items: [for (final l in AdminWord.levels) DropdownMenuItem(value: l, child: Text(l))],
          onChanged: (v) => _level = v ?? _level,
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('word-pos'),
          controller: _pos,
          decoration: const InputDecoration(labelText: 'Tür (isim, fiil...)'),
        ),
      ],
    );
  }
}

/// Turkce ceviri ekle/duzenle.
class AdminTranslationDialog extends StatefulWidget {
  const AdminTranslationDialog({super.key, this.current});
  final AdminTranslation? current;

  @override
  State<AdminTranslationDialog> createState() => _AdminTranslationDialogState();
}

class _AdminTranslationDialogState extends State<AdminTranslationDialog> {
  final _form = GlobalKey<FormState>();
  late final _lemma = TextEditingController(text: widget.current?.lemma);
  late final _text = TextEditingController(text: widget.current?.text);

  @override
  void dispose() {
    _lemma.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _FormDialog(
      title: widget.current == null ? 'Çeviri ekle' : 'Çeviriyi düzenle',
      formKey: _form,
      onSave: () => AdminTranslation(
        lemma: widget.current?.lemma ?? _normalize(_lemma.text),
        lang: widget.current?.lang ?? 'tr',
        text: _text.text.trim(),
      ),
      children: [
        TextFormField(
          key: const Key('translation-lemma'),
          controller: _lemma,
          enabled: widget.current == null,
          decoration: const InputDecoration(labelText: 'Kelime (İngilizce)'),
          validator: _validateLemma,
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('translation-text'),
          controller: _text,
          maxLength: AdminTranslation.maxTextLength,
          decoration: const InputDecoration(labelText: 'Türkçe karşılığı'),
          validator: (v) => (v?.trim() ?? '').isEmpty ? 'Çeviri gerekli.' : null,
        ),
      ],
    );
  }
}

class _FormDialog extends StatelessWidget {
  const _FormDialog({required this.title, required this.formKey, required this.children, required this.onSave});
  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final Object Function() onSave;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: children)),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        TextButton(
          onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(context, onSave());
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
