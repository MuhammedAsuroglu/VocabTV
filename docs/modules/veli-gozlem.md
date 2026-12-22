# Modül: Veli / Gözlemci

**Gereksinimler:** FR-50, FR-51 · **Prompt:** planlı (`prompts/08-veli.md`) · **Durum:** Kurallar bitti, ekranlar planlı

## Amaç
Velinin, öğrencinin verdiği kodla ona bağlanıp ilerlemesini **salt okunur** görmesi.

## Akış
1. Öğrenci Profil → "Veli kodu oluştur" → `invite_codes/{kod}` (`type: observer`, `targetId: kendi uid`).
2. Veli "Öğrenci bağla" → kodu girer → `observer_links/{veliUid}_{öğrenciUid}` (kural kodu doğrular).
3. Veli öğrenci sayfasında: günlük tekrar grafiği (`daily_stats`), bilinen kelime sayısı, ödev yüzdeleri.
4. Öğrenci Profil'de bağlı velileri görür ve bağlantıyı kaldırabilir.

## Yetki
Veli hiçbir koleksiyona öğrenci adına yazamaz (matris 06). Okuma yalnızca bağlantı varsa (`exists(observer_links/...)`).

## Test senaryoları
Bağlantısız veli öğrencinin `daily_stats`'ını okuyamaz; bağlı veli okur ama yazamaz; öğrenci bağlantıyı silebilir (kural).
