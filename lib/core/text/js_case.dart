// JS String.toLowerCase / toUpperCase ile ayni sonuc (SAF). Dart'in toLowerCase/toUpperCase'i sadece BIRE BIR harf eslemesi yapar;
// JS ise Unicode SpecialCasing kurallarini da uygular. Fark VocabTV ile ayni kelime anahtarini bozar:
//   JS 'İstanbul'.toLowerCase() = 'i̇stanbul' (i + U+0307), Dart = 'istanbul'
//   JS 'ΟΔΟΣ'.toLowerCase()     = 'οδος' (son harf ς), Dart = 'οδοσ'
//   JS 'ß'.toUpperCase()         = 'SS', Dart = 'ß'  (bu yuzden 'STRAßE' JS'te 'tamami buyuk' sayilmaz)
// Sadece ihtiyac olan kadari: kucuk harf (anahtar) ve 'tamami buyuk harf mi' sorusu.

final _cased = RegExp(r'[\p{Lu}\p{Ll}\p{Lt}]', unicode: true);
// Unicode 'case-ignorable' yaklasigi: birlesen isaretler, kesme isaretleri, nokta (Final_Sigma baglami bunlari atlar)
final _ignorable = RegExp(r"[\p{Mn}\p{Me}\p{Cf}\p{Lm}\p{Sk}'.:\u00B7\u2019]", unicode: true);

bool _casedAround(List<int> units, int at, int step) {
  for (var i = at + step; i >= 0 && i < units.length; i += step) {
    final ch = String.fromCharCode(units[i]);
    if (_ignorable.hasMatch(ch)) continue;
    return _cased.hasMatch(ch);
  }
  return false;
}

/// JS `s.toLowerCase()`.
String jsLower(String s) {
  if (!s.contains('\u0130') && !s.contains('\u03A3')) return s.toLowerCase();
  final units = s.codeUnits;
  final out = StringBuffer();
  var start = 0; // ozel olmayan parcalar topluca kucultulur (vekil ciftler bolunmesin)
  for (var i = 0; i < units.length; i++) {
    final u = units[i];
    if (u != 0x0130 && u != 0x03A3) continue;
    out.write(s.substring(start, i).toLowerCase());
    start = i + 1;
    if (u == 0x0130) {
      out.write('i\u0307'); // SpecialCasing: noktali buyuk I -> i + birlesen nokta
    } else {
      // Final_Sigma: oncesinde harf var, sonrasinda yok -> ς
      out.write(_casedAround(units, i, -1) && !_casedAround(units, i, 1) ? '\u03C2' : '\u03C3');
    }
  }
  out.write(s.substring(start).toLowerCase());
  return out.toString();
}

// Buyuk hali birden fazla harf olan karakterler (SpecialCasing.txt kosulsuz satirlari): JS'te s.toUpperCase() bunlari genisletir,
// yani bunlari iceren metin hicbir zaman kendi buyuk haline esit olmaz.
final _upperExpands = RegExp(
  '[\u00DF\u0149\u01F0\u0390\u03B0\u0587\u1E96-\u1E9A\u1F50\u1F52\u1F54\u1F56\u1F80-\u1FAF\u1FB2-\u1FB4\u1FB6\u1FB7\u1FBC'
  '\u1FC2-\u1FC4\u1FC6\u1FC7\u1FCC\u1FD2\u1FD3\u1FD6\u1FD7\u1FE2-\u1FE4\u1FE6\u1FE7\u1FF2-\u1FF4\u1FF6\u1FF7\u1FFC'
  '\uFB00-\uFB06\uFB13-\uFB17]',
);

/// JS `s === s.toUpperCase()`.
bool jsIsUpper(String s) => !_upperExpands.hasMatch(s) && s == s.toUpperCase();
