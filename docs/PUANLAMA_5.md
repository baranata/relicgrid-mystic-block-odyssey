# 5. tur puanlama (7 Aralık 2026)

Altı bağımsız değerlendirici, `ca2b8f2` commit'indeki kodu ayrı kopyalarda inceledi. Bu turun hedefi: genel ortalama en az **7,8**, hiçbir alan **7,3**'ün altında değil.

| Alan | 4. tur | 5. tur | Fark |
|---|---|---|---|
| Oynanış | 7,6 | 7,6 | = |
| İlk oturum, geri dönüş, meta | 7,7 | 7,3 | −0,4 |
| Kod | 7,4 | 7,4 | = |
| Arayüz | 7,2 | 6,8 | −0,4 |
| Performans ve yayına hazırlık | 6,9 | 7,0 | +0,1 |
| Ekonomi, reklam, mağaza kuralları | 6,3 | 7,2 | +0,9 |
| **Ortalama** | **7,2** | **7,2** | = |

**Sonuç: hedefe ulaşılmadı.** Ekonomi belirgin şekilde yükseldi. Meta ve arayüz notları ise düştü, çünkü değerlendiriciler bu tur İngilizce ve Almanca ekranları ve VIP'in yeni ekranlarını daha sıkı inceledi.

## Bu turda hemen düzeltilenler (notlara henüz yansımadı)

**Kod (hepsi değerlendirici tarafından tekrar üretildi):**
- VIP çarkı, saat geri alınarak tekrar çevrilebiliyordu.
- Mağazadaki reklam güçlendiricisi 5'lik tavanı aşıyordu.
- Altın paketinin tüketimi yarım kalırsa paket bir daha satın alınamıyordu.
- Sezon kartı bittikten sonra oyun sonu ekranında boşa giden XP gösteriliyordu.
- Ara sıra kalan bir test düzeltildi.

**Oynanış:**
- Çok nadir bir durumda, çözülebilir küçük bir set varken çözülemeyen set veriliyordu. Bu kapandı (adil dağıtım kuralı).

**Performans:**
- Taş verme 7–20 kat hızlandı. Boş tahtada 20 ms'den 1 ms'ye indi. Verilen taşlar birebir aynı: 480 dağıtım karşılaştırıldı.
- Reklam sistemi oyun sırasında kaydederken artık kareyi bekletmiyor.
- Yayın sürümünde, reklam eklentisi yokken sahte "test reklamı" çıkmıyor.
- Hedef Android API 36 oldu. Google Play 31 Ağustos 2026'dan beri yeni uygulamalarda bunu istiyor.
- AAB derleme şablonu düzeltildi.

**Meta:**
- Sezon günü artık UTC'ye göre değil, oyuncunun kendi gece yarısında dönüyor.

**Arayüz ve dil:**
- Çark dilimleri her dilde çevriliyor.
- Mağazadaki tema isimleri açık modda okunuyor.
- VIP kartında "AKTİF ✓" rozeti var.
- KVKK ekranında iki seçenek eşit büyüklükte.
- "HAMLE YOK" başlığı açık modda okunuyor.
- İngilizce sızıntılar giderildi: rakip ve klan isimleri, gün harfleri, paylaşım metni, görev cümleleri, "Day 1".
- Diğer dillerde yarım Türkçe kalan metin yerine tam İngilizcesi gösteriliyor.
- Uygulama açıldıktan hemen sonra Mağaza'ya basılınca oluşabilecek çökme riski kapandı.

**Hediye ekranı:**
- Oyun ortası reklamdan önceki ekranın başlığı "HEDİYELİ REKLAM" yerine **"REKLAM SONRASI HEDİYE"** oldu. Proje sahibinin tanımına uygun.

## Proje sahibinin kararını bekleyenler

### Notu en çok yükseltecek olanlar

