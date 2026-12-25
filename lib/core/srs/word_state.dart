// Bir kelimenin TEK durumu: bilinen > kaydedilmis > yeni. VocabTV mobile/www/js/core/wordstate.js'in BIREBIR Dart karsiligi.
// Kaydet ve 'biliyorum' birbirini ezmesin diye ekranlar bunu buradan okur (VocabTV 2026-11-29 hata: kaydedilmis kelimeye 'biliyorum'
// deyince video satirinda hala renkli kaliyordu, 'Ogrendim' kartinda yine 'Biliyorum' dugmesi vardi; bilinen kelimeyi kaydedince hem
// Bildiklerim'de hem Tekrar'da oluyordu).
// KURAL: bilinen kelimenin karti askida ('Ogrendim', Kaydedilenler'de kalir); kaydetmek 'ogrenmek istiyorum' demektir, kelime bilinenlerden cikar.
// Saf Dart; Flutter import etmez. Kart = scheduler.dart Card (JSON gibi Map).

import 'dart:convert';

import '../text/lexicon.dart' show cefrLevels;
import 'scheduler.dart' show Card, jsRound, studyDayIso;

enum WordState {
  known,
  saved,
  newWord; // 'new' Dart'ta ayrilmis kelime

  /// VocabTV'deki metin: 'known' | 'saved' | 'new' (kayit / esitleme icin).
  String get key => this == newWord ? 'new' : name;
}

/// known: bilinen lemmalar, saved: kart lemmalari.
WordState wordState(String lemma, Set<String> known, Set<String> saved) {
  if (known.contains(lemma)) return WordState.known;
  return saved.contains(lemma) ? WordState.saved : WordState.newWord;
}

/// Altyazi / transkript / okuma kelimesinin sinifi: 'nw' renkli (ogrenilecek), 'tk sv' kaydedilmis, 'tk' bilinen ya da seviyesiz.
/// (VocabTV'de CSS sinifi; Flutter'da stil secimi icin ayni anahtarlar.)
String tokenClass(String level, String lemma, Set<String> known, Set<String> saved) {
  final st = wordState(lemma, known, saved);
  if (st == WordState.saved) return 'tk sv';
  return st == WordState.newWord && cefrLevels.contains(level) ? 'nw' : 'tk';
}

/// Kaydedilenler'deki kart penceresinin ikinci dugmesi: biliniyorsa 'Hala ogreniyorum' (unknow), degilse 'Biliyorum' (know).
String cardKnowAction(Card card, Set<String> known) =>
    card['suspended_reason'] == 'known' || known.contains(card['lemma']) ? 'unknow' : 'know';

class SavePlan {
  const SavePlan({required this.existing, required this.unknow, required this.revive});

  /// Ayni lemmali kart varsa o (yenisi acilmaz).
  final Card? existing;

  /// Kelime biliniyordu: bilinenlerden cikarilacak.
  final bool unknow;

  /// Kart var ama 'biliyorum' ile askida / kelime bilinen: yeniden kaydetmek onu Tekrar'a GERI getirir.
  final bool revive;

  @override
  bool operator ==(Object other) =>
      other is SavePlan && identical(other.existing, existing) && other.unknow == unknow && other.revive == revive;

  @override
  int get hashCode => Object.hash(identityHashCode(existing), unknow, revive);

  @override
  String toString() => 'SavePlan(existing: $existing, unknow: $unknow, revive: $revive)';
}

/// Kaydetme plani (VocabTV 2026-12-04 hata: eskiden var olan kart hic degismeden donuyordu; Hazirlan'da 'bilmiyorum' denen kelime
/// ne Tekrar'a ne Bugun listesine dusuyordu).
SavePlan planSave(List<Card> cards, Set<String> known, String lemma) {
  Card? existing;
  for (final c in cards) {
    if (c['lemma'] == lemma) {
      existing = c;
      break;
    }
  }
  final unknow = known.contains(lemma);
  return SavePlan(existing: existing, unknow: unknow, revive: existing != null && (unknow || existing['suspended_reason'] == 'known'));
}

