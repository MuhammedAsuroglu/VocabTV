# Modül: Sınıf ve Ödev

**Gereksinimler:** FR-40 … FR-44 · **Prompt:** planlı (`prompts/07-sinif-odev.md`) · **Durum:** Kurallar bitti, ekranlar planlı

## Amaç
Öğretmenin sınıf kurup katılım koduyla öğrenci alması, bölümleri ödev olarak vermesi ve raporu görmesi.
VocabTV masaüstündeki `class_server/` fikrinin (öğretmen–öğrenci) Firebase ile yeniden kurulmuş hâli.

## Koleksiyonlar
`classes`, `invite_codes` (`type: class`), `class_members`, `assignments`, `assignment_progress`, `notifications`.

## Ekranlar
| Ekran | Rol | Davranış |
|---|---|---|
| Öğretmen ana sayfa | teacher | Sınıf kartları (öğrenci sayısı, aktif ödev), "Sınıf oluştur". |
| Sınıf oluştur/düzenle | teacher | Ad; kaydedince 6 haneli kod üretilir (çakışırsa yeniden). Sil: onay + toplu silme. |
| Sınıf detayı | teacher | Sekmeler: Öğrenciler (çıkar), Ödevler (ekle/düzenle), kod paylaş. |
| Ödev oluştur/düzenle | teacher | Bölüm seç (kendi bölümleri), başlık, son tarih; kaydedince her üyeye bildirim. |
| Sınıf raporu | teacher | Öğrenci × ödev tablosu (yüzde), son tarih geçmiş ve tamamlanmamış olanlar vurgulu. |
| Sınıfa katıl | student | Kod gir → sınıf adı önizleme → "Katıl". |
| Ödevlerim | student | Son tarihe göre sıralı; dokununca bölüm detayına gider. |

## İş kuralları
- Kod: 6 karakter, karışmayan harf/rakam (`ABCDEFGHJKLMNPQRSTUVWXYZ23456789`).
- Katılma kuralı kodu doğrular (06). Kod iptal edilince yeni katılım olmaz, mevcut üyeler kalır.
- Rapor yalnızca `assignment_progress` ve `class_members` (ad kopyası) okur: öğretmen öğrencinin
  kişisel verilerine (known_words vb.) erişmez.

## Test senaryoları
Yanlış kodla katılma reddi; başka öğretmenin sınıfına ödev ekleme reddi; öğrencinin üyesi olmadığı sınıfın ödevini okuma reddi (kural);
kod üretici çakışma (birim); rapor tablosu (widget).
