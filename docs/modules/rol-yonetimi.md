# Modül: Rol ve Kullanıcı Yönetimi

**Gereksinimler:** FR-10 … FR-13 · **Prompt:** `prompts/02-firestore-kurallari.md` (kurallar), ekranlar için planlı
**Durum:** Kurallar ve rol verisi bitti; admin ekranları planlı.

## Amaç ve kapsam
Rollerin ve yetkilerin merkezi tek bir yerden (`roles` koleksiyonu) yönetilmesi; admin'in kullanıcı
rolünü değiştirmesi ve kullanıcıyı pasif yapması; her işlemin denetim kaydına yazılması.

## Veri modelleri
- `RoleDef` (planlı): `id, name, perms: Map<String, Set<String>>`, `can(koleksiyon, işlem)`.
- `AuditEntry` (planlı): `actorId, action, targetPath, details, at`.

## Koleksiyonlar
`roles`, `users` (`role`, `active`), `audit_logs`, `notifications` (rol değişince kullanıcıya bildirim).

## Ekranlar (planlı)
| Ekran | Davranış |
|---|---|
| Kullanıcı yönetimi `/admin/users` | Liste (ad, e-posta, rol rozeti, aktiflik), ada/e-postaya göre arama, role göre süzgeç. Satıra dokununca alt sayfa: rol seç, aktif/pasif anahtarı, "Kaydet". |
| Rol ve yetki matrisi `/admin/roles` | Satır: koleksiyon, sütun: rol, hücre: c r u d çipleri. Değişiklik onay penceresiyle kaydedilir. |
| Denetim kaydı `/admin/audit` | Tarihe göre azalan liste; işlem türüne göre süzgeç; salt okunur. |

## İş kuralları
- Admin kendi rolünü/aktifliğini değiştiremez (buton pasif + kural reddi).
- Rol değişikliği tek `WriteBatch`: `users/{uid}` güncelle + `audit_logs` ekle + `notifications` ekle.
- `roles` belgesi değişince açık uygulamalar menüyü bir sonraki açılışta günceller.
- Son admin pasif yapılamaz (planlı; istemci kontrolü, kural sayamaz).

## Yetkilendirme
Yalnızca `admin`. Kural ayrıntısı 06. Öğretmen/öğrenci/veli bu adreslere giderse kendi ana sayfasına döner.

## Test senaryoları
| Kimlik | Senaryo | Test |
|---|---|---|
| T-ROLE-1 | Öğrenci kendi `role` alanını `admin` yapamaz | rules.test.mjs |
| T-ROLE-2 | Admin başka kullanıcının rolünü `teacher` yapabilir | rules.test.mjs |
| T-ROLE-3 | Admin kendi rolünü değiştiremez | rules.test.mjs |
| T-ROLE-4 | Öğrenci `roles` belgesini değiştiremez | rules.test.mjs |
| T-ROLE-5 | `audit_logs` güncellenemez, silinemez | rules.test.mjs |
| T-ROLE-6 | Kullanıcı yönetimi listesi arama/süzgeç (widget) | planlı |
