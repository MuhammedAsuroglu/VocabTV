# Prompt 07 - Öğrenci: kütüphane, bölüm ekleme, kelimeler, tekrar, istatistik

- **Tarih:** 2026-12-25
- **Araç / model:** Claude Code (Opus 5.5 planladı, Opus alt ajan uyguladı)
- **Dayandığı belgeler:** 03 ("Modül sözleşmesi"), 04, 05 (ekran 5-12), 06, `modules/kitaplik-ve-bolum.md`, `modules/tekrar-srs.md`
- **Gereksinimler:** FR-20…FR-24, FR-30…FR-33, NFR-02, NFR-03, NFR-04
- **Koleksiyonlar:** shows, episodes, episode_words, known_words, saved_words, review_logs, episode_progress,
  daily_stats (okur: lexicon, translations)

## Prompt
```
Rol: uygulayici. Repo C:\Dev\VocabTV-Flutter. Baska iki ajan ayni anda baska modulleri yaziyor; ONCE kendi
worktree'ini ac: git -C C:\Dev\VocabTV-Flutter worktree add C:\Dev\VocabTV-Flutter-ogrenci -b ogrenci
ve SADECE orada calis.

Once oku: docs/03 (ozellikle "Modul sozlesmesi": AppServices, PermissionProvider, routes_*.dart, PageBody,
FirestoreListView, pump_app), docs/04 (alanlar), docs/05 (ekran 5-12 ve durum kurallari), docs/06, docs/modules/
kitaplik-ve-bolum.md ve tekrar-srs.md, firebase/firestore.rules (alan listeleri DOGRULUK KAYNAGI), lib/core/text/
(text_pipeline.dart, lexicon.dart, meanings), lib/core/srs/ (word_state.dart, scheduler.dart).

Yazacagin ekranlar (docs/05 numaralari): 5 Ogrenci ana sayfa (bugunku tekrar sayisi, gunluk hedef ilerlemesi,
son bolumler), 6 Kutuphane (bolum listesi, arama, seviye/tur suzgeci), 7 Bolum ekle (file_picker ile .srt/.txt sec ->
text_pipeline + lexicon.summarize -> ozet onizleme -> kaydet: episodes + episode_words WriteBatch; METIN BULUTA
YAZILMAZ, sadece sayilar ve kelime listesi), 8 Bolum detayi (kelimeler seviyeye gore, "biliyorum"/"kaydet"),
9 Kelime detayi (seviye, Turkce anlam: once translations/{lemma}_tr, yoksa meanings_tr asset; bilinen/kayitli durumu),
10 Tekrar (saved_words'ten bugun zamani gelenler, kart cevir, cevap -> scheduler.dart ile yeni zaman; review_logs ekle,
daily_stats guncelle), 11 Kelimelerim (kayitli + bilinen, arama, durum suzgeci, sil), 12 Istatistiklerim (son 7/30 gun
daily_stats, toplam bilinen/kayitli). Kutuphane ve bolum ekleme ogretmen tarafinda da kullanilacak: ekran sinifini
rolden bagimsiz yaz (ogretmen rotasini lider baglayacak).

Kurallar:
- Katman: ekran -> provider/ChangeNotifier (gerekirse) -> repository (lib/repositories/) -> Firestore. Ekran
  Firestore'a dogrudan dokunmaz. Her liste/okuma ekraninda yukleniyor, hata, bos durumu (FirestoreListView/AsyncBody).
- Yetki: arayuzdeki ekle/duzenle/sil eylemleri PermissionProvider.can(...) ile; kural zaten backend'de.
- Belge kimlikleri docs/04'teki bilesik bicimde ({uid}_{lemma} vb.). Alanlar kurallardaki keys().hasOnly ile birebir;
  kurala uymayan alan yazma. Kuralda eksik/yanlis gordugun yer olursa firestore.rules'a DOKUNMA, raporla.
- Sadece kendi dosyalarin: lib/screens/student/, lib/screens/content/ (bolum/kelime), ilgili lib/models/,
  lib/repositories/, lib/providers/ dosyalari, lib/router/routes_student.dart, routes_common.dart'ta SADECE
  /episodes ve /words girdileri, test/ altinda kendi testlerin. pubspec, app.dart, role_shell, diger routes_*
  dosyalarina dokunma; gerekirse raporla.
- Testler (FakeFirebaseFirestore + pump_app): her ekran icin en az bir widget testi (bos durum + dolu durum), bolum
  kaydetme toplu yazmasi, tekrar cevabinin saved_words + review_logs + daily_stats'i dogru guncellemesi, repository
  birim testleri. Telifli altyazi metni YOK; ornek .srt'yi kendin yaz (ornek/deniz_feneri.srt kullanilabilir).
- Yorumlar Turkce ASCII; arayuz Turkce; Altyazi temasi; dar (360 px) ve genis (1000 px) ekranda tasma olmasin.
- Kendi dalinda kucuk Turkce mesajli commit'ler (ekran/ozellik basina; dosyalari tek tek ekle; Co-Authored-By YOK;
  push YOK; git add . / stash / reset YOK).
Bitti: worktree'de flutter analyze temiz, flutter test hepsi geciyor.
Rapor (en fazla 300 kelime): commit listesi, ekran->dosya->rota tablosu, test sayisi, gereken Firestore bilesik
indeksleri (koleksiyon + alanlar), kurallarda gordugun sorunlar, yapamadigin/eksik biraktigin.
```

## İnceleme notları (insan)
- Ayrı git çalışma kopyasında (`ogrenci` dalı) yazıldı, 3 commit; `main`'e birleştirildi (`50ead19`).
- **Birim testlerinin görmediği hata:** henüz olmayan kendi belgesini okumak (`daily_stats`, `known_words`,
  `saved_words`) kuralda reddediliyordu; yeni öğrencide ana sayfa ve "Biliyorum" çalışmazdı. Android'de gerçek
  kurallarla koşan testte çıktı; kurala `ownMissing` eklendi (`ac0f1ad`).
- Günlük yeni kart sınırı her oturumda sıfırlanıyordu → `saved_words.startedOn`.
- Bağımsız inceleme: Tekrar sekmesi yeni kaydedilen kelimeyi göstermiyordu; admin sözlüğü hiçbir yerde
  okunmuyordu; ödevde kullanılan bölüm uyarısız siliniyordu (`15a9801`).
- `due` alanı metin olarak saklanır (04). `reviews_per_day` sınırı uygulanmıyor.
