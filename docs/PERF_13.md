# Grup 13: performans

Hedef: cihazda kare süresi p95 ≤ 20 ms ve "Oyna"ya basınca donma olmaması. Ölçümler masaüstünde
(Windows) yapıldı. Bu bilgisayarda süreler ±%50 oynadığı için mümkün olan yerde cihazdan bağımsız
sayılar (tarama sayısı) da verildi. Cihazda son doğrulama `docs/CIHAZ_TESTI.md` ile yapılmalı.

## 1. Kayıtlar artık oyun karesini bekletmiyor

Bir Macera bölümünde 14 hamlede diske yazılanlar (ölçüm): oyun kaydı 13 kez (her hamle), ana kayıt
6 kez, günlük görevler 5 kez. Her biri masaüstünde ~15–18 ms; süre JSON'dan değil dosya
yeniden adlandırmadan geliyor (güvenli kayıt için `.tmp → asıl → .bak`).

**Değişiklik:** ertelenmiş kayıtlar arka plan iş parçacığında yazılıyor (`BoardSaveManager`,
`GameState`, `DailyQuests`; ortak yardımcı `scripts/AsyncSaveWriter.gd`).

| | Önce | Sonra |
|---|---|---|
| Hamle sonrası kaydın oyun karesine maliyeti | ~16 ms | **~0,01 ms** |

Veri güvenliği kuralları (testli, `tests/test_group13.gd`):
- Aynı dosyaya aynı anda tek yazma; yazma sürerken gelen yeni kayıt sırada bekler, eski veri yeniyi ezmez.
- Anlık kayıt, okuma, silme ve "DEVAM ET" listesi önce süren yazmanın bitmesini bekler.
  (Silinen bölüm kaydı geri gelmez.)
- Uygulama arka plana giderken / kapanırken her şey eşzamanlı olarak diske yazılır.
- Yazılamayan kayıt eskisi gibi kuyrukta kalır ve 2 sn sonra yeniden denenir.
- JSON girintisiz yazılıyor (~%15 küçük dosya); eski girintili kayıtlar aynen okunur.

## 2. Oyun sahnesi açılışta arka planda yükleniyor

`GameScene.tscn` ilk yüklemede büyük betikleri derlediği için ~1,1 sn sürüyordu. Oyuncu menüden
"Oyna"ya bastığında ekran bu kadar donuyordu.

**Değişiklik:** `scripts/ScenePreloader.gd` oyun açılır açılmaz sahneyi arka planda yükler.

| | Önce | Sonra (menüde birkaç saniye geçtikten sonra) |
|---|---|---|
| GameScene yükleme | ~1100 ms | **~0 ms** |
| Sahneyi kurma (_ready) | ~60 ms | ~60 ms (değişmedi) |

Oyuncu yükleme bitmeden basarsa, kalan kısmı bekler (iki kez yüklenmez).

## 3. Tepsi yenileme: aynı hesap tekrar yapılmıyor

Tepsi planlayıcı aday setleri denerken aynı tahtadan başlayan ilk 1–2 yerleştirmeyi tekrar tekrar
hesaplıyordu. Artık bir plan içinde saklanıyor. **Sonuç birebir aynı**: test, önbellekli ve
önbelleksiz planlayıcının 180 tepside aynı parçaları verdiğini doğrular.

| Tek parça taraması / tepsi | Önce | Sonra |
|---|---|---|
| Özel Sonsuz, boş tahta | 189 | 156 |
| Macera 60, boş tahta | 226 | 183 |
| %35 dolu | 67–100 | 63–89 |

Boş tahtada tepsi yenileme hâlâ masaüstünde 30–40 ms sürüyor. Bu yalnızca bölüm başında (yükleme
sırasında) ve tahta tamamen temizlendiğinde (kutlama animasyonu sırasında) oluyor. Daha büyük kazanç
için planlayıcının taramasını bit tabanlı yeniden yazmak gerekir; denenen basit hızlandırmalar ölçümde
fark yaratmadı ve geri alındı.

## 4. Dokunulmayanlar

- Ana menünün kare başı çizimi: `MainMenu.gd` şu an Antigravity'nin PR #8'inde, çakışmasın diye dokunulmadı.
- Tahta (`GridBoard`) kare başı işi: sabit katman zaten önbellekli. Ölçümde kare süreleri sorunsuz.

## Ölçüm araçları

- `tools/perf_save.gd`: kayıt süreleri ve hamle sonrası kaydın kare maliyeti.
- `tools/perf_refill.gd`: tepsi yenileme süresi, tarama sayısı ve sonuç imzası.
