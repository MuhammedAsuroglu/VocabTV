import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/widgets/state_views.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('AsyncBody veri yokken yukleniyor gosterir', (tester) async {
    await tester.pumpWidget(_host(AsyncBody<List<int>>(
      snapshot: const AsyncSnapshot.waiting(),
      builder: (_, d) => Text('veri ${d.length}'),
    )));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('AsyncBody hatada Turkce mesaj ve Tekrar dene gosterir, ham hatayi gostermez', (tester) async {
    var retried = 0;
    await tester.pumpWidget(_host(AsyncBody<List<int>>(
      snapshot: const AsyncSnapshot.withError(ConnectionState.done, 'permission-denied: internal'),
      builder: (_, d) => Text('veri ${d.length}'),
      onRetry: () => retried++,
    )));
    expect(find.textContaining('Veriler yüklenemedi'), findsOneWidget);
    expect(find.textContaining('permission-denied'), findsNothing);
    await tester.tap(find.text('Tekrar dene'));
    expect(retried, 1);
  });

  testWidgets('AsyncBody bos listede bos durum mesajini gosterir', (tester) async {
    await tester.pumpWidget(_host(AsyncBody<List<int>>(
      snapshot: const AsyncSnapshot.withData(ConnectionState.done, []),
      builder: (_, d) => Text('veri ${d.length}'),
      isEmpty: (d) => d.isEmpty,
      emptyMessage: 'İlk bölümünü ekle',
    )));
    expect(find.text('İlk bölümünü ekle'), findsOneWidget);
  });

  testWidgets('AsyncBody veri varsa builder cizilir', (tester) async {
    await tester.pumpWidget(_host(AsyncBody<List<int>>(
      snapshot: const AsyncSnapshot.withData(ConnectionState.done, [1, 2]),
      builder: (_, d) => Text('veri ${d.length}'),
      isEmpty: (d) => d.isEmpty,
    )));
    expect(find.text('veri 2'), findsOneWidget);
  });
}
