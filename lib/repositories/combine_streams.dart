import 'dart:async';

/// Birden cok canli sorguyu tek akisa cevirir (rxdart combineLatest karsiligi; tek fonksiyon icin paket eklenmedi).
/// Her akis en az bir deger verince ilk liste yayilir; sonra herhangi biri degisince guncel degerlerle yeniden.
/// Bir akis hata verirse hata iletilir (ekran AsyncBody ile 'Tekrar dene' gosterir). Dinleme bitince hepsi kapanir.
Stream<List<Object?>> combineLatest(List<Stream<Object?>> streams) {
  late StreamController<List<Object?>> controller;
  final subs = <StreamSubscription<Object?>>[];
  final values = List<Object?>.filled(streams.length, null);
  final has = List<bool>.filled(streams.length, false);

  void start() {
    if (streams.isEmpty) {
      controller.add(const []);
      return;
    }
    for (var i = 0; i < streams.length; i++) {
      subs.add(
        streams[i].listen((v) {
          values[i] = v;
          has[i] = true;
          if (has.every((h) => h)) controller.add(List<Object?>.unmodifiable(values));
        }, onError: controller.addError),
      );
    }
  }

  controller = StreamController<List<Object?>>(
    onListen: start,
    onCancel: () async {
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return controller.stream;
}
