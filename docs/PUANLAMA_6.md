# 6. tur puanlama (8 Aralık 2026)

Altı bağımsız değerlendirici `59dfe7b` commit'ini ayrı kopyalarda inceledi. Hedef: ortalama en az **7,8**, hiçbir alan **7,3**'ün altında değil.

| Alan | 5. tur | 6. tur | Fark |
|---|---|---|---|
| Oynanış | 7,6 | 7,8 | +0,2 |
| İlk oturum, geri dönüş, meta | 7,3 | 7,5 | +0,2 |
| Kod | 7,4 | 7,5 | +0,1 |
| Arayüz | 6,8 | 6,7 | −0,1 |
| Performans ve yayına hazırlık | 7,0 | 7,1 | +0,1 |
| Ekonomi, reklam, mağaza kuralları | 7,2 | 7,4 | +0,2 |
| **Ortalama** | **7,2** | **7,3** | +0,1 |

**Sonuç: hedefe ulaşılmadı.**

- **Ne yükseltti:** Macera artık kaybedilebiliyor; patron bölümleri ve reklamla +5 hamle var. Çark oranları gösteriliyor. 5. turdaki düzeltmeler de tuttu.
- **Ne geri çekti:** yeni eklenen iki özellik.
  - "Kalan hamle" yazısı 30. bölümden sonra oyun ekranını taşırıyor.
  - Tahta temizleme araması oyunu takıltıyor ama neredeyse hiç sonuç vermiyor (%4).

## Benim hatam olanlar (hemen düzeltilecek, onay gerekmez)

1. **Macera hedef satırı ekrana sığmıyor (🔴, arayüz).**
   - Ne oluyor: satır 30. bölümden sonra taşıyor ve bütün oyun ekranı iki yandan kesiliyor.
   - Çözüm: "Kalan hamle" ayrı bir rozette gösterilsin ve 5 ya da daha az kalınca kırmızı olsun. Hamle sınırı olan bölümde yıldız ipucu kısalsın.
2. **Tahta temizleme araması (🔴, performans ve kod).**
   - Takılma: masaüstünde 100 ms'ye kadar sürüyor, telefonda daha uzun.
   - Bulma oranı: aramaların %4'ü.
   - Hata: iki parçalı tekliflerde 8 taş kuralı yanlış hesaplanıyor, bu yüzden tahta boşalsa da çoğunlukla bonus verilmiyor.
   - Çözüm: arama süreyle sınırlansın (en fazla ~2 ms), hesap düzeltilsin. Ayrıca tahta azken satırı tamamlayacak parçalar öne çıkarılsın; böylece temizlenebilir tahta kendiliğinden oluşur.
3. **İngilizce ve diğer diller (🔴, arayüz).**
   - Ne oluyor: Almanca ve diğer dillerde ~75 metin Türkçe kalıyor (ORANLAR, TAMAM, Kalan hamle…).
   - Çözüm: bir metnin o dilde karşılığı yoksa tam İngilizcesi gösterilsin.
   - Türkçe kalan isimler: biyom, klan ve lig rakip isimleri.
   - Bozuk cümleler: görev cümleleri ("2 finish games"), "7. DAY".
4. **30. bölüm ani zorluk (oynanış).**
   - Ne oluyor: ilk hamle sınırı ile ilk patron bölümü aynı yerde; botun kazanma oranı %100'den %73'e düşüyor.
   - Çözüm: patron bölümleri 40'tan başlasın.
   - Küçük tahtalarda (170. bölüm) patron dolgusu azalsın.
5. **Sezon numarası.** İlk sezon "SEZON 2" görünüyor.
6. **Ufak işler.**
   - Çark arka planı opak olsun.
   - VIP kartındaki oranlar düğmesi küçülsün.
   - Haritada patron bölümü işaretlensin.
   - Gece temasında düğme kontrastı artırılsın.
   - Saat ileri alınmışsa VIP çarkı kilitli kalmasın.
   - Eski kayıttan devam eden oyun anında bitmesin.

## 6. tur sonrası yapılanlar

