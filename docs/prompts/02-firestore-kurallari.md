# Prompt 02 - Firestore güvenlik kuralları, rol tohum verisi, kural testleri

- **Tarih:** 2026-12-22
- **Araç / model:** Claude Code (Claude Opus 5.5)
- **Dayandığı belgeler:** 04 (22 koleksiyon, alanlar), 06 (yetki matrisi, özel durumlar)
- **Gereksinimler:** FR-02, FR-07, FR-11 … FR-13, FR-41, FR-51, FR-71, NFR-01, NFR-02
- **Beklenen çıktı:** `firebase/firestore.rules`, `firebase/seed/roles.json`, emülatör ayarı, Node kural testleri, tohum betiği

## Prompt
```
docs/04 ve docs/06'yı oku ve firebase/ klasörünü kur:

1. firebase.json + .firebaserc: proje demo-vocabtv-ders; emülatörler auth 9099, firestore 8080, ui 4000.
   Gerçek proje kimliği ya da anahtar YAZMA (repo public).
2. seed/roles.json: docs/06'daki matrisin birebir aynısı: {roleId: {name, perms: {koleksiyon: ["c","r","u","d"]}}}.
3. firestore.rules (rules_version 2):
   - Yardımcılar: signedIn, me (users/{uid}), active (profil var ve active==true), role, can(koleksiyon, işlem)
     (roles/{role}.perms okunur; yoksa false), owns(field).
   - 22 koleksiyonun her biri için docs/06 matrisi + sahiplik/ilişki sütunu. Varsayılan: her şey kapalı.
   - Her create/update'te keys().hasOnly([...]) ile alan listesi (docs/04). episodes'ta metin alanı olamaz.
   - users: kayıt özel kuralı; kullanıcı yalnızca displayName/level/updatedAt değiştirir; admin yalnızca role/active/updatedAt
     değiştirir ve kendi kaydında bunu yapamaz.
   - invite_codes: get herkese (aktif), list yalnızca sahibine; class kodu yalnızca sınıfın öğretmeni, observer kodu
     yalnızca öğrencinin kendisi için.
   - class_members ve observer_links: kod get() ile doğrulanır; doküman kimliği {a}_{b} biçimine uymalı.
   - review_logs ve audit_logs: güncelleme/silme yok.
   - notifications: alıcı yalnızca read alanını değiştirir.
4. tests/rules.test.mjs (node:test + @firebase/rules-unit-testing): roller tohumlanmış emülatörde
   en az şu durumlar: kendine admin rolüyle kayıt reddi, öğrenci rolünü yükseltemez, admin başkasının rolünü değiştirir,
   admin kendi rolünü değiştiremez, pasif kullanıcı okuyamaz, başkasının known_words'ünü okuma reddi,
   bağlı veli okur ama yazamaz, bağlı olmayan veli okuyamaz, geçerli kodla sınıfa katılma, yanlış kodla reddi,
   episodes'a text alanı reddi, audit_logs güncelleme reddi, öğrenci roles değiştiremez, bildirimde read dışı alan reddi.
   npm test komutu firebase emulators:exec ile çalışsın.
5. seed/seed.mjs: firebase-admin ile emülatöre roller + örnek admin/öğretmen/öğrenci/veli hesapları
   (şifreler sadece emülatör için, README'de yazılı).
```

## İnceleme notları (insan)
- Bkz. `09-prompt-kaydi.md`.
