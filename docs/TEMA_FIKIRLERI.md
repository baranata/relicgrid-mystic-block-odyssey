# Temalar ve taş kaplamaları: fikir listesi

**Karar (7 Aralık 2026):** Varsayılan taş görünüşü **C · Kesme taş**. **B · Dolgun** ve **A · Klasik rün**
çöpe gitmiyor; mağazada satılan **taş kaplaması** olacaklar. Farklı temalar da eklenecek.

## İki ayrı satış kalemi

Bugün mağazadaki temalar yalnızca **renk paleti** (zemin, kart, yazı, taş renkleri). Yeni sistemde iki kalem olur:

1. **Tema** (renk ve zemin): bugünkü 8 tema + yenileri.
2. **Taş kaplaması** (taşın şekli ve dokusu): Kesme taş (bedava), Dolgun, Klasik rün + yenileri.

Oyuncu ikisini ayrı seçer: örneğin "Buzul Rünü" teması ile "Dolgun" taşlar. Kod tarafında bu kolay,
çünkü taş çizimi zaten `PieceLibrary.block_style` ile ayrı. Bu, Grup 15'teki "altın harcanacak
tekrarlanabilir yer" (15.3) maddesini de karşılar.

Kurallar: kaplamalar yalnızca görünüş. Oyuna avantaj yok. Renk körü modunda her kaplamada semboller çıkmaya devam eder.
Taşlar her temada birbirinden ayırt edilebilir kalmalı (her kaplama otomatik kontrastla test edilir).

## Taş kaplaması fikirleri

| # | Ad | Görünüş | Fiyat önerisi |
|---|---|---|---|
| K1 | **Kesme taş** | Bugünkü varsayılan | Bedava |
| K2 | **Dolgun** | Şeker gibi yuvarlak, parlak (12b'deki B) | 1500 |
| K3 | **Klasik rün** | Ortasında rün işareti olan eski görünüş (12b'deki A) | 1500 |
| K4 | **Kristal** | Yarı saydam cam, içinden ışık geçer, kenarda parıltı | 2500 |
| K5 | **Çini** | İznik çinisi gibi; her taşta küçük lale/karanfil deseni, beyaz sır | 3000 |
| K6 | **Altın varak** | Koyu taş üstünde ince altın çerçeve ve hafif yaldız | 3000 |
| K7 | **Oyma ahşap** | Sıcak ahşap, kenarda oyma çizgi | 2000 |
| K8 | **Neon rün** | Koyu taş, rün çizgileri neon gibi yanar (koyu temalarla güzel) | 2500 |
| K9 | **Lav** | Kararmış taşın çatlaklarından turuncu ışık sızar | 3000 |
| K10 | **Mozaik** | Her taş 4 küçük karo; antik zemin mozaiği | 2000 |

## Yeni tema fikirleri (renk ve zemin)

| # | Ad | Duygu | Not |
|---|---|---|---|
| T1 | **Kapadokya Gün Doğumu** | Pembe-turuncu gökyüzü, bej peribacası tonları | Türk oyuncuya tanıdık, dünyaya da özgün |
| T2 | **Lale Bahçesi** | Açık yeşil zemin, lale kırmızısı ve pembe | Bahar sezonu teması olarak da kullanılabilir |
| T3 | **Gece Çarşısı** | Lacivert zemin, sıcak fener ışıkları, bakır | Koyu tema sevenler için |
| T4 | **Ege Mavisi** | Beyaz badana ve deniz mavisi | Ferah, göz yormayan |
| T5 | **Kayıp Orman Tapınağı** | Yosun yeşili, sarmaşık, eski taş | Zümrüt Tapınak'tan daha koyu ve "macera" |
| T6 | **Çöl Kervanı** | Kum, terrakota, akşam moru | |
| T7 | **Kuzey Işıkları** | Koyu zemin, yeşil-mor akan ışık | Hafif animasyonlu arka plan |
| T8 | **Kar Küresi** (sezonluk) | Kar beyazı, kırmızı, çam yeşili | Yılbaşı dönemi, sınırlı süre |
| T9 | **Mistik Kütüphane** | Eski kâğıt, mürekkep, mum ışığı | Oyunun "kalıntı" hikâyesine uyar |
| T10 | **Gün Batımı Retro** | Mor-turuncu gradyan, 80'ler havası | Genç kitle |

## Paket fikirleri (tema + kaplama birlikte)

- **Osmanlı Sarayı**: Yakut Saray teması + Çini taşlar
- **Volkan**: Obsidyen Altın teması + Lav taşlar
- **Kristal Mağara**: Buzul Rünü teması + Kristal taşlar

Paket, ikisini ayrı almaktan %20 ucuz olur. Premium sezon kartında her sezon bir kaplama ödül olabilir
(oyuncuyu sezona bağlar).

## Reklam kilometre taşı hediyeleri

Proje sahibinin fikri (7 Aralık): toplam izlenen reklam sayısı arttıkça özel hediyeler. Bugünkü `AdManager.AD_MILESTONES`
5–200 reklam arasında altın, kalıcı altın bonusu ve günlük bedava güçlendirici veriyor. Öneri, bu listeye özel görünüşler eklemek:

- 25 reklam: **Dolgun** taş kaplaması
- 125 reklam: **Gece Çarşısı** teması
- 250 reklam: yalnızca bu yoldan açılan **Altın varak** kaplaması

Bu ödüller satılık da olabilir. Reklam izleyen oyuncu onları bedavaya, ödeyen oyuncu hemen alır.

## Uygulama sırası önerisi

1. Altyapı: mağazada "Taş" sekmesi, seçim ve kayıt, önizleme (taşlar tahtada nasıl görünür)
2. Hazır olan iki kaplama: Dolgun ve Klasik rün
3. Kod ile çizilebilen yeni kaplamalar: Kristal, Neon rün, Mozaik, Altın varak
4. Yeni temalar: önce T1 Kapadokya, T2 Lale, T3 Gece Çarşısı
5. Desen isteyen kaplamalar (Çini, Lav, Oyma ahşap): görsel üretimi gerekebilir

Fiyatlar öneri. Fiyatlar ve sezon kartı ödülleri proje sahibinin onayıyla kesinleşir (Grup 15 ile birlikte).