- **Hedef satırı:** sarılıyor, ekranı taşırmıyor. "Kalan hamle" ayrı ve iri satırda; 5 ve altında kırmızı. Hamle sınırı olan bölümde yıldız ipucu kısa ("★★★ ≤ 23").
- **Tahta temizleme araması:**
  - Oyunda arka plan iş parçacığında çalışıyor. Ana kare 0,3 ms'de serbest kalıyor; sonuç bir kare sonra tepsiye geliyor.
  - Oyuncu tepsiden parça aldıysa tepsi değiştirilmez.
  - 8 taş hesabı düzeltildi ve gerçek GridBoard'la test edildi.
  - Arama budandı: her parça hücresi taş olan bir satır ya da sütunda olmalı. Arama süreyle sınırlı.
  - Bot ölçümü: 107 aramada 6 teklif (önceden 126'da 3). Tahta temizleme seyrek ama artık görülüyor.
- **Diller:**
  - Bir metnin o dilde karşılığı yoksa İngilizcesi gösteriliyor (Almanca ve diğerlerinde Türkçe kalmıyor).
  - Çevrilenler: biyom, klan ve lig isimleri, "(Senin)", varsayılan oyuncu adı, "7. GÜN".
  - Görev cümleleri tam şablonla çevriliyor ("Clear 30 lines").
- **Patron bölümleri:**
  - 40'tan başlıyor; ilk hamle sınırıyla (30) çakışmıyor.
  - Küçük tahtada dolgu azalıyor. Hamle sınırı %10 daha geniş.
  - Haritada kırmızı "PATRON" yazısı var.
- **Mücevher kötü şans koruması:** 5 parça art arda mücevhersiz gelirse sıradaki mücevherli. Bot ölçümü (30 oyun): kayıp erken bölümlerde %0–3, geç bölümlerde %3–23. Önceden sırasıyla %5–10 ve %20–25'ti; eğri daha düz.
- **Diğer:**
  - Sezon numarası düzeltildi ("SEZON 1").
  - Çark arka planı opak. Oranlar ayrı pencerede açılıyor.
  - VIP kartındaki oranlar düğmesi küçüldü.
  - Saat ileri alınınca VIP çarkı ve günlük hediye kalıcı kilitlenmiyor.
  - Hamle sınırından önceki kayıttan devam eden oyunda en az 5 hamle kalıyor.
- **Testler:** 854 geçti, 0 kaldı.

**Bilerek yapılmayanlar:**
- **Çark altın ödüllerine eklenen bonus yüzdesi:** çarkta yazandan biraz fazla altın veriliyor. Ödül değişikliği olduğu için proje sahibine bırakıldı.
- **İlk 140 bölümde yıldızlar kolay:** zorluk ayarı olduğu için proje sahibine bırakıldı.

## Proje sahibinin kararını bekleyenler

- **Reklam doluluğu olmayınca hemen tekrar soruyor (🔴, ekonomi).**
  - Ne oluyor: gerçek AdMob'da reklam gelmezse, bir sonraki tepside "reklam sonrası hediye" ekranı yine çıkıyor.
  - Öneri: reklam gelmediğinde de baskı atlanmış gibi sıfırlansın.
  - Bu bir reklam davranışı olduğu için onay gerekiyor.
- **8. günden sonraki reklam sıklığı:** yaklaşık 2,3 dakikada bir. Öneri: eşik 250 → 280, `ad_freq` B kolu 0,8 → 1,1.
- **`gift_intro` B kolu 3 saniye:** AdMob kuralı için riskli. Öneri: en az 5 saniye.
- **Altın birikiyor.** Öneri: satır başına altın 2 → 1, tavan taşması 30 → 15–20, küçük paket 1200 → 1500.
- **Başlangıç paketinde sabit "₺49,99" fiyatı:** Play fiyatı gelene kadar düğme gizlensin.

## Yayından önce gerekenler (büyük)

- AdMob eklentisi: başlatma, önceden yükleme ve "reklam hazır mı" kontrolü.
- Play Billing Library 8'e geçiş. Bekleyen ödemeler de ele alınmalı.
- Firebase otomatik toplamayı onaydan sonra açmak, Veri güvenliği formunu düzeltmek.
- BattlePass ve Analytics kayıtlarını arka plana almak.
