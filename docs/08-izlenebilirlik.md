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
| FR-07 pasif kullanıcı | kimlik-dogrulama | 01, 02 | `AuthProvider._onProfile` / `_reject`, kural `active()` | `auth_screens_test.dart`, `review_fixes_test.dart` (oturum açıkken), `rules.test.mjs` T-AUTH-8 | Bitti |
| FR-10, FR-11 kullanıcı listesi, rol/pasiflik | rol-yonetimi | 02, 09 | `screens/admin/admin_users_screen.dart`, `repositories/admin_repository.dart` | `admin_screens_test.dart`, `rules.test.mjs` T-ROLE-2/3, uçtan uca | Bitti |
| FR-12 merkezi rol matrisi | rol-yonetimi, 06 | 02, 05, 09 | `firebase/seed/roles.json`, kural `can()`, `providers/permission_provider.dart`, `screens/admin/admin_roles_screen.dart` | `permission_provider_test.dart`, uçtan uca "matris degisince yetki gercekten kapanir" | Bitti |
| FR-13 rol yükseltme yasak | rol-yonetimi | 02 | `firestore.rules` users update | `rules.test.mjs` T-ROLE-1, T-ROLE-4 | Bitti |
| FR-20 altyazı/metin → cümle | metin-isleme-cekirdegi | 03 | `core/text/text_pipeline.dart` | `core/text_pipeline_test.dart` T-TEXT-1…6 (altın örnekler) | Bitti |
| FR-21 kelime, yalın hâl, seviye | metin-isleme-cekirdegi | 06 | `core/text/lexicon.dart`, `core/text/meanings.dart` | `core/lexicon_test.dart` (VocabTV JS çıktısı altın örnek) | Bitti |
| FR-22 bölüm ekleme | kitaplik-ve-bolum | 07 | `screens/content/episode_new_screen.dart`, `models/episode_draft.dart`, `LibraryRepository.saveEpisode` | `content/*`, uçtan uca (700 kelime) | Bitti |
| FR-23, FR-24 kütüphane, bölüm detayı | kitaplik-ve-bolum | 07 | `screens/content/library_screen.dart`, `episode_detail_screen.dart` | `content/content_screens_test.dart` | Bitti |
| FR-30, FR-31 biliyorum / kaydet | tekrar-srs | 06, 07 | `core/srs/word_state.dart`, `WordRepository`, `screens/content/word_detail_screen.dart`, `screens/student/my_words_screen.dart` | `core/word_state_test.dart`, `content/*`, uçtan uca | Bitti |
| FR-32, FR-33 tekrar + günlük özet | tekrar-srs | 06, 07 | `core/srs/scheduler.dart`, `providers/review_session.dart`, `screens/student/review_screen.dart` | `core/scheduler_test.dart` (altın örnek), `content/*`, uçtan uca | Bitti |
| FR-40, FR-41 sınıf ve kod | sinif-ve-odev | 02, 08 | `screens/teacher/class_*`, `screens/classes/join_class_screen.dart`, `ClassRepository`, `InviteCodeRepository`, kural class_members / invite_codes | `classes/*`, `rules.test.mjs` "sinif ve kod", uçtan uca | Bitti |
| FR-42, FR-43 ödev ve ilerleme | sinif-ve-odev | 08 | `screens/teacher/assignment_edit_screen.dart`, `screens/classes/*assignment*`, `AssignmentRepository` | `classes/*`, `rules.test.mjs`, uçtan uca | Bitti |
| FR-44 sınıf raporu | sinif-ve-odev | 08 | `screens/teacher/class_report_screen.dart` | `classes/class_screens_test.dart`, uçtan uca | Kısmen (tekrar sayısı yok) |
| FR-50, FR-51 veli bağlantısı, salt okunur | veli-gozlem | 02, 09 | `screens/observer/*`, `screens/common/observer_code_section.dart`, kural `linkedObserverOf` | `observer_screens_test.dart`, `rules.test.mjs`, uçtan uca | Bitti |
| FR-60…FR-63 bildirim, istatistik, ayarlar, profil | bildirim-rapor-ayarlar | 07, 09 | `screens/common/*`, `screens/student/stats_screen.dart`, `widgets/notification_bell.dart` | `common_screens_test.dart`, `shell_wiring_test.dart`, `content/*` | Bitti (FR-60 kısmen) |
| FR-70 sözlük / çeviri yönetimi | admin-icerik | 09 | `screens/admin/admin_lexicon_screen.dart`, `MeaningRepository` | `admin_screens_test.dart`, `review_fixes_test.dart`, uçtan uca | Bitti |
| FR-71 denetim kaydı | rol-yonetimi | 02, 09 | `screens/admin/admin_audit_screen.dart`, kural audit_logs | `admin_screens_test.dart`, `rules.test.mjs`, uçtan uca | Bitti |
| FR-72 kelime paketi | admin-icerik | 08 | `WordPackRepository`, `screens/teacher/assignment_edit_screen.dart` | `classes/*`, uçtan uca | Kısmen (ayrı ekran yok) |
| NFR-01 backend yetki | 06 | 02 | `firebase/firestore.rules` (22 koleksiyon) | `rules.test.mjs` 34 test + Android uçtan uca (`integration_test/`) | Bitti |
| NFR-02 telif | 01, 04 | 02, 03 | `firestore.rules` episodes alan listesi; çekirdek ağa yazmaz | `rules.test.mjs` "bolume altyazi metni yazilamaz" | Bitti |
| NFR-03 durumlar | 05 | 00, 07–09 | `widgets/state_views.dart`, `widgets/firestore_list_view.dart` | `state_views_test.dart`, ekran testleri, uçtan uca bütün ekranlar | Bitti |
| NFR-04 duyarlı tasarım | 05 | 05, 07–09 | `widgets/page_body.dart`, `widgets/role_shell.dart` | 360 px ve tablet genişliğinde taşma testleri | Bitti (yatay telefon + klavye denenmedi) |
| NFR-06 analyze temiz | 03 | hepsi | — | `flutter analyze` | Bitti |
| NFR-07 tasarım kimliği | 05 | 00 | `core/theme.dart` | (görsel kontrol planlı) | Bitti |

NFR-08 (45 dakikalık bölüm 2 saniyede) henüz telefonda ölçülmedi.

"Uçtan uca" = `integration_test/app_test.dart`: Android emülatöründe, Firebase emülatörü ve **gerçek
`firestore.rules`** ile. Birim testleri sahte Firestore kullanır ve kuralları bilmez.
