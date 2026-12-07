# RelicGrid — Play Store'a giden yol haritası

Başlangıç: 4. tur iç değerlendirme (6 bağımsız ajan, botla oynayarak ve ölçerek), **genel 7,2**.

| Alan | Şimdi | Tur 5 hedefi | Yayın hedefi |
|---|---|---|---|
| Oynanış | 7,6 | 8,0 | 8,0+ |
| İlk deneyim ve geri dönüş | 7,7 | 8,0 | 8,2+ |
| Kod | 7,4 | 8,0 | 8,0+ |
| Arayüz | 7,2 | 8,0 | 8,2+ |
| Performans | 6,9 | 7,8 | 8,0 (telefonda ölçülmüş) |
| Gelir ve ekonomi | 6,3 | 7,3 | 7,5+ |
| **Genel** | **7,2** | **≥ 7,8, hiçbir alan < 7,3** | **≥ 8, hiçbir alan < 7,5** |

## "Hoşumuza gidecek sonuç" ne demek

Yayından önce şunların hepsi doğru olmalı:
- İç değerlendirmede genel puan ≥ 8 ve hiçbir alan 7,5'in altında değil. Dış değerlendirmede (ChatGPT) ≥ 9.
- Gerçek orta seviye bir Android telefonda oyun sırasında kare süresi p95 ≤ 20 ms, p99 ≤ 33 ms. Oyun ekranı 2 saniyeden kısa sürede açılıyor.
- Kapalı testte çökme yok. 1. gün geri dönüş ≥ %35 (bu tür oyunlar için iyi bir başlangıç).
- Ekranda tek bir bozuk Türkçe harf ya da karışık dil yok.

## Değişmeyen kurallar (her grupta geçerli)
- Revive yalnızca ödüllü reklamla.
- Oyun ortası reklam her modda açık. Reklam sıklığı baskı sistemiyle belirleniyor.
- Reddedilen ödüllü teklifin hemen ardından zorunlu reklam yok.
- Reklam izlemeli günlük görev yok.
- A/B atamaları rastgele.
- Zorluk oyuncuya gösterilmez.
- Gizli haksızlık yok.

⚖️ işaretli maddeler fiyat, zorluk veya A/B'ye dokunur. Bunlar **proje sahiplerinin onayı olmadan yapılmaz**.

---

## Aşama 1 — Sağlam temel (tur 5'e kadar)

### Grup 12: Test güveni ve kalan hatalar · Kod 7,4 → 8,0
- Testler ayrı bir kayıt klasörü kullanacak ve her test başında sıfırlanacak. Geliştiricinin kendi ilerlemesi silinmeyecek; sıra bağımlılığı kalkacak.
- Geçici klasördeki eski testler depoya taşınacak. `tests/run_all` tek komutla çalışacak. PR'daki test sayısı gerçek sayıyla düzeltilecek.
- Yarım oyun kaydı tip güvenli olacak (`GameScene.gd:749`, `SafeSave.as_int/as_float`). Bozuk alan devam etmeyi yarıda kesmeyecek.
- Saat kazayla ileri alındığında ücretli Premium sezon kartı kaybolmayacak.
- Hediye Çarkı ödülü kalıcı kayıtla verilecek: çark çevrilmeden uygulama kapanırsa ödül sonra verilecek.
- İşlem kimliği listesinin sınırı 200'den 1000'e çıkacak.
- Eskimiş yorumlar düzeltilecek (`late_pressure` açıklaması).

### Grup 12b: Bloklar — oyuncunun seveceği hale getirme ⚖️ (proje sahibinin isteği, öncelikli)
Proje sahibinin geri bildirimi: tahtadaki engeller (buzlu kalıntı, çatlak taş, lanetli mühür, bomba vb.) ve bazı parça şekilleri oyun deneyimini sıkıyor.
- **Sinir bozucu parçalar çıkarılacak:** merdiven (`steps_5`) ve çapraz parçalar (`diag_2_a/b`, `diag_3_a/b`). Kalan "garip" şekiller (`plus_5`, `u_up/u_down`, `big_t`) tek tek ölçülüp karar sayfasına konacak.
- **Engeller kaldırılacak ya da büyük ölçüde azaltılacak.** Kapsam kararı: Macera, Günlük bulmaca, Özel Sonsuz. Macera hedefleri engellere bağlı ("Engel 0/3"), bu yüzden engelsiz bölümlerin hedefleri (puan, satır, hamle) yeniden kurulacak ve yıldız sınırları bot ile yeniden ölçülecek.
- **Oyuncu sevsin:** Parça dağılımı daha "temiz" hissettirecek: düz çubuklar, kareler, L ve T ağırlıklı. Kurtarıcı parça 2+ satır temizlemeye yönelecek. Her set yine çözülebilir kalacak, gizli haksızlık olmayacak.
- **Kanıt:** Önce/sonra bot ölçümü yapılacak: hamle sayısı, satır temizleme, kombo, çoklu temizleme sıklığı, Macera kazanma ve 3 yıldız oranları. Zayıf oyuncu daha rahat etmeli; ustalık hâlâ yıldız ve rekorla ödüllenmeli.
- Testler, karar sayfası ve ekran görüntüleriyle PR.

