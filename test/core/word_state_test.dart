import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/srs/scheduler.dart' show studyDayIso;
import 'package:vocabtv_flutter/core/srs/word_state.dart';

// VocabTV mobile/tests/wordstate.test.js'in birebir karsiligi + dueDays / undoneCard ornekleri.
// Kaydet ile 'biliyorum' birbirini ezmesin (VocabTV 2026-11-29 hata).
void main() {
  test('T-WS-1: bilinen kaydedilmisten ustun', () {
    expect(wordState('bake', {'bake'}, {'bake'}), WordState.known);
    expect(wordState('bake', {}, {'bake'}), WordState.saved);
    expect(wordState('bake', {}, {}), WordState.newWord);
    expect(WordState.newWord.key, 'new');
  });

  test('T-WS-2: kaydedilip sonra bilinen kelime artik kaydedilmis gorunmez', () {
    expect(tokenClass('B1', 'bake', {'bake'}, {'bake'}), 'tk');
    expect(tokenClass('B1', 'bake', {}, {'bake'}), 'tk sv');
    expect(tokenClass('B1', 'bake', {}, {}), 'nw');
    expect(tokenClass('A0', 'the', {}, {}), 'tk');
  });

  test("T-WS-3: ogrenilmis kart 'Hala ogreniyorum' sunar", () {
    expect(cardKnowAction({'lemma': 'bake', 'suspended': true, 'suspended_reason': 'known'}, {'bake'}), 'unknow');
    expect(cardKnowAction({'lemma': 'bake'}, {'bake'}), 'unknow');
    expect(cardKnowAction({'lemma': 'bake'}, {}), 'know');
  });

  test('T-WS-4: bilinen kelimeyi kaydetmek onu bilinenlerden cikarir; var olan kart yeniden kullanilir', () {
    final card = <String, dynamic>{'id': 'c1', 'lemma': 'bake'};
    expect(planSave([], {'bake'}, 'bake'), const SavePlan(existing: null, unknow: true, revive: false));
    expect(planSave([card], {}, 'bake'), SavePlan(existing: card, unknow: false, revive: false));
    expect(planSave([], {}, 'bake'), const SavePlan(existing: null, unknow: false, revive: false));
  });

  test("T-WS-5: 'biliyorum' ile kaldirilmis kart yeniden kaydedilince Tekrar'a doner", () {
    final away = <String, dynamic>{'id': 'c1', 'lemma': 'bake', 'suspended': true, 'suspended_reason': 'known'};
    expect(planSave([away], {'bake'}, 'bake').revive, isTrue);
    expect(planSave([away], {}, 'bake').revive, isTrue);
    expect(planSave([<String, dynamic>{'id': 'c1', 'lemma': 'bake'}], {'bake'}, 'bake').revive, isTrue);
    expect(
      planSave([<String, dynamic>{'id': 'c1', 'lemma': 'bake', 'suspended': true, 'suspended_reason': 'other'}], {}, 'bake').revive,
      isFalse,
    );
  });

  test('dueDays: saatsiz tarih calisma gunune gore, bozuk tarih null', () {
    final evening = DateTime(2026, 12, 25, 21);
    expect(studyDayIso(evening), '2026-12-25');
    expect(dueDays('2026-12-26', evening), 1); // aksam: yarinki kart 'simdi' degil
    expect(dueDays('2026-12-25', evening), 0);
    expect(dueDays('2026-12-20', evening), -5);
    expect(dueDays('2026-12-25', DateTime(2026, 12, 26, 2)), 0); // 04:00'ten once dun
    expect(dueDays('2026-12-27T21:00:00', evening), 2);
    expect(dueDays('2026-12-27 09:00:00', evening), 2); // 1.5 gun -> JS Math.round yukari
    expect(dueDays('bozuk', evening), isNull);
    expect(dueDays(null, evening), isNull);
    // JS (V8) ile ayni: 30 Subat 2 Mart'a tasar, 13. ay / 32. gun gecersiz
    expect(dueDays('2026-02-30', evening), -298);
    expect(dueDays('2026-13-01', evening), isNull);
    expect(dueDays('2026-12-32', evening), isNull);
    expect(dueDays('2026-12-27T25:00:00', evening), isNull);
  });

  test('undoneCard: sadece cevabin degistirdigi alanlar geri doner', () {
    final before = <String, dynamic>{'id': 'c', 'interval': 1, 'due': '2026-03-11', 'state': 'review'};
    final after = <String, dynamic>{'id': 'c', 'interval': 3, 'due': '2026-03-13', 'state': 'review', 'last_reviewed': '2026-03-10T12:00:00'};
    final cur = <String, dynamic>{...after, 'note': 'sonradan eklenen not'};
    expect(undoneCard(cur, before, after), {'id': 'c', 'interval': 1, 'due': '2026-03-11', 'state': 'review', 'note': 'sonradan eklenen not'});
    expect(undoneCard(cur, before, null), cur);
    // JS'te 1 ile 1.0 ayni sayi: degismemis sayilir
    expect(undoneCard({'ease': 9}, {'ease': 2.0}, {'ease': 2}), {'ease': 9});
  });
}
