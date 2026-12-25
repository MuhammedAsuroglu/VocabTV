# 05 - UI / UX Kuralları

## Tasarım kimliği: "Altyazı"
VocabTV'nin yayındaki uygulamasıyla aynı kimlik.
| Öğe | Değer |
|---|---|
| Ana renk (gece mavisi) | `#13283D` |
| Vurgu (altyazı sarısı) | `#FFD23F` — birincil buton, seçili sekme, seviye rozeti vurgusu |
| Açık zemin | `#F5F3EE` |
| Koyu zemin | `#0C1A28` |
| Hata | `#C0392B` |
| Köşe yarıçapı | 12 (kart), 10 (buton/girdi) |
| Yazı | Sistem yazısı; başlık 22/600, gövde 16/400 |

Yasak: degrade, parıltı/gölge efekti, emoji, rastgele renk. CEFR seviye rozetleri sabit renk
tablosundan gelir (`core/theme.dart`).

## Durumlar (her ağ ekranında zorunlu)
`widgets/state_views.dart`:
- **Yükleniyor:** ortada ilerleme göstergesi + kısa metin ("Yükleniyor…").
- **Hata:** ikon + anlaşılır Türkçe mesaj + "Tekrar dene" butonu. Ham hata metni gösterilmez.
- **Boş:** ikon + ne yapılacağını söyleyen metin + (varsa) eylem butonu ("İlk bölümünü ekle").
- `AsyncBody` bu üçünü ve veri hâlini tek yerde seçer.

## Duyarlılık
- 360 px genişlikte taşma yok; içerik `ConstrainedBox(maxWidth: 560)` ile ortalanır (tablette dağılmaz).
- Butonlar tam genişlik, en az 48 px yükseklik; metinler sığmazsa kırılır, kesilmez.
- Klavye açılınca form kaydırılabilir (`SingleChildScrollView`).

## Ekran listesi (hedef 25, en az 15)
| # | Ekran | Rol | Adres | Durum |
|---|---|---|---|---|
| 1 | Açılış (oturum kontrolü) | herkes | `/splash` | Bitti |
| 2 | Giriş | herkes | `/login` | Bitti |
| 3 | Kayıt | herkes | `/register` | Bitti |
| 4 | Şifremi unuttum | herkes | `/forgot-password` | Bitti |
| 5 | Öğrenci ana sayfa (Dashboard) | student | `/student` | Bitti |
| 6 | Kütüphane (liste, arama, süzme) | student | `/student/library` | Bitti |
| 7 | Bölüm ekle (.srt seç → kelimeler) | student, teacher | `/episodes/new` | Bitti |
| 8 | Bölüm detayı (kelimeler seviyeye göre) | student, teacher | `/episodes/:id` | Bitti |
| 9 | Kelime detayı | student | `/words/:lemma` | Bitti |
| 10 | Tekrar (kart) | student | `/student/review` | Bitti |
| 11 | Kelimelerim (liste, arama) | student | `/student/words` | Bitti |
| 12 | İstatistiklerim | student | `/student/stats` | Bitti |
| 13 | Sınıfa katıl | student | `/student/join` | Bitti |
| 14 | Ödevlerim | student | `/student/assignments` | Bitti |
| 15 | Öğretmen ana sayfa | teacher | `/teacher` | Bitti |
| 16 | Sınıf oluştur / düzenle | teacher | `/teacher/classes/edit` | Bitti |
| 17 | Sınıf detayı (öğrenciler, ödevler) | teacher | `/teacher/classes/:id` | Bitti |
| 18 | Ödev oluştur / düzenle | teacher | `/teacher/assignments/edit` | Bitti |
| 19 | Sınıf raporu | teacher | `/teacher/classes/:id/report` | Bitti |
| 20 | Veli ana sayfa | observer | `/observer` | Bitti |
| 21 | Öğrenci bağla (kod) + öğrenci ilerlemesi | observer | `/observer/link`, `/observer/students/:id` | Bitti |
| 22 | Admin ana sayfa | admin | `/admin` | Bitti |
| 23 | Kullanıcı yönetimi (liste, rol atama) | admin | `/admin/users` | Bitti |
| 24 | Rol ve yetki matrisi | admin | `/admin/roles` | Bitti |
| 25 | Sözlük / çeviri yönetimi | admin | `/admin/lexicon` | Bitti |
| 26 | Denetim kaydı | admin | `/admin/audit` | Bitti |
| 27 | Bildirimler | herkes | `/notifications` | Bitti |
| 28 | Profil | herkes | `/profile` | Bitti |
| 29 | Ayarlar | herkes | `/settings` | Bitti |
| 30 | Hakkında ve kaynaklar (lisans atıfları) | herkes | `/about` | Bitti |
| 31 | Sınıflarım (sekme) | teacher | `/teacher/classes` | Bitti |
| 32 | Ödev detayı | student | `/student/assignments/:id` | Bitti |

`/student/library` ekranı öğretmende `/teacher/episodes` sekmesi olarak da kullanılır; `/words/:lemma` öğretmene de
açıktır (kişisel düğmeler yetkiye göre gizli).

## Gezinme
- Rol kabuğu (`widgets/role_shell.dart`): genişlik < 600 px alt `NavigationBar`, ≥ 600 px yan `NavigationRail`.
  Sekmeler (`router/role_tabs.dart`): öğrenci (Ana sayfa, Kütüphane, Tekrar, Kelimelerim, Ödevlerim),
  öğretmen (Ana sayfa, Sınıflar, Bölümler), veli (yalnız Ana sayfa: gezinme çubuğu yok),
  admin (Ana sayfa, Kullanıcılar, Roller, Sözlük, Denetim). Üst çubukta her rolde Bildirimler, Profil, Ayarlar, Çıkış.
- Geri tuşu: alt sayfalar `push`, sekmeler `go`. Giriş sonrası geri tuşu giriş ekranına dönmez.

## Metin dili
Arayüz Türkçe. Butonlar fiil ile ("Giriş yap", "Kayıt ol"). Hata mesajları suçlamaz ve ne
yapılacağını söyler ("E-posta ya da şifre hatalı. Tekrar dene.").
