import 'package:flutter/material.dart';

import '../../widgets/page_body.dart';

/// Hakkinda ve kaynaklar. Atif ZORUNLU (assets/data/KAYNAKLAR.md: CEFR-J atif sarti, CC BY-SA): bu ekrani kaldirma.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _sources = [
    (
      'A1–B2 kelime seviyeleri',
      'CEFR-J Wordlist. Yukio Tono, Tono Laboratory, Tokyo University of Foreign Studies (cefr-j.org).',
    ),
    ('C1–C2 kelime seviyeleri', 'Octanove Vocabulary Profile, Octanove Labs. CC BY-SA 4.0.'),
    ('Tahmini seviyeler', 'FrequencyWords, Hermit Dave; OpenSubtitles 2018 / OPUS verisinden. CC BY-SA 4.0.'),
    ('Türkçe anlamlar', 'Vikisözlük (en.wiktionary.org), Wiktextract / kaikki.org ile. CC BY-SA 4.0.'),
    ('Kelimelerin yalın hâli', 'spaCy. MIT lisansı.'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Hakkında')),
      body: PageBody(
        scrollable: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('VocabTV', style: t.headlineSmall),
            const SizedBox(height: 8),
            const Text(
              'Altyazılardan kelime çıkarır, seviyesine göre ayırır ve aralıklı tekrarla öğretir. '
              'Altyazı metni telefondan çıkmaz; buluta yalnızca kelime listesi ve ilerleme yazılır.',
            ),
            const SizedBox(height: 24),
            Text('Kaynaklar', style: t.titleMedium),
            const SizedBox(height: 8),
            for (final (title, text) in _sources)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleSmall),
                    Text(text),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => showLicensePage(context: context, applicationName: 'VocabTV'),
              child: const Text('Yazılım lisansları'),
            ),
          ],
        ),
      ),
    );
  }
}
