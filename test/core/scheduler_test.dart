import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/srs/scheduler.dart';
import 'package:vocabtv_flutter/core/srs/spec.dart' as spec;

// Altin ornekler VocabTV'den: mobile/tests/fixtures/scheduler.json (masaustu scheduler.py ciktisi; JS de ayni sonucu verir).
// 120 senaryonun 24'u (alti ayar setinin her biri 4 kez) + butun eski Leitner kayitlari: test/fixtures/scheduler.json.
final Map<String, dynamic> _fx = jsonDecode(File('test/fixtures/scheduler.json').readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('T-SRS-1: eski Leitner kayitlari ayni bicimde donusur', () {
    for (final c in (_fx['legacy'] as List).cast<Map<String, dynamic>>()) {
      expect(normalize(c['entry'] as Map<String, dynamic>, DateTime(2026, 3, 10, 12)), c['normalized']);
    }
  });

  final scenarios = (_fx['scenarios'] as List).cast<Map<String, dynamic>>();
  for (var i = 0; i < scenarios.length; i++) {
    final scenario = scenarios[i];
    final steps = (scenario['steps'] as List).cast<Map<String, dynamic>>();
    final config = (scenario['config'] as Map?)?.cast<String, Object?>();
    test('T-SRS-2: senaryo $i (${steps.length} cevap) Python/JS ile ayni', () {
      var card = normalize({'id': '$i', 'lemma': 'word'}, parseDt(steps[0]['now'] as String));
      for (final step in steps) {
        final at = step['now'] as String;
        final now = parseDt(at);
        final want = (step['preview'] as Map).map((k, v) => MapEntry(int.parse(k as String), v));
        expect(preview(card, now, config), want, reason: 'onizleme $at');
        card = answer(card, step['rating'] as int, now, config);
        (step['card'] as Map<String, dynamic>).forEach((key, w) {
          final got = card[key];
          if (w is num) {
            expect((got as num) - w, closeTo(0, 1e-9), reason: '$key $at: $got != $w');
          } else {
            expect(got, w, reason: '$key $at');
          }
        });
      }
    });
  }

  test("yeni kart 5 'Iyi' ile bilinen olur; olgun kart 0 adim", () {
    final now = DateTime(2026, 3, 10, 12);
    expect(goodsToMature(normalize({'id': 'x'}, now), now), 5);
    expect(goodsToMature({...normalize({'id': 'y'}, now), 'state': 'review', 'interval': 30, 'ease': 2.5, 'due': '2026-03-20'}, now), 0);
    expect(goodsToMature({...normalize({'id': 'z'}, now), 'state': 'review', 'interval': 7, 'ease': 2.5, 'due': '2026-03-10'}, now), 2);
  });

  test('gun 04:00te doner; vadesi gelen kart', () {
    expect(studyDayIso(DateTime(2026, 3, 11, 3, 59)), '2026-03-10');
    expect(studyDayIso(DateTime(2026, 3, 11, 4)), '2026-03-11');
    final review = {'state': 'review', 'due': '2026-03-11'};
    expect(isAvailable(review, DateTime(2026, 3, 11, 3)), isFalse);
    expect(isAvailable(review, DateTime(2026, 3, 11, 5)), isTrue);
    expect(isAvailable({'state': 'learning', 'due': '2026-03-11T10:00:00'}, DateTime(2026, 3, 11, 10)), isTrue);
    expect(isAvailable({'state': 'new'}, DateTime(2026, 3, 11)), isTrue);
  });

  test('cevap girdiyi degistirmez, bilinmeyen puan reddedilir, sabitler spec.dart ile ayni', () {
    final now = DateTime(2026, 3, 10, 12);
    final card = normalize({'id': 'a', 'note': 'kendi notum'}, now);
    final copy = Map<String, dynamic>.of(card);
    final next = answer(card, good, now);
    expect(card, copy);
    expect(next['note'], 'kendi notum');
    expect(() => answer(card, 5, now), throwsArgumentError);
    expect(rolloverHourValue, spec.rolloverHour);
    expect(defaultConfig['learning_steps'], [1, 10]);
    expect(jsRound(-2.5), -2);
    expect(jsRound(2.5), 3);
  });
}