### Grup 13: Performans · Performans 6,9 → 7,8
- Tahta her hamlede bir kez çizilecek: animasyon bitişindeki ikinci tam çizim kalkacak, yalnızca değişen hücreler yenilenecek.
- Tepsi yenileme hızlanacak. BlockSpawner ile PieceTray aynı kontrolü iki kez yapıyor; tek kontrole inecek. Hedef: Grup 10 öncesi süre (~12–15 ms, PC).
- Kayıt daha hafif olacak:
  - Eski dosya her yazmada yeniden ayrıştırılmayacak.
  - Yarım oyun kaydı tur sonunda yazılacak.
  - Mümkünse kayıt arka iş parçacığında yapılacak.
- Oyun ekranı ana menüdeyken arka planda yüklenecek. Mağaza ihtiyaç olunca yüklenecek.
- Gereksiz her-kare işler kesilecek: ana menüdeki 3 tuval, `GridBoard._process` taraması, harita çizim çağrıları (645).
- Her adım ölçülecek ve oynanışın değişmediği bot simülasyonuyla kanıtlanacak.

### Grup 14: Arayüz cilası · Arayüz 7,2 → 8,0
- Zafer yıldızları: kazanılanlar dolu ve sırayla "pop" animasyonuyla gelecek, kazanılmayanlar soluk dış çizgi kalacak.
- Hedef çubuğu 6–8 px olacak. Fever satırının yeri baştan ayrılacak, böylece oyun ortasında tahta küçülmeyecek.
- Günlük ödüldeki bozuk "Döndür" ikonu düzeltilecek. Güçlendirici şeridi koyulaşacak, etiketler büyüyecek.
- Kayıp ve zafer ekranında düğme sırası belirginleşecek: ana iş (TEKRAR / SONRAKİ) birincil, 2X ALTIN ikincil. Değeri 0 olan kutu gizlenecek.
- Normal Sonsuz'a "SONSUZ ∞" başlığı, kupaya "EN İYİ" etiketi eklenecek.
- Uçan puan yazılarına dış çizgi gelecek. Kaydırma çubukları tema renginde olacak.
- Belirsiz kısaltmalar açılacak ("10S", "RÜN x1.25"). Uzun ekranda ana menünün ortası doldurulacak.
- Öğretici adımlarda puan gizlenecek.
- Lig ve klan sekmelerine "alınacak ödül var" rozeti gelecek.

### Grup 15: Ekonomi ⚖️ · Ekonomi 6,3 → 7,3
Önce bir karar sayfası hazırlanacak: her değişiklik için önce/sonra ve 14 günlük model sonucu. Onaylanan maddeler uygulanacak.
- Güçlendirici seli kesilecek: giriş, çark, sezon kartı, görev ve Reklam Yolu da "elde 5" tavanına bağlanacak. Çarkta güçlendirici payı %46'dan %30'a inecek.
- Altının harcanacağı tekrarlanabilir yerler eklenecek: tahta ve parça kaplamaları (1500–3000). Tema fiyatları gözden geçirilecek.
- Altın paketlerinin değeri artacak: 800 / 2500 / 7000 → 1200 / 4000 / 12000 önerisi.
- NO ADS alan oyuncu ceza görmeyecek: günde 1 bedava çark ve Reklam Yolu karşılığı.
- Sezon kartı temposu: aktif oyuncu ~21. günde, sıradan oyuncu ~28. günde bitirecek.
- Premium sezon kartındaki tema zaten alınmışsa altın iade edilecek. Sezonun son 5 gününde satın alma uyarısı gösterilecek.
- `gift_intro` deneyindeki 3 saniyelik kol (politika riski) için karar verilecek.

