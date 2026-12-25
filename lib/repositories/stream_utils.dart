import 'dart:async';

// Birden cok Firestore akisini tek ekran verisine birlestiren kucuk yardimcilar (rxdart eklememek icin;
// pubspec'e paket eklemek bu modulun isi degil). Firestore kurallari 'in' sorgusunda her sinif icin exists()
// calistiramadigindan ogrencinin odevleri sinif basina ayri sorguyla okunur ve burada birlesir.

/// Her akistan en az bir deger gelince, sonra her yeni degerde son degerlerin listesini yayar.
/// Bos liste verilirse hemen bos liste yayar (yukleniyor gostergesi takili kalmasin).
Stream<List<T>> combineLatestAll<T>(List<Stream<T>> streams) {
  if (streams.isEmpty) return Stream.value(<T>[]);
  final subs = <StreamSubscription<T>>[];
  final values = List<T?>.filled(streams.length, null);
  final has = List<bool>.filled(streams.length, false);
  late final StreamController<List<T>> out;
  out = StreamController<List<T>>(
    onListen: () {
      for (var i = 0; i < streams.length; i++) {
        subs.add(
          streams[i].listen((v) {
            values[i] = v;
            has[i] = true;
            if (has.every((h) => h)) out.add([for (final x in values) x as T]);
          }, onError: out.addError),
        );
      }
    },
    onCancel: () async {
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return out.stream;
}

/// Iki farkli turdeki akisi birlestirir.
Stream<R> combineLatest2<A, B, R>(Stream<A> a, Stream<B> b, R Function(A a, B b) combine) {
  return combineLatestAll<Object?>([a, b]).map((v) => combine(v[0] as A, v[1] as B));
}

/// Kaynak her deger verdiginde onceki ic akisi kapatip yenisine gecer (uyelik listesi degisince
/// sinif sorgulari yeniden kurulur).
Stream<R> switchMapStream<S, R>(Stream<S> source, Stream<R> Function(S value) mapper) {
  StreamSubscription<S>? outer;
  StreamSubscription<R>? inner;
  late final StreamController<R> out;
  out = StreamController<R>(
    onListen: () {
      outer = source.listen((s) {
        inner?.cancel();
        inner = mapper(s).listen(out.add, onError: out.addError);
      }, onError: out.addError);
    },
    onCancel: () async {
      await inner?.cancel();
      await outer?.cancel();
    },
  );
  return out.stream;
}
