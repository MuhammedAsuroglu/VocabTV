import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/text/text_pipeline.dart';

// Altin ornekler VocabTV'den (mobile/tests/fixtures/text.json, Python ciktisindan uretilmis). Demo metni
// kullanicinin kendi yazdigi deniz feneri hikayesi; telifli altyazi degil.
final List<Map<String, dynamic>> _cases =
    (jsonDecode(File('test/fixtures/text.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();

String _srt(String line) => '1\n00:00:01,000 --> 00:00:02,000\n$line\n';

void main() {
  for (final c in _cases) {
    test('T-TEXT: Python/JS ile ayni cikti: ${c['name']}', () {
      final raw = c['raw'] as String?;
      final expected = (c['sentences'] as List).cast<String>();
      if (raw != null) {
        expect(splitSentences(cleanLines(raw)), expected);
        return;
      }
      final input = c['input'] as String;
      final timed = input.contains('-->');
      expect(timed ? srtToTranscript(input) : textToTranscript(input), c['transcript']);
      expect(toSentences(input).sentences, expected);
      final cues = [
        for (final m in (c['cues'] as List).cast<Map<String, dynamic>>())
          Cue((m['s'] as num).toDouble(), (m['e'] as num).toDouble(), m['t'] as String),
      ];
      expect(parseCues(input), cues);
    });
  }

  test('T-TEXT-5: gecersiz sayisal HTML varligi U+FFFD olur, dosya yine islenir', () {
    expect(toSentences(_srt('Hello &#99999999; world.')).sentences, ['Hello \uFFFD world.']);
    expect(toSentences(_srt('A &#xD800; b and &#0; c.')).sentences, ['A \uFFFD b and \uFFFD c.']);
    expect(toSentences(_srt('Caf&#233; &#x1F600; time.')).sentences, ['Café 😀 time.']);
    expect(toSentences(_srt('Big &#999999999999999999999999; number.')).sentences, ['Big \uFFFD number.']);
  });

  test('T-TEXT-6: 220 karakteri asan cumle kelime sinirinda bolunur', () {
    final long = List.filled(60, 'word').join(' '); // 299 karakter, nokta yok
    final parts = splitSentences([long]);
    expect(parts.length, 2);
    expect(parts.every((p) => p.length <= maxSentenceChars), isTrue);
    expect(parts.join(' '), long);
  });

  test('ornek/deniz_feneri.srt: sarki ve ses aciklamalari atilir, cumleler cikar', () {
    final r = toSentences(File('ornek/deniz_feneri.srt').readAsStringSync());
    expect(r.timed, isTrue);
    expect(r.cues.length, 7); // muzik satiri atildi
    expect(r.sentences.first, 'Did you hear that?');
    expect(r.sentences, contains('Then explain why the lamp is glowing .'));
    expect(r.sentences.any((s) => s.contains('wind howling') || s.contains('la la')), isFalse);
    expect(r.sentences.length, 12);
    expect(r.sentences.last, "I'll check the fuse box in the cellar.");
  });

  test('zamansiz metin icin cue yok, timed false', () {
    final r = toSentences('One sentence. Two sentences!');
    expect(r.timed, isFalse);
    expect(r.cues, isEmpty);
    expect(r.sentences, ['One sentence.', 'Two sentences!']);
  });

  test('esit baslangicli satirlar dosyadaki sirayi korur', () {
    const srt = '1\n00:00:05,000 --> 00:00:06,000\nFirst line.\n\n2\n00:00:05,000 --> 00:00:07,000\nSecond line.\n\n'
        '3\n00:00:01,000 --> 00:00:02,000\nEarlier line.\n';
    expect(parseCues(srt).map((c) => c.text), ['Earlier line.', 'First line.', 'Second line.']);
  });
}
