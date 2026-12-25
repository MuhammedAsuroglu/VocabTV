# 06 - Kimlik Doğrulama ve Yetkilendirme

## Kimlik doğrulama (Authentication)
- Firebase Authentication, **e-posta + şifre**. Şifre en az 8 karakter, en az bir harf ve bir rakam
  (istemci doğrular; Firebase ayrıca en az 6 ister).
- **Kayıt:** Auth hesabı açılır → `users/{uid}` profili (`role`, `active: true`) ve `user_settings/{uid}`
  yazılır. Profil yazılamazsa (kural reddi, ağ) Auth hesabı silinir ve hata gösterilir: profilsiz
  hesap kalmaz.
- **Oturum:** Firebase SDK oturumu cihazda saklar; `authStateChanges` akışı `AuthProvider`'a bağlıdır.
  Açılışta oturum varsa profil okunur, rol ana sayfasına gidilir.
- **Çıkış:** `signOut` → provider temizlenir → yönlendirici `/login`'e atar.
- **Şifremi unuttum:** `sendPasswordResetEmail`. E-postanın kayıtlı olup olmadığı söylenmez
  (hesap varlığını sızdırmamak için her durumda aynı mesaj).
- **Kimlik bilgisi güvenliği:** Şifre uygulamada saklanmaz, loglanmaz; yalnızca Firebase SDK'ya verilir.
  Public repoda anahtar yoktur: geliştirme `demo-vocabtv-ders` emülatör projesiyle yapılır.

## Roller
| Rol | Duyurudaki karşılığı | Kim atar |
|---|---|---|
| `admin` | Sistemin genel yönetiminden sorumlu | Elle (tohum betiği) ya da başka admin |
| `teacher` | Belirli modülleri yöneten | Admin |
| `student` | Standart işlemleri yapan | Kayıtta seçilir (varsayılan) |
| `observer` | Belirli verileri yalnızca görüntüleyen | Kayıtta seçilir |

## Yetki matrisi (merkezi: `roles` koleksiyonu)
`c` oluştur, `r` oku, `u` güncelle, `d` sil. **Sahiplik** sütunu, rol izni olsa bile hangi kayıtlarla
sınırlı olduğunu söyler. Tohum veri: `firebase/seed/roles.json` (bu tabloyla aynı tutulur).

| Koleksiyon | admin | teacher | student | observer | Sahiplik / ilişki koşulu |
|---|---|---|---|---|---|
| users | r u d | r u | r u | r u | Admin dışı yalnızca kendi profili; rol/aktiflik yalnızca admin |
| roles | c r u d | r | r | r | |
| invite_codes | r d | c r d | c r d | r | Öğretmen kendi sınıfına, öğrenci kendine (veli) kod üretir |
| classes | r d | c r u d | r | – | Öğretmen kendi sınıfı; öğrenci üyesi olduğu sınıf |
| class_members | r d | r d | c r d | – | Öğrenci yalnızca kendini, geçerli kodla ekler |
| observer_links | r d | – | r d | c r d | Veli yalnızca geçerli öğrenci koduyla bağlanır |
| shows | c r u d | c r u d | c r u d | r | Değiştirme/silme sahibi |
| episodes | c r u d | c r u d | c r u d | r | Değiştirme/silme sahibi; metin alanı yok |
| episode_words | c r d | c r d | c r d | r | Yazma bölümün sahibi |
| lexicon | c r u d | r | r | r | |
| translations | c r u d | c r u | r | r | |
| known_words | r d | – | c r d | r | Öğrenci kendi; veli bağlı öğrencininkini okur |
| saved_words | r d | – | c r u d | r | aynı |
| review_logs | r | – | c r | r | aynı; güncelleme/silme yok |
| episode_progress | r d | – | c r u d | r | aynı |
| assignments | r d | c r u d | r | – | Öğretmen kendi sınıfına; öğrenci üye olduğu sınıfınkini okur |
| assignment_progress | r d | r d | c r u | r | Öğrenci kendi; öğretmen kendi ödevininkini okur, ödevi silerken siler |
| notifications | c r u d | c r u d | r u d | r u d | Okuma/güncelleme/silme yalnızca alıcı; güncellemede sadece `read` |
| user_settings | c r u | c r u | c r u | c r u | Yalnızca kendi |
| daily_stats | r | – | c r u | r | Öğrenci kendi; veli bağlı öğrencininkini okur |
| word_packs | c r u d | c r u d | r | – | Değiştirme/silme sahibi |
| audit_logs | c r | – | – | – | `actorId` = kendisi; güncelleme/silme hiç kimseye yok |

## Backend tarafında uygulama (`firebase/firestore.rules`)
İstemci butonları gizler, ama **asıl kapı kurallardır**. Her istek için:
1. `active()` — oturum açık, `users/{uid}` var ve `active == true`. Pasif kullanıcı hiçbir şey yapamaz.
2. `can(koleksiyon, işlem)` — `roles/{rol}.perms[koleksiyon]` işlemi içeriyor mu (merkezi matris).
3. Sahiplik/ilişki koşulu (tablodaki son sütun), örn. `request.resource.data.userId == request.auth.uid`.
4. Alan listesi `keys().hasOnly([...])` ve tür/değer kontrolleri.

Özel durumlar:
- **Kayıt:** `users/{uid}` oluşturulurken henüz profil olmadığı için `active()` kullanılamaz; kural
  doğrudan `uid` eşleşmesi, e-posta eşleşmesi, `role ∈ {student, observer}` ve `active == true` ister.
- **Rol yükseltme yasak:** Kullanıcı kendi profilinde yalnızca `displayName`, `level`, `updatedAt`
  değiştirebilir. `role` ve `active` yalnızca admin değiştirir; admin **kendi** rolünü/aktifliğini
  değiştiremez (sistemi kilitlemesin).
- **Kodla katılma:** `class_members` yazılırken `get(invite_codes/{code})` ile kodun türü ve
  hedefi kontrol edilir; kodu bilmeyen başka sınıfa giremez. Kodlar tek tek okunabilir (`get`)
  ama listelenemez (`list` yalnızca sahibine).
- **Bildirim gönderme:** Cloud Functions olmadığı için öğretmen/admin istemciden yazar
  (`fromId == uid`). Risk: öğretmen herhangi bir kullanıcıya bildirim yazabilir. Bu dönem kabul edildi;
  ileride Cloud Functions ile sunucuya taşınabilir.

## İstemci tarafında uygulama
- `lib/core/roles.dart`: `AppRole` enum'u, her rolün ana adresi ve menüsü.
- `lib/router/app_router.dart` `redirect`: oturum yok → `/login`; rol adresi uyuşmuyor → kendi ana sayfası.
- Menü/buton görünürlüğü `roles` dokümanındaki `perms`'ten okunur (planlı; şimdilik `roles.dart` kopyası).

## Testler
- `firebase/tests/rules.test.mjs` (emülatörde): her rol için izin verilen ve reddedilen işlemler,
  özellikle rol yükseltme, pasif kullanıcı, başkasının verisi, geçersiz kodla katılma, metin alanı yazma.
- `test/router_redirect_test.dart`: yönlendirici rol korumasının birim testi.
