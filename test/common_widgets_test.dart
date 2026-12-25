import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/theme.dart';
import 'package:vocabtv_flutter/widgets/confirm_dialog.dart';
import 'package:vocabtv_flutter/widgets/firestore_list_view.dart';
import 'package:vocabtv_flutter/widgets/page_body.dart';
import 'package:vocabtv_flutter/widgets/show_message.dart';

Widget _host(Widget child) => MaterialApp(theme: buildTheme(Brightness.light), home: Scaffold(body: child));

Future<void> _wide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  group('PageBody', () {
    testWidgets('genis ekranda icerik en fazla 560 px', (tester) async {
      await _wide(tester);
      await tester.pumpWidget(_host(const PageBody(child: SizedBox(key: Key('c'), height: 10, width: double.infinity))));
      expect(tester.getSize(find.byKey(const Key('c'))).width, kMaxContentWidth - 32);
    });

    testWidgets('wide: true genis siniri kullanir', (tester) async {
      await _wide(tester);
      await tester.pumpWidget(_host(const PageBody(
        wide: true,
        padding: EdgeInsets.zero,
        child: SizedBox(key: Key('c'), height: 10, width: double.infinity),
      )));
      expect(tester.getSize(find.byKey(const Key('c'))).width, kMaxWideContentWidth);
    });

    testWidgets('scrollable: true uzun icerikte tasma vermez', (tester) async {
      await tester.pumpWidget(_host(const PageBody(scrollable: true, child: SizedBox(height: 3000))));
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });

  group('FirestoreListView', () {
    Widget list(Stream<List<String>> Function() s, {bool Function(String)? filter, Widget? header}) => _host(
          FirestoreListView<String>(
            stream: s,
            itemBuilder: (_, item) => Text('oge $item'),
            emptyMessage: 'Henüz bölüm yok.',
            emptyActionLabel: 'İlk bölümünü ekle',
            onEmptyAction: () {},
            filter: filter,
            header: header,
          ),
        );

    testWidgets('veri gelene kadar yukleniyor', (tester) async {
      final c = StreamController<List<String>>();
      addTearDown(c.close);
      await tester.pumpWidget(list(() => c.stream));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('veriyi listeler', (tester) async {
      await tester.pumpWidget(list(() => Stream.value(['a', 'b'])));
      await tester.pump();
      expect(find.text('oge a'), findsOneWidget);
      expect(find.text('oge b'), findsOneWidget);
    });

    testWidgets('bos listede mesaj ve eylem dugmesi', (tester) async {
      await tester.pumpWidget(list(() => Stream.value(const <String>[])));
      await tester.pump();
      expect(find.text('Henüz bölüm yok.'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'İlk bölümünü ekle'), findsOneWidget);
    });

    testWidgets('hatada ham metin yok; Tekrar dene akisi yeniden kurar', (tester) async {
      var calls = 0;
      await tester.pumpWidget(list(() {
        calls++;
        return calls == 1 ? Stream<List<String>>.error('permission-denied: raw') : Stream.value(['x']);
      }));
      await tester.pump();
      expect(find.textContaining('Veriler yüklenemedi'), findsOneWidget);
      expect(find.textContaining('permission-denied'), findsNothing);
      await tester.tap(find.text('Tekrar dene'));
      await tester.pump();
      await tester.pump();
      expect(calls, 2);
      expect(find.text('oge x'), findsOneWidget);
    });

    testWidgets('suzgec hepsini elerse ayri mesaj; ust parca kalir', (tester) async {
      await tester.pumpWidget(list(
        () => Stream.value(['elma', 'armut']),
        filter: (s) => s.contains('zzz'),
        header: const Text('ARAMA'),
      ));
      await tester.pump();
      expect(find.text('ARAMA'), findsOneWidget);
      expect(find.text('Aramana uyan kayıt yok.'), findsOneWidget);
    });

    testWidgets('yeniden cizimde akis yeniden kurulmaz', (tester) async {
      var calls = 0;
      Stream<List<String>> make() {
        calls++;
        return Stream.value(['a']);
      }

      await tester.pumpWidget(list(make));
      await tester.pumpWidget(list(make));
      await tester.pump();
      expect(calls, 1);
    });
  });

  group('ConfirmDialog', () {
    // Dialogu acar; sonuc kapaninca listeye eklenir.
    Future<List<bool>> open(WidgetTester tester) async {
      final results = <bool>[];
      await tester.pumpWidget(_host(Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              results.add(await showConfirmDialog(context, title: 'Silinsin mi?', message: 'Geri alınamaz.')),
          child: const Text('aç'),
        ),
      )));
      await tester.tap(find.text('aç'));
      await tester.pumpAndSettle();
      expect(find.text('Silinsin mi?'), findsOneWidget);
      return results;
    }

    testWidgets('Sil true doner', (tester) async {
      final results = await open(tester);
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(results, [true]);
    });

    testWidgets('Vazgeç false doner', (tester) async {
      final results = await open(tester);
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(results, [false]);
      expect(find.text('Silinsin mi?'), findsNothing);
    });
  });

  group('showMessage / showError', () {
    Future<void> tapWith(WidgetTester tester, void Function(BuildContext) action) async {
      await tester.pumpWidget(_host(Builder(
        builder: (context) => TextButton(onPressed: () => action(context), child: const Text('git')),
      )));
      await tester.tap(find.text('git'));
      await tester.pump();
    }

    testWidgets('mesaji SnackBar ile gosterir', (tester) async {
      await tapWith(tester, (c) => showMessage(c, 'Kaydedildi.'));
      expect(find.widgetWithText(SnackBar, 'Kaydedildi.'), findsOneWidget);
    });

    testWidgets('Firebase hatasini Turkce gosterir, ham metni gostermez', (tester) async {
      await tapWith(
        tester,
        (c) => showError(c, FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied', message: 'raw internal')),
      );
      expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);
      expect(find.textContaining('raw internal'), findsNothing);
    });

    testWidgets('bilinmeyen hata genel mesaj', (tester) async {
      await tapWith(tester, (c) => showError(c, StateError('ic hata')));
      expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
    });
  });
}
