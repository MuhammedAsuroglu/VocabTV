// Altyazi / metin -> temiz cumleler. VocabTV mobile/www/js/core/text.js'in BIREBIR Dart karsiligi
// (o da masaustu srt_import.py + clean_transcript.py'nin karsiligi): ayni girdi uc surumde de ayni cumleleri versin.
// Altin ornekler: test/fixtures/text.json. Saf Dart; Flutter/Firebase import etmez. Hicbir seyi aga gondermez.

/// Zamanli altyazi satiri (saniye).
class Cue {
  const Cue(this.start, this.end, this.text);
  final double start;
  final double end;
  final String text;

  @override
  bool operator ==(Object other) => other is Cue && other.start == start && other.end == end && other.text == text;

  @override
  int get hashCode => Object.hash(start, end, text);

  @override
  String toString() => 'Cue($start, $end, $text)';
}

class TextResult {
  const TextResult(this.sentences, this.cues, this.timed);
  final List<String> sentences;
  final List<Cue> cues;
  final bool timed;
}

final _tags = RegExp(r'<[^>]+>|\{\\[^}]*\}'); // TAGS
final _bracket = RegExp(r'\[[^\]]*\]'); // BRACKET
final _parenCue = RegExp(r'\(\s*([^()]*?)\s*\)'); // PAREN_CUE
final _adLine = RegExp( // AD_LINE
  r'opensubtitles|subtitles? (by|from)|synced (by|and)|addic7ed|podnapisi|www\.|https?://|\.com\b|translated by|resync|advertise|become a vip',
  caseSensitive: false,
);
final _sentenceEnd = RegExp('[.!?\u2026]["\'\u201d\u2019)\\]]*\$'); // SENTENCE_END
final _timestamp = RegExp(r'\d{1,2}:\d{2}[:.,]?\d*\s*-->\s*\d{1,2}:\d{2}'); // TIMESTAMP
final _time = RegExp(r'(?:(\d{1,2}):)?(\d{1,2}):(\d{2})(?:[.,](\d{1,3}))?'); // TIME
final _ws = RegExp(r'\s+');
final _entity = RegExp(r'&(#\d+|#x[0-9a-f]+|amp|lt|gt|quot|apos|nbsp);', caseSensitive: false);
final _speakerDash = RegExp('^[-\u2013\u2014]');
final _leadingDashes = RegExp('^[-\u2013\u2014 ]+');

List<String> _words(String s) => s.split(_ws).where((w) => w.isNotEmpty).toList();
String _squash(String s) => _words(s).join(' ');

// Python html.unescape ile ayni: '&nbsp;' bosluk degil U+00A0 olur.
const _named = {'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'", 'nbsp': '\u00a0'};

// Gecersiz sayisal varlik (0, vekil cift yarisi, 0x10FFFF ustu, tasan sayi) -> U+FFFD: bozuk ya da kasitli bir altyazi
// ('&#99999999;') butun dosyanin eklenmesini engellemesin (VocabTV'de bu yuzden RangeError cikmisti).
String _codePoint(int? n) {
  if (n == null || n == 0 || (n >= 0xD800 && n <= 0xDFFF) || n > 0x10FFFF) return '\uFFFD';
  return String.fromCharCode(n);
}

String _unescapeHtml(String s) {
  return s.replaceAllMapped(_entity, (m) {
    final c = m[1]!.toLowerCase();
    if (c.startsWith('#')) {
      return c.length > 1 && c[1] == 'x' ? _codePoint(int.tryParse(c.substring(2), radix: 16)) : _codePoint(int.tryParse(c.substring(1)));
    }
    return _named[c]!;
  });
}

String _cleanCueLine(String line) {
  if (line.contains('\u266a') || line.contains('\u266b')) return ''; // muzik notasi: sarki sozu
  var out = _unescapeHtml(line.replaceAll(_tags, ''));
  out = out.replaceAll(_bracket, ' ');
  // Kisa parantez ici ses aciklamasi ('(whispering)') silinir, uzun parantez konusmadir, kalir.
  out = out.replaceAllMapped(_parenCue, (m) => _words(m[1]!).length <= 3 ? ' ' : m[0]!);
  return _squash(out);
}

class _CueBlock {
  const _CueBlock(this.stamp, this.body);
  final String stamp;
  final List<String> body;
}

Iterable<_CueBlock> _cueBlocks(String text) sync* {
  final normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').replaceFirst(RegExp('^\uFEFF'), '');
  for (final block in normalized.split(RegExp(r'\n\s*\n'))) {
    final lines = block.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty || RegExp('^(WEBVTT|NOTE|STYLE)').hasMatch(lines.first.trim().toUpperCase())) continue;
    final at = lines.indexWhere(_timestamp.hasMatch);
    if (at < 0) continue;
    yield _CueBlock(lines[at], lines.sublist(at + 1));
  }
}

bool isTimed(String text) => text.contains('-->');

