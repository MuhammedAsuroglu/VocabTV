# 02 - İşlevsel ve İşlevsel Olmayan Gereksinimler

Her gereksinimin kimliği (`FR-xx`, `NFR-xx`) izlenebilirlik tablosunda (`08-izlenebilirlik.md`)
modül, prompt, kod ve testle eşlenir. **Durum** sütunu: `Bitti` / `Kısmen` / `Planlı`.

## İşlevsel gereksinimler

### Kimlik doğrulama (modül: `modules/kimlik-dogrulama.md`)
| Kimlik | Gereksinim | Durum |
|---|---|---|
| FR-01 | Kullanıcı e-posta + şifre ile kayıt olur; ad soyad zorunludur. | Bitti |
| FR-02 | Kayıtta yalnızca `student` veya `observer` rolü seçilebilir; `teacher`/`admin` rolünü yalnızca admin verir. | Bitti |
| FR-03 | Kullanıcı giriş ve çıkış yapar; hatalar Türkçe ve anlaşılır gösterilir. | Bitti |
| FR-04 | Uygulama açılışta oturumu hatırlar; oturum yoksa giriş ekranına gider. | Bitti |
| FR-05 | Şifremi unuttum: e-postaya sıfırlama bağlantısı gönderilir. | Bitti |
| FR-06 | Giriş yapan kullanıcı rolüne göre kendi ana ekranına yönlendirilir; başka rolün ekranına adresle de giremez. | Bitti |
| FR-07 | Pasif (`active=false`) yapılan kullanıcı giriş yapsa bile uygulamayı kullanamaz. | Bitti |

### Rol ve kullanıcı yönetimi (modül: `modules/rol-yonetimi.md`)
| Kimlik | Gereksinim | Durum |
|---|---|---|
| FR-10 | Admin kullanıcıları listeler, arar, rolle süzer. | Bitti |
| FR-11 | Admin bir kullanıcının rolünü değiştirir ya da onu pasif yapar; işlem denetim kaydına yazılır. | Bitti |
| FR-12 | Rol–yetki matrisi `roles` koleksiyonunda merkezi tutulur; menüler buna göre çizilir. | Bitti |
| FR-13 | Kullanıcı kendi rolünü hiçbir yoldan değiştiremez (Firestore kuralı). | Bitti |

### Metin işleme ve kütüphane (modüller: `modules/metin-isleme-cekirdegi.md`, `modules/kitaplik-ve-bolum.md`)
| Kimlik | Gereksinim | Durum |
|---|---|---|
| FR-20 | .srt / .vtt / düz metin cihazda cümlelere ayrılır (VocabTV `text.js` ile aynı çıktı). | Bitti |
| FR-21 | Cümleler kelimelere ayrılır, her kelimenin yalın hâli ve CEFR seviyesi bulunur (`lexicon.js`). | Bitti |
| FR-22 | Öğrenci dizi/film (show) ve bölüm (episode) oluşturur; buluta kelime listesi + seviye dağılımı gider, metin gitmez. | Bitti |
| FR-23 | Kütüphane listesi: arama, seviyeye göre süzme, boş/yükleniyor/hata durumları. | Bitti |
| FR-24 | Bölüm detayı: kelimeler seviyeye göre gruplu; "biliyorum" / "kaydet" işlemleri. | Bitti |

### Kelime ve tekrar (modül: `modules/tekrar-srs.md`)
| Kimlik | Gereksinim | Durum |
|---|---|---|
| FR-30 | Öğrenci kelimeyi "biliyorum" olarak işaretler (`known_words`). | Bitti |
| FR-31 | Öğrenci kelimeyi kartlarına kaydeder (`saved_words`), çevirisi `translations`'tan gelir. | Bitti |
| FR-32 | Tekrar ekranı: kart çevir, Tekrar/Zor/İyi/Kolay; zamanlama VocabTV `scheduler.js` ile aynı. | Bitti |
| FR-33 | Her cevap `review_logs`'a, günlük toplam `daily_stats`'a yazılır. | Bitti |

