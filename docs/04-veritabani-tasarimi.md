# 04 - Veritabanı Tasarımı (Cloud Firestore)

Firestore ilişkisel değildir; ders duyurusundaki "tablo" yerine **koleksiyon** kullanılır.
İlişkiler, doküman içindeki kimlik alanlarıyla (yabancı anahtar gibi) ve **bileşik doküman
kimlikleriyle** kurulur. Bileşik kimlik (`{a}_{b}`), "bu ikili tek olsun" kuralını (benzersizlik)
veritabanı düzeyinde sağlar ve güvenlik kurallarının `exists()` ile ilişkiyi tek okumayla
doğrulamasına izin verir.

Toplam **22 koleksiyon**. Hepsi kök düzeyde (alt koleksiyon yok): öğretmen raporu gibi sorgular
ve güvenlik kuralları böyle daha sade.

## Genel kurallar
- Zaman alanları `Timestamp` (sunucu zamanı: `FieldValue.serverTimestamp()`).
- Her koleksiyonda kurallar `keys().hasOnly([...])` ile alan listesini sınırlar: beklenmeyen alan
  (örn. altyazı metni) yazılamaz. **Telif kuralı backend'de de korunur.**
- Alan adları yalnızca `lib/models/` içinde yazılır.
- CEFR seviyeleri: `A1 A2 B1 B2 C1 C2 UNKNOWN`.

## Koleksiyonlar

| # | Koleksiyon | Doküman kimliği | Amaç |
|---|---|---|---|
| 1 | `users` | `{uid}` | Profil, rol, aktiflik |
| 2 | `roles` | `{roleId}` | Merkezi rol–yetki matrisi |
| 3 | `invite_codes` | `{6 haneli kod}` | Sınıfa katılma / veli bağlama kodları |
| 4 | `classes` | otomatik | Öğretmenin sınıfı |
| 5 | `class_members` | `{classId}_{studentId}` | Sınıf–öğrenci ilişkisi (çoka çok) |
| 6 | `observer_links` | `{observerId}_{studentId}` | Veli–öğrenci ilişkisi |
| 7 | `shows` | otomatik | Dizi / film / metin koleksiyonu |
| 8 | `episodes` | otomatik | Bölüm: sayılar ve seviye dağılımı (metin YOK) |
| 9 | `episode_words` | `{episodeId}_{lemma}` | Bölümdeki kelimeler ve geçiş sayısı |
| 10 | `lexicon` | `{lemma}` | Ortak sözlük: kelimenin CEFR seviyesi |
| 11 | `translations` | `{lemma}_{lang}` | Ortak çeviriler |
| 12 | `known_words` | `{uid}_{lemma}` | Öğrencinin bildiği kelimeler |
| 13 | `saved_words` | `{uid}_{lemma}` | Öğrencinin kartları + tekrar zamanlaması |
| 14 | `review_logs` | otomatik | Her tekrar cevabı (değiştirilemez geçmiş) |
| 15 | `episode_progress` | `{uid}_{episodeId}` | Öğrencinin bölüm ilerlemesi |
| 16 | `assignments` | otomatik | Öğretmenin sınıfa verdiği ödev |
| 17 | `assignment_progress` | `{assignmentId}_{studentId}` | Öğrencinin ödev ilerlemesi |
| 18 | `notifications` | otomatik | Kullanıcı bildirimleri |
| 19 | `user_settings` | `{uid}` | Günlük hedef, tema |
| 20 | `daily_stats` | `{uid}_{yyyy-mm-dd}` | Günlük çalışma özeti (rapor ekranları) |
| 21 | `word_packs` | otomatik | Öğretmen/admin kelime paketleri |
| 22 | `audit_logs` | otomatik | Yönetim işlemleri kaydı (değiştirilemez) |

## Alanlar

### 1. `users/{uid}`
| Alan | Tür | Not |
|---|---|---|
| `email` | string | Auth'taki e-postayla aynı olmalı (kural) |
| `displayName` | string | 2–60 karakter |
| `role` | string | `admin` / `teacher` / `student` / `observer` |
| `active` | bool | `false` ise kurallar her şeyi reddeder |
| `level` | string? | Öğrencinin tahmini CEFR seviyesi |
| `createdAt`, `updatedAt` | timestamp | |

### 2. `roles/{roleId}`
| Alan | Tür | Not |
|---|---|---|
| `name` | string | Ekranda görünen ad ("Öğretmen") |
| `perms` | map<string, list<string>> | Koleksiyon adı → izinli işlemler, örn. `{"episodes": ["c","r","u","d"]}` |

Tohum veri: `firebase/seed/roles.json`. Kurallar `perms`'i okur (`can(modül, işlem)`), uygulama menüleri de.

### 3. `invite_codes/{code}`
`type` (`class` | `observer`), `targetId` (classId ya da öğrenci uid), `ownerId`, `label` (sınıf adı ya da öğrenci adı:
kodu giren kişi neye katıldığını önceden görsün), `createdAt`. Var olan kodun üstüne yazmak kuralda reddedilir.

### 4. `classes`
`name`, `teacherId` → users, `createdAt`.

### 5. `class_members/{classId}_{studentId}`
`classId` → classes, `studentId` → users, `studentName` (rapor için kopya), `code` (katılırken kullanılan kod), `joinedAt`.

### 6. `observer_links/{observerId}_{studentId}`
`observerId` → users, `studentId` → users, `studentName`, `code`, `createdAt`.