/// Kartin tekrarina kac gun var (<= 0: vakti geldi), tarih bozuksa null. Saatsiz tarih ('2026-12-25') calisma gunleri (studyDayIso,
/// Tekrar kuyruguyla ayni gun) arasindaki takvim farkidir (VocabTV'de UTC gece yarisi sayilinca aksam yarinki kart 'due now' gorunuyordu).
/// JS new Date() serbest bicimleri de okur; burada sadece ISO 8601 ('YYYY-MM-DD', 'YYYY-MM-DD HH:MM:SS', 'T'li) okunur.
int? dueDays(Object? due, [DateTime? now]) {
  now ??= DateTime.now();
  final text = '$due';
  final whole = text.length == 10;
  if (whole) {
    // JS: 'YYYY-MM-DD' UTC gece yarisi; ikisi de UTC -> takvim gunu farki
    final d = _utcDay(text);
    final today = _utcDay(studyDayIso(now));
    if (d == null || today == null) return null;
    return jsRound((d.millisecondsSinceEpoch - today.millisecondsSinceEpoch) / 86400000);
  }
  final iso = text.replaceFirst(' ', 'T');
  final d = _validJsRange(iso) ? DateTime.tryParse(iso) : null;
  if (d == null) return null;
  return jsRound((d.millisecondsSinceEpoch - now.millisecondsSinceEpoch) / 86400000);
}

final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
final _isoParts = RegExp(r'^\d{4}-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2})(?::(\d{2}))?)?');

// V8 tarih okuyucusu: ay 1-12, gun 1-31 (31 Nisan gibi tasma 1 Mayis olur), saat 0-24 (24 sadece 24:00:00), dakika/saniye 0-59;
// disi NaN. Dart DateTime.parse hepsini tasirir -> ayni sinirlar elle.
bool _validJsRange(String s) {
  final m = _isoParts.firstMatch(s);
  if (m == null) return true; // ISO disi bicim: Dart'in kendi okuyucusuna birak
  int at(int i) => int.parse(m[i] ?? '0');
  if (at(1) < 1 || at(1) > 12 || at(2) < 1 || at(2) > 31) return false;
  if (at(4) > 59 || at(5) > 59) return false;
  return at(3) < 24 || (at(3) == 24 && at(4) == 0 && at(5) == 0);
}

DateTime? _utcDay(String s) {
  final m = _isoDate.firstMatch(s);
  if (m == null || !_validJsRange(s)) return null;
  // DateTime.utc JS gibi tasirir: '2026-02-30' -> 2 Mart
  return DateTime.utc(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
}

// JSON.stringify karsiligi (karsilastirma icin): JS'te 1 ile 1.0 ayni sayidir, Dart jsonEncode '1.0' yazar -> tamsayi degerli double int yazilir.
Object? _jsJson(Object? v) {
  if (v is double && v.isFinite && v == v.truncateToDouble()) return v.toInt();
  if (v is Map) return {for (final e in v.entries) '${e.key}': _jsJson(e.value)};
  if (v is List) return [for (final x in v) _jsJson(x)];
  return v;
}

String _stringify(Map<String, dynamic> m, String k) => m.containsKey(k) ? jsonEncode(_jsJson(m[k])) : '<yok>';

/// Tekrar cevabini geri al: su anki karttan SADECE cevabin degistirdigi alanlar eski haline doner; sonradan eklenen not / anlam / ceviri kalir.
/// JS'teki 'undefined' = anahtar yok (containsKey); null deger anahtar var demektir.
Card undoneCard(Card cur, Card before, Card? after) {
  final out = <String, dynamic>{...cur};
  if (after == null) return out;
  for (final k in {...before.keys, ...after.keys}) {
    if (_stringify(before, k) == _stringify(after, k)) continue;
    if (!before.containsKey(k)) {
      out.remove(k);
    } else {
      out[k] = before[k];
    }
  }
  return out;
}