### Sınıf ve ödev (modül: `modules/sinif-ve-odev.md`)
| Kimlik | Gereksinim | Durum |
|---|---|---|
| FR-40 | Öğretmen sınıf oluşturur/düzenler/siler; sınıfa 6 haneli katılım kodu üretilir. | Bitti |
| FR-41 | Öğrenci katılım koduyla sınıfa katılır; kod kuralda doğrulanır. | Bitti |
| FR-42 | Öğretmen bir bölümü sınıfa ödev olarak verir (son tarih ile). | Bitti |
| FR-43 | Öğrenci ödevlerini görür; ilerlemesi `assignment_progress`'e yazılır. | Bitti |
| FR-44 | Öğretmen sınıf raporunu görür (öğrenci başına ödev yüzdesi, tekrar sayısı). | Kısmen (öğrenci başına ödev yüzdesi var; tekrar sayısı yok: öğretmen `daily_stats` okuyamaz) |

### Veli / gözlemci (modül: `modules/veli-gozlem.md`)
| Kimlik | Gereksinim | Durum |
|---|---|---|
| FR-50 | Öğrenci veli kodu üretir; veli kodla bağlanır; öğrenci bağlantıyı istediği an kaldırır (kod da silinir). | Bitti |
| FR-51 | Veli, onaylı öğrencinin istatistiklerini salt okunur görür; hiçbir veriyi değiştiremez. | Bitti |

### Bildirim, rapor, ayarlar, admin içerik
| Kimlik | Gereksinim | Durum |
|---|---|---|
| FR-60 | Bildirim listesi: yeni ödev, bağlantı isteği, rol değişikliği; okundu işaretleme. | Kısmen (ödev ve rol bildirimi var; bağlantı bildirimi yok) |
| FR-61 | Öğrenci istatistik ekranı: günlük tekrar, öğrenilen kelime, seviye dağılımı. | Bitti |
| FR-62 | Ayarlar: günlük hedef, tema (açık/koyu), çıkış. | Bitti |
| FR-63 | Profil: ad, e-posta, rol, seviye; ad güncelleme. | Bitti |
| FR-70 | Admin sözlük (`lexicon`) ve çeviri (`translations`) kayıtlarını ekler/düzenler/siler. | Bitti |
| FR-71 | Admin denetim kaydını (`audit_logs`) görür; kayıtlar silinemez/değiştirilemez. | Bitti |
| FR-72 | Öğretmen/admin kelime paketi (`word_packs`) oluşturur, öğrenci pakete göz atar. | Kısmen (paket ödev formunda oluşturulur; ayrı liste/düzenleme ekranı yok) |

## İşlevsel olmayan gereksinimler
| Kimlik | Gereksinim |
|---|---|
| NFR-01 | **Güvenlik:** Her yetki kuralı Firestore kurallarında da uygulanır; istemci gizlemesi tek başına yetmez. |
| NFR-02 | **Telif/gizlilik:** Altyazı/transkript metni buluta, loglara, repoya girmez. |
| NFR-03 | **Durumlar:** Ağdan veri bekleyen her ekranda yükleniyor, hata (tekrar dene) ve boş durumu vardır. |
| NFR-04 | **Duyarlı tasarım:** 360 px genişlikten tablete kadar taşma olmaz; metinler TR'de sığar. |
| NFR-05 | **Test:** Çekirdek mantık birim testli (altın örnekler), kurallar emülatör testli, ekranlar widget testli. |
| NFR-06 | **Kod kalitesi:** `flutter analyze` sıfır uyarı; katman kuralları (03) bozulmaz. |
| NFR-07 | **Tasarım kimliği:** "Altyazı" — gece mavisi `#13283D` + altyazı sarısı `#FFD23F`; degrade/parıltı/emoji yok. |
| NFR-08 | **Performans:** 45 dakikalık bölüm altyazısı orta seviye telefonda 2 sn içinde işlenir. |