/// .srt/.vtt -> ham transkript bloklari (srt_import.srt_to_transcript).
String srtToTranscript(String text) {
  final blocks = <String>[];
  var current = <String>[];
  String? previous;
  void flush() {
    if (current.isNotEmpty) {
      blocks.add(current.join(' '));
      current = [];
    }
  }

  for (final cue in _cueBlocks(text)) {
    final body = cue.body.map(_cleanCueLine).where((l) => l.isNotEmpty).toList();
    if (body.isEmpty || body.any(_adLine.hasMatch)) continue;
    final key = body.join('\n');
    if (key == previous) continue; // ayni cue art arda tekrarlanmis
    previous = key;
    for (final line in body) {
      if (_speakerDash.hasMatch(line)) flush(); // "- Hello." yeni konusmaci
      current.add(line);
      if (_sentenceEnd.hasMatch(line)) flush();
    }
  }
  flush();
  return '${blocks.join('\n\n')}\n';
}

double _seconds(RegExpMatch m) {
  final h = int.parse(m[1] ?? '0');
  final min = int.parse(m[2]!);
  final s = int.parse(m[3]!);
  final ms = int.parse((m[4] ?? '0').padRight(3, '0'));
  return h * 3600 + min * 60 + s + ms / 1000;
}

double _round2(double x) => (x * 100).round() / 100;

/// Zamanli satirlar (srt_import.parse_cues), baslangica gore sirali.
List<Cue> parseCues(String text) {
  final cues = <Cue>[];
  for (final cue in _cueBlocks(text)) {
    final parts = cue.stamp.split('-->');
    final start = _time.firstMatch(parts[0]);
    final end = parts.length > 1 ? _time.firstMatch(parts[1]) : null;
    if (start == null || end == null) continue;
    final body = cue.body
        .map(_cleanCueLine)
        .where((l) => l.isNotEmpty)
        .map((l) => l.replaceFirst(_leadingDashes, '').trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (body.isEmpty || body.any(_adLine.hasMatch)) continue;
    cues.add(Cue(_round2(_seconds(start)), _round2(_seconds(end)), body.join(' ')));
  }
  // JS Array.sort kararli; Dart List.sort degil. Esit baslangiclarda dosyadaki sira korunsun diye indeksle siralanir.
  final indexed = cues.asMap().entries.toList()
    ..sort((a, b) {
      final c = a.value.start.compareTo(b.value.start);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  return [for (final e in indexed) e.value];
}

/// Duz metin (makale, ders notu): paragraf + cumle bloklari (srt_import.text_to_transcript).
String textToTranscript(String text) {
  final blocks = <String>[];
  for (final paragraph in text.replaceAll('\r', '').split(RegExp(r'\n\s*\n'))) {
    final flat = _squash(paragraph);
    if (flat.isEmpty) continue;
    blocks.addAll(flat.split(RegExp('(?<=[.!?\u2026])\\s+(?=["\'A-Z0-9])')).map((s) => s.trim()).where((s) => s.isNotEmpty));
  }
  return '${blocks.join('\n\n')}\n';
}

// ---- clean_transcript.py ----
final _speakerTag = RegExp(r"^[A-Z][A-Z .'\-]*:$"); // SPEAKER_TAG ("MARA:")
final _parenNote = RegExp(r'\(([^()]*)\)'); // PAREN_NOTE
final _inlineSpeaker = RegExp(r"^[A-Z][A-Z .'\-]{1,30}:\s+"); // INLINE_SPEAKER ("MARA: Hello")
const maxSentenceChars = 220; // MAX_SENTENCE_CHARS

List<String> cleanLines(String raw) {
  final blocks = <String>[];
  var current = <String>[];
  for (var line in raw.split('\n')) {
    line = line.trim();
    if (line.isEmpty) {
      if (current.isNotEmpty) {
        blocks.add(current.join(' '));
        current = [];
      }
      continue;
    }
    if (_speakerTag.hasMatch(line)) continue;
    line = line.replaceAll(_bracket, '');
    line = line.replaceAllMapped(_parenNote, (m) => _words(m[1]!).length <= 5 ? '' : m[0]!);
    line = _squash(line)
        .replaceAll('\u266a', '')
        .replaceFirst(RegExp(r'^-\s*'), '')
        .replaceFirst(_inlineSpeaker, '')
        .trim();
    if (line.isNotEmpty) current.add(line);
  }
  if (current.isNotEmpty) blocks.add(current.join(' '));
  return blocks;
}

List<String> _splitOversized(String text) {
  if (text.length <= maxSentenceChars) return [text];
  final chunks = <String>[];
  var current = '';
  for (final word in text.split(' ')) {
    final candidate = '$current $word'.trim();
    if (current.isNotEmpty && candidate.length > maxSentenceChars) {
      chunks.add(current);
      current = word;
    } else {
      current = candidate;
    }
  }
  if (current.isNotEmpty) chunks.add(current);
  return chunks;
}

List<String> splitSentences(List<String> blocks) {
  final out = <String>[];
  for (final block in blocks) {
    for (final part in block.split(RegExp(r'(?<=[.!?])\s+'))) {
      final p = part.trim();
      if (p.isNotEmpty) out.addAll(_splitOversized(p));
    }
  }
  return out;
}

/// Kullanicinin dosyasi/metni -> cumleler (+ zamanliysa satirlar).
TextResult toSentences(String text) {
  final timed = isTimed(text);
  final transcript = timed ? srtToTranscript(text) : textToTranscript(text);
  return TextResult(splitSentences(cleanLines(transcript)), timed ? parseCues(text) : const [], timed);
}
