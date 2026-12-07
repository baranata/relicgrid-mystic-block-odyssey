# Grup 12b: bloklar, hedefler, mücevherler (karar sayfası)

Bu PR oyuncunun sevmediği şeyleri çıkarıp Macera'yı Block Blast tarzı hedeflere taşıyor.
Aşağıdaki kararların çoğu uygulandı; **taş görünüşü** proje sahibinin seçimini bekliyor.

## 1. Neler değişti

| Konu | Önce | Şimdi |
|---|---|---|
| Engeller (çatlak taş, buz, mühür) | Macera, Günlük ve Özel Sonsuz'da | **Hiçbir modda yok** |
| Merdiven ve çapraz parçalar | Havuzda (5 şekil) | **Çıkarıldı** |
| Artı, U, büyük T | Ağırlık 4 | Ağırlık 2; Normal Sonsuz'da hiç gelmez |
| Bej "taş" rengi | Parça renklerinden biri | Yerine **Mercan** (turuncu). Eski kayıtlar için palet duruyor |
| Macera hedefleri | Puan + engel kırma | **Puan, satır temizleme, mücevher toplama** ve 40'tan sonra ikili hedefler |
| Mücevher | Yok | Mücevher hedefli bölümlerde parçaların bir taşı mücevher taşır; satırı temizleyince toplanır |
| Günlük bulmaca | Puan + 10-13 engel | İki hedef (puan+mücevher, satır+mücevher ya da satır+puan) |
| Özel Sonsuz | Engeller + dinamik engeller | Engelsiz; her oyunda farklı tahta şekli (5 şekil), 2 rün taşı |
| Tepsi | Buzlu/bombalı parça gelebiliyordu | Gelmez (yıldırım kaldı) |
| Kurtarıcı parça | 1 satır temizleyeni seçiyordu | %60 ihtimalle **2+ satır** temizleyeni seçer (çoklu temizleme anı daha sık) |
| Öğretici 3-6 | Engel kırma | 3: mücevher, 4: satır hedefi, 5: ikili hedef, 6: güçlendiriciler |

### Ölçüm sırasında bulunan açık (düzeltildi)
Engeller kalkınca **Sekizgen** tahtanın 4 hücrelik kenar satırı boş tahtada tek 1x4 parçayla
doldurulabiliyordu. Bu "tahta temizlendi" sayılıp 1500 puan + 40 altın veriyordu (bot bazı puan
bölümlerini 2-3 hamlede bitirdi). Artık tahta temizleme ödülü için en az **10 taş** patlamalı
(`GridBoard.ALL_CLEAR_MIN_CELLS`). Ödül miktarları değişmedi.

## 2. Hedef ayarı (zorluk gösterilmez)

Her bölümün "tasarım hamlesi" 18'den (bölüm 7) 45'e (bölüm 200) çıkar; her 10. bölüm %10 daha uzun.
Hedefler bu hamle sayısı ve botla ölçülen hamle başı kazançla hesaplanır (`LevelGenerator.GOAL_TUNING`):
hamle başına 85→145 puan, 0.38 satır, 0.31 mücevher; ikili hedefte her biri %80.

Yıldız hamleleri (`STAGE_PAR_BASE`) yeni bölümlerde açgözlü botla yeniden ölçüldü (bölüm başına 20 oyun).

## 3. Önce / sonra (açgözlü bot)

Açgözlü bot (her hamlede o anki en iyi yeri seçer; sıradan bir oyuncudan iyi, usta bir oyuncudan kötü).
"Önce" = Grup 12 sonu, "Sonra" = bu PR.

| Ölçüm | Önce | Sonra |
|---|---|---|
| Macera kazanma (bot) | %94 (26 örnek bölüm × 10 oyun); **kayıpların hepsi engelden** | %98,7–100 (194 bölüm × 20 oyun) |
| Macera bölüm uzunluğu (ortanca hamle) | 6 ile 133 arası, düzensiz | 7-20: 17 · 21-50: 20 · 51-100: 23 · 101-150: 30 · 151-200: 34 |
| Günlük bulmaca kazanma | 24/28 (4 kayıp engelden) | 28/28; ~%55'i üç yıldız |
| Normal Sonsuz: oyun uzunluğu (ort./ortanca hamle) | 107 / 74 | 122 / 101 |
| Normal Sonsuz: çoklu satır (temizleyen hamlelerin) | %2,4 | **%6,0** |
| Özel Sonsuz: oyun uzunluğu (ort./ortanca) | 92 / 71 | 167 / 170 |
| Özel Sonsuz: çoklu satır | %2,6 | %4,8 |

Yıldızlar: ilk bölümlerde cömert (bot çoğunlukla 3 yıldız), son bölümlerde 3 yıldız ustalık ister
(bölüm 180-200'de açgözlü bot 2 yıldız alıyor). Bu, eski yıldız düzeniyle aynı mantık.
Öğreticilerde 3 yıldız için tahmini hamlenin 2 katı (en az 12) verilir.

Ölçüm komutları: `tools/bot_sim.gd` (bölüm: `mode=campaign stage=N bot=greedy games=20`,
günlük: `mode=daily realseed=1`). Araçlar `user://_tools/` klasörüne yazar, gerçek kayda dokunmaz.

## 4. Taş görünüşü: **C seçildi** (7 Aralık 2026)

B ve A mağazada taş kaplaması olarak satılacak: `docs/TEMA_FIKIRLERI.md`.

![Taş görünüşü karşılaştırma](screenshots/12b/tas_gorunusu_karsilastirma.png)

- **A · Klasik**: bugünkü görünüş, taşın ortasında rün işareti.
- **B · Dolgun**: yuvarlak, şekerleme gibi parlak taşlar; rün yok (yalnızca rün taşlarında).
- **C · Kesme taş**: kenarları kesilmiş, ışık alan yüzeyli taşlar; rün yok. **Şu an varsayılan bu.**

Seçim tek satır: `PieceLibrary.block_style` (0 = A, 1 = B, 2 = C). Renk körü modunda her renkte ayrı
sembol çıkmaya devam eder.

## 5. Proje sahibine sorular

1. Taş görünüşü A, B mi C mi?
2. Artı/U/büyük T: Macera'da seyrek kalsın mı, tamamen mi çıksın?
3. Normal Sonsuz'da bu üç şekil hiç gelmiyor. Böyle kalsın mı?

## 6. Ekran görüntüleri

Bölüm 30 (satır + mücevher hedefi), Türkçe ve İngilizce; aynı bölümde kayıp ekranı ("Hedefe kalan: 7 satır · 6 mücevher").

| TR | EN | Kayıp |
|---|---|---|
| ![](screenshots/12b/hud_s30_tr.png) | ![](screenshots/12b/hud_s30_en.png) | ![](screenshots/12b/lose_s30_tr.png) |
