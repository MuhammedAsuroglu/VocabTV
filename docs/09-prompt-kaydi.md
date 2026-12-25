# 09 - Prompt Kaydı

Yapay zekâya hangi aşamada hangi promptun verildiği, hangi commit'i ürettiği ve insan incelemesinde ne
yapıldığı. Promptların tam metni `prompts/` altında. Elle yazılan işler de buraya "elle" diye girilir.

| # | Tarih | Prompt | Araç | Commit | Sonuç / inceleme |
|---|---|---|---|---|---|
| 0 | 2026-12-05 | (beyin fırtınası, prompt dosyası yok) | Claude Code | — | Konu VocabTV olarak seçildi (hoca onaylı). Yaklaşım: içerik telefonda işlenir, buluta yalnızca kelime listesi + ilerleme gider. Roller: admin / öğretmen / öğrenci / veli. |
| 1 | 2026-12-22 | Belgeler 01–07, modüller, promptlar | Claude Code (Opus 5.5) | `d018397` | Koddan önce yazıldı. |
| 2 | 2026-12-22 | `prompts/00-proje-kurulumu.md` | Claude Code (Opus 5.5) | `fae984a` | Sayaç örneği silindi; uygulama adı Android/iOS'ta "VocabTV" yapıldı. `flutter analyze` temiz, 4 test. |
| 3 | 2026-12-22 | `prompts/01-kimlik-dogrulama.md` | Claude Code (Opus 5.5) | `e8e65a3` | İncelemede bulunan yarış durumu düzeltildi: kayıtta Auth hesabı profil yazılmadan önce oluşuyor ve `authStateChanges` tetikleniyor; o anda profil okunsaydı "profil yok" denip oturum kapanırdı. Kayıt sürerken olay yok sayılıyor. 19 yeni test. |
| 4 | 2026-12-22 | `prompts/02-firestore-kurallari.md` | Claude Code (Opus 5.5) | `9f76bc0` | İlk koşuda 28/29: başarısız test kuralın değil testin hatasıydı (`active: true` zaten true olduğu için değişiklik sayılmıyor), test düzeltildi. `invite_codes`'a `label` alanı eklendi (04 güncellendi). 29/29. |
| 5 | 2026-12-22 | `prompts/03-metin-cekirdegi.md` | Claude Code (Opus 5.5) | `d37c88c` | Altın örneklerin hepsi ilk denemede birebir. Dart `List.sort` kararlı olmadığı için eşit zamanlı satırlarda sıra korunacak şekilde sıralama eklendi. Örnek .srt testindeki beklenen cümle sayısı (11) yanlış sayılmıştı, doğrusu 12. |
| 6 | 2026-12-25 | `prompts/04-gercek-firebase.md` | Claude Code (Opus 5.5) | `c00c3c8` | flutterfire yerine Firebase CLI: anahtar public repoya girmesin diye ayar `.gitignore`'daki dosyadan. Gerçek projede deneme hesabı açılmadı; ilk admin kullanıcının kendi kaydından betikle yükseltildi. |
| 7 | 2026-12-25 | `prompts/05-ortak-altyapi.md` | Claude Code (Opus lider + Opus alt ajan) | `70014d0`…`5526000` | 4 commit. Rol kabukları, yetki sağlayıcısı, modül rota dosyaları, ortak bileşenler. 87 test. |
| 8 | 2026-12-25 | `prompts/06-kelime-cekirdegi.md` | Claude Code (Opus lider + Opus alt ajan, ayrı dal) | `c5c46a7` (birleştirme) | Sözlük, anlamlar, kelime durumu, tekrar zamanlaması; VocabTV JS ile altın örnek eşitliği. 170 test. |

## Doğrulama (2026-12-22)
| Kontrol | Komut | Sonuç |
|---|---|---|
| Statik analiz | `flutter analyze` | Sorun yok |
| Birim + widget testleri | `flutter test` | 32/32 geçti |
| Firestore kuralları | `cd firebase && npm test` | 29/29 geçti (emülatör) |
| Android derleme | `flutter build apk --debug` | Başarılı |
| Uçtan uca (elle) | Repo kopyası + web hedefi + Firebase emülatörü + `npm run seed` | Kayıt (öğrenci) → öğrenci ana sayfası; çıkış; hatalı şifre → Türkçe mesaj; öğretmen girişi → öğretmen ana sayfası; öğretmen adres çubuğuna `/admin/users` yazınca kendi sayfasına döndü; sayfa yenilenince oturum korundu. |

## Doğrulama (2026-12-25, gerçek proje `vocabtv-ders`)
| Kontrol | Sonuç |
|---|---|
| Kural + indeks yükleme | Yüklendi; 4 indeks `firebase firestore:indexes` ile görüldü |
| Rol matrisi | `seed_ders.mjs` ile 4 rol yüklendi |
| Android emülatörü (API 36) + gerçek Firebase | Kayıt → öğrenci sayfası; `users` + `user_settings` belgeleri doğru; admin rolü verildi → çıkış/giriş → Yönetici sayfası |
| `flutter test` (değişiklik sonrası) | 32/32 geçti |

**Denenmeyen:** iOS (Windows'ta derlenemiyor). Android emülatörünün bilgisayardaki Firebase emülatörüne (`10.0.2.2`)
bağlantısı denenmedi; Android gerçek projeyle denendi. Gerçek projede kural reddi (örn. öğrencinin başkasının
verisini okuması) ayrıca denenmedi; aynı kural dosyası emülatörde 29 testle sınandı.
