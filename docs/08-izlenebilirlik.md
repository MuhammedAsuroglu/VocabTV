# 08 - İzlenebilirlik: Gereksinim → Modül → Prompt → Kod → Test

Her satır bir gereksinimin hangi belgede tanımlandığını, hangi promptla üretildiğini, kodun nerede olduğunu
ve nasıl test edildiğini gösterir. Yeni iş bittiğinde bu tabloya satır eklenir / durum güncellenir.
Prompt → commit eşlemesi: `09-prompt-kaydi.md`.

| Gereksinim | Modül belgesi | Prompt | Kod | Test | Durum |
|---|---|---|---|---|---|
| FR-01 kayıt | kimlik-dogrulama | 01 | `repositories/firebase_auth_repository.dart` `register`, `screens/auth/register_screen.dart` | `auth_screens_test.dart` (veli kaydı), `rules.test.mjs` (toplu yazma) | Bitti |
| FR-02 kayıtta yalnızca öğrenci/veli | kimlik-dogrulama, 06 | 01, 02 | `core/roles.dart` `selfRegisterable`, `firestore.rules` users create | `rules.test.mjs` "kendine admin ya da ogretmen rolu" | Bitti |
| FR-03 giriş/çıkış, Türkçe hata | kimlik-dogrulama | 01 | `providers/auth_provider.dart`, `core/auth_errors.dart`, `screens/auth/login_screen.dart` | `auth_screens_test.dart` T-AUTH-1/2/3, çıkış | Bitti |
| FR-04 oturum hatırlama | kimlik-dogrulama | 01 | `AuthProvider._onAuthChanged`, `router/app_router.dart` | `router_redirect_test.dart`; elle web+emülatör (09) | Bitti |
| FR-05 şifremi unuttum | kimlik-dogrulama | 01 | `screens/auth/forgot_password_screen.dart` | (widget testi planlı) | Bitti |
| FR-06 rol yönlendirmesi | kimlik-dogrulama, 06 | 01 | `authRedirect` | `router_redirect_test.dart` T-AUTH-5/6; elle web+emülatör | Bitti |
| FR-07 pasif kullanıcı | kimlik-dogrulama | 01, 02 | `AuthProvider._loadProfile`, kural `active()` | `auth_screens_test.dart` pasif, `rules.test.mjs` T-AUTH-8 | Kısmen |
| FR-11 rol değiştirme (admin) | rol-yonetimi | 02 | `firestore.rules` users update | `rules.test.mjs` T-ROLE-2/3 | Kısmen (ekran planlı) |
| FR-12 merkezi rol matrisi | rol-yonetimi, 06 | 02 | `firebase/seed/roles.json`, kural `can()` | `rules.test.mjs` (tüm izin/ret testleri matrisi kullanır) | Kısmen (ekran planlı) |
| FR-13 rol yükseltme yasak | rol-yonetimi | 02 | `firestore.rules` users update | `rules.test.mjs` T-ROLE-1, T-ROLE-4 | Bitti |
| FR-20 altyazı/metin → cümle | metin-isleme-cekirdegi | 03 | `core/text/text_pipeline.dart` | `core/text_pipeline_test.dart` T-TEXT-1…6 (altın örnekler) | Bitti |
| FR-41 kodla sınıfa katılma (kural) | sinif-ve-odev | 02 | `firestore.rules` class_members, invite_codes | `rules.test.mjs` "sinif ve kod" | Kısmen (ekran planlı) |
| FR-51 veli salt okunur | veli-gozlem | 02 | `firestore.rules` `linkedObserverOf`, `canReadPersonal` | `rules.test.mjs` "kisisel veri ve veli" | Kısmen (ekran planlı) |
| FR-71 denetim kaydı değiştirilemez | rol-yonetimi | 02 | `firestore.rules` audit_logs | `rules.test.mjs` | Kısmen (ekran planlı) |
| NFR-01 backend yetki | 06 | 02 | `firebase/firestore.rules` (22 koleksiyon) | `rules.test.mjs` 29 test | Bitti (bu modüller için) |
| NFR-02 telif | 01, 04 | 02, 03 | `firestore.rules` episodes alan listesi; çekirdek ağa yazmaz | `rules.test.mjs` "bolume altyazi metni yazilamaz" | Bitti |
| NFR-03 durumlar | 05 | 00 | `widgets/state_views.dart` | `state_views_test.dart` | Bitti (bileşen) |
| NFR-06 analyze temiz | 03 | hepsi | — | `flutter analyze` | Bitti |
| NFR-07 tasarım kimliği | 05 | 00 | `core/theme.dart` | (görsel kontrol planlı) | Bitti |

Planlı gereksinimler (FR-10, FR-21…FR-24, FR-30…FR-33, FR-40, FR-42…FR-44, FR-50, FR-60…FR-63, FR-70, FR-72)
ilgili adımda (`07-yol-haritasi.md`) bu tabloya eklenecek.