1. ✅ **Yapıldı.** İki çarkta "ORANLAR" düğmesi, VIP kartında "VIP Çarkı oranları". **Çark oranları (kural riski, 🔴).** VIP Çarkı parayla alınan bir rastgele ödül. Google Play, oranların gösterilmesini istiyor. Öneri: iki çarka da "Oranlar" düğmesi ve VIP kartında bir satır. Ödül ve fiyat değişmez, yalnızca bilgi eklenir.
2. ✅ **Yapıldı.** 30. bölümden sonra hamle sınırı: botun bitirdiği hamle ortancasının 1,4 katı (30. bölüm) ile 1,15 katı (200. bölüm) arası. Sınır dolunca reklamla bir kez +5 hamle. Her 10. bölüm patron bölümü. Ölçüm (30 oyun, iyi oynayan bot): erken bölümlerde ~%5–10, son bölümlerde ~%20–25 kayıp. **Macera kaybedilebilir olsun.** Bugün 364 bot oyununun hiçbiri kaybetmedi. Öneri: 30. bölümden sonra hamle sınırı (yıldız hedefinin 1,3 katı). Her 10. bölüm, tahtası kısmen dolu başlayan "patron bölümü" olsun.
3. ✅ **Yapıldı.** Tahta %25'ten azken, %60 ihtimalle tahtayı 1–2 parçada tamamen temizleyen parçalar aranır ve verilir. Temizleme ödülünün alt sınırı 10 taştan 8 taşa indi. Bu tür tahta nadir oluşuyor: ölçümde yaklaşık 13 oyunda bir teklif. **Tahta temizleme anları.** 17.000 hamlede neredeyse hiç olmadı. Block Blast'ın en büyük ödül anı bu. Öneri: tahta azken, bazen tahtayı tamamen temizleyecek bir taş verilsin.
4. **Çift satır temizleme daha sık gelsin** ve kombo çarpanında biraz daha büyük hissettirsin.
5. **Özel Sonsuz zorlaşmıyor.** Usta oyuncu hiç kaybetmiyor. Öneri: hamle arttıkça zorlaşma burada da olsun.
6. **Bir A/B grubunda zorlaşma tamamen kapalı** (`difficulty_ramp` A = 0). Öneri: 0,25.
7. **Lig "yo-yo"su.** Aynı puanı yapan oyuncu çıkıyor, iniyor, yine çıkıyor. Öneri: üst liglerin rakip puanlarını biraz düşürmek.

### Ödül, fiyat veya reklam değişikliği (onay gerekir)

- **NO ADS'ten VIP'e yükseltme ürünü:** fiyat VIP eksi NO ADS olur.
- **VIP fiyatı:** değerlendiricinin önerisi NO ADS'in yaklaşık 2,5 katı.
- **8. günden sonraki reklam sıklığı:** eşik 250'den 270–280'e. Bugün yaklaşık 2,8 dakikada bir reklam çıkıyor ve bu türün üst sınırında.
- **Tavanı aşan güçlendiricinin altın karşılığı:** 30'dan 15–20'ye. Altın çok birikiyor.
- **Küçük altın paketi:** 1200, yaklaşık 1,5 günlük kazanç ediyor ve zayıf kalıyor. Öneri 1500.

### Sonraki işler (büyük)

- Yerel bildirimler: günlük bulmaca, seri hatırlatma, VIP çarkı. D1 ve D7'yi en çok etkileyecek iş bu. Bir eklenti gerekiyor.
- Sezon kartı bitince "Bonus Kasası": her 650 XP'de bir sandık. Kart 13. günde biten aktif oyuncunun kalan 2 haftası boş geçmesin.
- Ana menüde "Sıradaki hedef" satırı. Yeni oyuncuda Macera ana düğme olsun.
- Görsel tutarlılık: gerçekçi sandık ve altın çizimleri ile hamur ikonlar karışık duruyor. VIP Çarkı'na premium çerçeve. Tema işiyle (Grup 22) birlikte yapılabilir.
- Almanca ve diğer diller için tam çeviri.
- BattlePass ve Analytics kayıtlarını da arka plana almak. CampaignMap'teki çizim sayısını azaltmak. Açılış ekranı (boot splash).
