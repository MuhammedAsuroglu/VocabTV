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

## Doğrulama (2026-12-22)
| Kontrol | Komut | Sonuç |
|---|---|---|
| Statik analiz | `flutter analyze` | Sorun yok |
| Birim + widget testleri | `flutter test` | 32/32 geçti |
| Firestore kuralları | `cd firebase && npm test` | 29/29 geçti (emülatör) |
| Android derleme | `flutter build apk --debug` | Başarılı |
| Uçtan uca (elle) | Repo kopyası + web hedefi + Firebase emülatörü + `npm run seed` | Kayıt (öğrenci) → öğrenci ana sayfası; çıkış; hatalı şifre → Türkçe mesaj; öğretmen girişi → öğretmen ana sayfası; öğretmen adres çubuğuna `/admin/users` yazınca kendi sayfasına döndü; sayfa yenilenince oturum korundu. |

**Denenmeyen:** Uygulama Android cihazda / emülatörde **çalıştırılmadı** (APK yalnızca derlendi). Android emülatörü
Firebase emülatörüne `10.0.2.2` ile bağlanacak şekilde ayarlı ama bu bağlantı denenmedi. iOS hiç derlenmedi
(Windows'ta mümkün değil). Gerçek Firebase projesine bağlanılmadı (henüz yok, bkz. 07 Adım 1).