### Grup 16: Oynanış ince ayarı ⚖️ · Oynanış 7,6 → 8,0
- Günlük bulmacada 3 yıldız sınırı sıkılaşacak (`PAR_SLACK_DAILY` 0,70 → ~0,40, ölçerek).
- İlk günlerde günlük bulmaca mühürsüz ve daha az engelli olacak (mühür Bölüm 5'te öğretiliyor).
- Kombo zinciri ara sıra kopabilecek, böylece kombo anı değer kazanacak (kural önerisi + bot ölçümü).
- Kurtarıcı parça seçiminde 2+ satır temizleyen parça tercih edilecek, böylece çoklu temizleme daha sık olacak.
- Özel modda 200. hamledeki ani duvar yumuşayacak.
- Bölüm 197'nin 3 yıldız hedefi düzeltilecek.
- A/B: deneyler rastgele sürecek. Hangi kolun kazandığına kapalı testin gerçek verisiyle karar verilecek.

### Grup 17: Geri dönüş ve meta · İlk deneyim 7,7 → 8,0
- Yeni terfi eden oyuncu 1 hafta düşmeye karşı korunacak (yo-yo biter).
- Lig ödüllerine rozet, tahta çerçevesi veya sezon XP'si eklenecek. Mistik lige kalıcı unvan verilecek.
- Sezonun ortasında katılan oyuncuya ilk hafta XP desteği verilecek.
- Pazar günü başlayan oyuncu için ilk yarım hafta "deneme haftası" sayılacak.

### ✅ Kontrol noktası: Tur 5 değerlendirmesi
6 ajan aynı yöntemle yeniden puanlayacak. Hedef: genel ≥ 7,8, hiçbir alan < 7,3. Ardından ChatGPT değerlendirmesi. Hedefe ulaşılmazsa eksik alanlar için ara grup yapılacak.

---

## Aşama 2 — Yayın hazırlığı

### Grup 18: Türkçe yazı ve dil
- Ş/ş harfi yazı tipinde düzgün görünecek ("OYNANIS," → "OYNANIŞ").
- TR/EN karışıklığı giderilecek ("NO ADS", "FEVER", "VIP AÇ"). En azından Türkçe ve İngilizce kusursuz olacak.

### Grup 19: Gerçek SDK'lar ve yasal
- Google UMP onay ekranı ve KVKK.
- Gerçek AdMob. Hediyeli reklam birimi "Rewarded interstitial" türünde açılacak.
- Play Billing:
  - Satın alma jetonları kalıcı olacak.
  - Premium açıkken gelen alımda boşa tüketim olmayacak.
  - Geri yükleme düzgün çalışacak.
  - Fiyatlar mağazadan okunacak.
- Debug sürümündeki bedava satın alma, release sürümünde kesin kapalı olacak.
- Gizlilik politikası linki ve veri güvenliği formu hazırlanacak.

### Grup 20: Ses (beklemede)
Ses kararı verildiğinde. Epidemic Sound kullanılmayacak.

### Grup 21: Release derlemesi ve mağaza sayfası
- İmzalı AAB, güncel hedef Android API, release dışa aktarma ayarları (derlenmiş script ile daha hızlı açılış).
- Mağaza sayfası: ekran görüntüleri, kısa ve uzun açıklama, ikon, tanıtım görseli, içerik derecelendirmesi.

### Grup 22: Temalar ve taş kaplamaları
Karar (7 Aralık 2026): varsayılan taş görünüşü C · Kesme taş. B · Dolgun ve A · Klasik rün mağazada satılan
taş kaplaması olacak. Yeni temalar ve kaplamalar eklenecek. Fikir listesi ve sıra: `docs/TEMA_FIKIRLERI.md`.
Fiyatlar Grup 15 (ekonomi) kararıyla birlikte kesinleşir.

### ✅ Kontrol noktası: Tur 6 + gerçek telefon
- `docs/CIHAZ_TESTI.md` listesi en az 2 telefonda (biri orta seviye) çalıştırılacak.
- Hedef: genel ≥ 8 ve telefonda p95 ≤ 20 ms.

---

## Aşama 3 — Kapalı test ve yayın
- Play Console'da kapalı test. Yeni kişisel hesaplarda Google genelde en az 12 test kullanıcısıyla 14 gün istiyor; Play Console'da kontrol edilecek.
- Bu sürede izlenecekler:
  - Çökme oranı
  - 1. ve 7. gün geri dönüş
  - Reklam şikâyetleri
  - A/B kollarının sonuçları
  - `perf_log.csv`
- Gelen veriyle küçük bir ayar grubu yapılacak, sonra üretime (herkese açık) geçilecek.

## İş bölümü
- **Antigravity (arkadaşın):** 18a (Türkçe harfler), 19 (AdMob, Play Billing, UMP/KVKK), 21 (release ve mağaza sayfası), cihaz testi, karar verilirse 20 (ses). Ayrıntılar ve dosya sahipliği: `docs/ANTIGRAVITY_GOREVLERI.md`.
- **Claude:** 12, 13, 14, 15 ⚖️, 16 ⚖️, 17, 18b (TR/EN metin karışıklığı), tur 5 ve tur 6 değerlendirmeleri.
- Önce PR #5 birleşir. Sonra iki taraf aynı anda, ayrı dallarda ve küçük PR'larla çalışır.

## Sıra ve bağımlılıklar
- 12 → 13 → 14 sırayla gider. 15 ve 16 onay beklerken 14 ve 17 ilerleyebilir.
- 18–21, tur 5 hedefi tutunca başlar. 19 için AdMob ve Play Console hesapları gerekir.
- Her grubun sonunda: tüm testler geçer, bot simülasyonu oynanışın istenmeden değişmediğini gösterir, commit atılır, PR güncellenir.