### 7. `shows`
`title`, `kind` (`series` | `movie` | `text`), `ownerId` → users, `createdAt`.

### 8. `episodes`
`showId` → shows, `ownerId` → users, `title`, `season`, `number`, `sentenceCount`, `tokenCount`,
`uniqueLemmas`, `levelCounts` (map seviye→sayı), `createdAt`. **`text`/`sentences` alanı yoktur.**

### 9. `episode_words/{episodeId}_{lemma}`
`episodeId` → episodes, `lemma`, `count`, `level`.

### 10. `lexicon/{lemma}`
`lemma`, `level`, `pos` (isim, fiil...).

### 11. `translations/{lemma}_{lang}`
`lemma` → lexicon, `lang` (`tr`), `text`, `source` (`seed` | `manual`), `updatedBy` → users, `updatedAt`.

### 12. `known_words/{uid}_{lemma}`
`userId`, `lemma`, `createdAt`.

### 13. `saved_words/{uid}_{lemma}`
`userId`, `lemma`, `episodeId?`, `translation`, `state` (`new|learning|review|relearning`),
`due`, `intervalDays`, `ease`, `reps`, `lapses`, `step`, `startedOn?`, `createdAt`, `updatedAt`.
Zamanlama alanları VocabTV `scheduler.js` ile aynı anlamdadır. `due` **metindir** (tekrar kartında `YYYY-MM-DD`,
öğrenme kartında `YYYY-MM-DDTHH:MM:SS`, yeni kartta null). `startedOn`: kartın ilk cevaplandığı gün; günlük yeni
kart sınırı (20) bununla sayılır.

### 14. `review_logs`
`userId`, `lemma`, `rating` (1 Tekrar, 2 Zor, 3 İyi, 4 Kolay), `intervalDays`, `reviewedAt`.

### 15. `episode_progress/{uid}_{episodeId}`
`userId`, `episodeId`, `knownCount`, `totalCount`, `done`, `lastOpenedAt`.

### 16. `assignments`
`classId` → classes, `teacherId` → users, `episodeId` → episodes (öğretmenin **kendi** bölümü), `title`, `dueAt`,
`createdAt`. Kelime paketinden verilen ödevde paket önce öğretmenin bir bölümüne dönüştürülür
(`episodes/pack_{packId}_{uid}` + `episode_words`); bu bölümler kütüphanede gösterilmez.

### 17. `assignment_progress/{assignmentId}_{studentId}`
`assignmentId`, `classId`, `studentId`, `percent` (0–100), `completedAt?`, `updatedAt`.

### 18. `notifications`
`userId` (alıcı), `fromId`, `type` (`assignment|link|role|system`), `title`, `body`, `read`, `createdAt`.

### 19. `user_settings/{uid}`
`dailyGoal` (5–200), `theme` (`system|light|dark`), `reminderHour?`.

### 20. `daily_stats/{uid}_{yyyy-mm-dd}`
`userId`, `date`, `reviews`, `correct`, `newWords`.

### 21. `word_packs`
`title`, `level`, `ownerId`, `lemmas` (list, en fazla 500), `createdAt`.

### 22. `audit_logs`
`actorId`, `action` (`role_change|deactivate|lexicon_edit|...`), `targetPath`, `details`, `at`.

## İlişki şeması
```mermaid
erDiagram
  users ||--o{ classes : "ogretmen olarak"
  classes ||--o{ class_members : ""
  users ||--o{ class_members : "ogrenci olarak"
  users ||--o{ observer_links : "veli / ogrenci"
  invite_codes }o--|| classes : "type=class"
  invite_codes }o--|| users : "type=observer"
  users ||--o{ shows : sahip
  shows ||--o{ episodes : ""
  episodes ||--o{ episode_words : ""
  lexicon ||--o{ episode_words : "lemma"
  lexicon ||--o{ translations : ""
  users ||--o{ known_words : ""
  users ||--o{ saved_words : ""
  users ||--o{ review_logs : ""
  saved_words ||--o{ review_logs : "lemma"
  users ||--o{ episode_progress : ""
  episodes ||--o{ episode_progress : ""
  classes ||--o{ assignments : ""
  episodes ||--o{ assignments : ""
  assignments ||--o{ assignment_progress : ""
  users ||--o{ notifications : alici
  users ||--|| user_settings : ""
  users ||--o{ daily_stats : ""
  users ||--o{ word_packs : sahip
  users ||--o{ audit_logs : yapan
  roles ||--o{ users : "role"
```

## Veri bütünlüğü
- Bileşik kimlikler tekrar eden ilişkiyi engeller (aynı öğrenci aynı sınıfa iki kez katılamaz).
- Kurallar yabancı anahtarları doğrular: ödev oluşturan öğretmen sınıfın sahibi mi (`get(classes/..)`),
  katılım kodu bu sınıfın mı, `episode_words` yazan bölümün sahibi mi.
- `review_logs` ve `audit_logs` yalnızca eklenir; güncelleme/silme kuralda kapalı.
- Silme zinciri (sınıf silinince üyeler, ödevler) Cloud Functions olmadığı için istemcide toplu
  yazma (`WriteBatch`) ile yapılır — planlı, `modules/sinif-ve-odev.md`.

## Dizinler (planlı)
`firebase/firestore.indexes.json`: `assignments(classId, dueAt)`, `review_logs(userId, reviewedAt desc)`,
`notifications(userId, createdAt desc)`, `daily_stats(userId, date)`.
