import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';

import 'helpers/rules_source.dart';

void main() {
  test('22 koleksiyon adi var ve hepsi farkli (docs/04)', () {
    expect(Collections.all, hasLength(22));
    expect(Collections.all.toSet(), hasLength(22));
  });

  test('koleksiyon adlari firestore.rules ile birebir ayni', () {
    expect(Collections.all.toSet(), ruleCollections());
  });

  test('admin matrisi 22 koleksiyonun hepsini kapsiyor, diger roller bilinmeyen ad kullanmiyor', () {
    final roles = seedRoles();
    final adminPerms = (roles['admin'] as Map)['perms'] as Map;
    expect(adminPerms.keys.toSet(), Collections.all.toSet());
    for (final r in roles.values) {
      final perms = (r as Map)['perms'] as Map;
      expect(Collections.all.toSet().containsAll(perms.keys), isTrue, reason: '${perms.keys}');
      for (final ops in perms.values) {
        expect(Op.all.containsAll(ops as List), isTrue, reason: '$ops');
      }
    }
  });
}
