# Grup 15 ve 16: karar sayfası (henüz uygulanmadı)

Bu iki grup ekonomiyi ve oynanış dengesini değiştiriyor. Fiyat, ödül miktarı, reklam ve A/B değerleri
proje sahibinin onayı olmadan değişmeyecek. Bu sayfa yalnızca seçenekleri ve bugünkü değerleri gösteriyor.
Her maddeye "evet / hayır / şu değerle" demen yeterli; onaylananları ölçerek uygularım.

**14 günlük model henüz koşulmadı.** Seçtiğin seçenekler belli olunca her birini 14 günlük oyuncu
modeliyle (aktif, sıradan, az oynayan) önce/sonra olarak ölçüp bu sayfaya eklerim. Seçmeden önce
modellemek, onaylanmayacak seçenekler için de zaman harcamak olurdu.

---

## Grup 15: Ekonomi ⚖️

| # | Konu | Bugün | Öneri | Etki / risk |
|---|---|---|---|---|
| 15.1 | Güçlendirici tavanı | Yalnızca bazı kaynaklar tavanlı (`grant_lowest_booster` 3). Giriş ödülü, çark, sezon kartı, görev, Reklam Yolu tavansız | Hepsi "elde en çok 5" tavanına bağlansın; tavandaysa yerine küçük altın verilsin | Güçlendirici seli kesilir, tahta yine zorlaşmaz. Risk: tavandaki oyuncu ödülü "boşa gitti" sanabilir, bu yüzden altına çevirme önerisi |
| 15.2 | Çarkta güçlendirici payı | %46 (yol haritasındaki değerlendirme) | %30 (aradaki pay altına) | Güçlendirici azalır, altın artar. 15.3 ile birlikte düşünülmeli |
| 15.3 | Altın harcanacak yer | Temalar (tek seferlik) | Tahta ve parça kaplamaları 1500–3000 altın; tema fiyatlarının gözden geçirilmesi | Altın birikip anlamsızlaşmaz. İş yükü: kaplama görselleri gerekir |
| 15.4 | Altın paketleri | 800 / 2500 / 7000 (`BillingManager.COINS_*`) | **✅ Onaylandı ve uygulandı (7 Aralık): 1200 / 4000 / 12000** | Fiyat etiketleri aynı kalır. SKU adları (`coins_500/1500/5000`) değişmez |
| 15.5 | NO ADS alan oyuncu | Zorunlu reklam kalkıyor, ama çark ve Reklam Yolu hâlâ ödüllü reklam izlemeyi istiyor | Günde 1 bedava çark + Reklam Yolu adımı reklamsız ilerler | Para veren oyuncu cezalandırılmaz |
| 15.6 | Sezon kartı temposu | Ölçülmedi | Aktif oyuncu ~21., sıradan oyuncu ~28. günde bitirsin | 14 günlük modelle ayarlanacak |
| 15.7 | Premium kartta zaten alınmış tema | Tema tekrar veriliyor, değeri yok | Altın iadesi; sezonun son 5 gününde "sezon bitiyor" uyarısı | Kullanıcıya adil |
| 15.8 | `gift_intro` (reklam sonrası hediye) | Oyun ortası reklamdan önce kısa bir bilgi ekranı: "Reklamı izle, ardından Hediye Çarkı'nı çevir" ve "Hayır, teşekkürler" düğmesi. Geri sayım A: 5 sn, B: 3 sn | **✅ Böyle kalıyor (7 Aralık).** Proje sahibi: bu bir "hediyeli reklam" değil, atlanabilir normal reklam ve izleyene hediye; birçok oyunda var. AdMob'da bu düzenin adı "ödüllü geçiş reklamı" (rewarded interstitial) ve tam da bu bilgi ekranını, "hayır" seçeneğini ve vazgeçmeye yetecek süreyi istiyor. Toplam izlenen reklam arttıkça özel hediyeler (tema, kaplama) verilebilir: `docs/TEMA_FIKIRLERI.md` | A/B rastgele kalır |

## Grup 16: Oynanış ince ayarı ⚖️

12b'den sonra bu grubun bir kısmı kendiliğinden kapandı:

| # | Konu | Durum |
|---|---|---|
| 16.2 | İlk günlerde günlük bulmaca mühürsüz | **Kapandı**: engeller hiçbir modda yok |
| 16.4 | Kurtarıcı parça 2+ satır tercih etsin | **Kapandı** (12b): %60 ihtimalle 2+ satır temizleyen seçilir |
| 16.6 | Bölüm 197'nin 3 yıldız hedefi | **Kapandı** (12b): bütün yıldız hamleleri botla yeniden ölçüldü |

Karar bekleyenler:

| # | Konu | Bugün | Öneri | Not |
|---|---|---|---|---|
| 16.1 | Günlük 3 yıldız sınırı | `PAR_SLACK_DAILY` 0,70; açgözlü bot günlüklerin ~%55'inde 3 yıldız alıyor | **❌ Reddedildi (7 Aralık): sıkılaşmayacak.** Oyuncular 3 yıldızı alabilmeli; 3 yıldız yapmak oyunu sevdiriyor | Değişiklik yok |
| 16.3 | Kombo zinciri ara sıra kopsun | **Düzeltme:** kombo sayacında tavan yok. Kombo, her 3'lü turda en az bir temizleme oldukça sürer; yüksek komboda bir tur kaçarsa bir kez kurtarma şansı var (`COMBO_GRACE_MAX` yalnızca kayıttan yüklemede kullanılan bir sınır, kombo tavanı değil). Açgözlü bot, Normal Sonsuz'da 30 oyunda: oyun başına en uzun kombo ortalama 20, en uzunu 46; zincirlerin %18'i 20+ | **❌ Kopma kuralı reddedildi (7 Aralık).** Proje sahibi: tavan olmasın, oyun kombo fırsatı versin, bazen zorlaşsın; yüksek puan sorun değil, ekonomi bozulursa ekonomi düzeltilir | Bugünkü kural zaten böyle, değişiklik yok. Puan çarpanı tavanı da **kaldırıldı (7 Aralık)**: Sonsuz modlarda çarpan kombo büyüdükçe tavansız artar (Block Blast'taki gibi). A/B'de yalnızca artış hızı farklı (A: kombo başına +0,45, B: +0,25). Altın (en çok 180) ve lig puanı (en çok 700) ödülleri zaten tavanlı, ekonomi etkilenmez. Macera'nın x5 tavanı hedef ayarı için kalıyor |
| 16.5 | Özel modda 200. hamle duvarı | 12b'den sonra özel oyunların ortancası 170 hamle; duvar yeniden ölçülmeli | Ölçüm sonucu duvar hâlâ varsa zorluk artışı 150–250 arasına yayılsın | Önce ölçüm, sonra karar |
| 16.7 | A/B kazanan kolu | Deneyler rastgele | Kapalı testin gerçek verisiyle karar; o zamana kadar değişiklik yok | Bilgi için |

## Senden istenen

Cevaplananlar: 15.4 evet, 16.1 hayır, 16.3 hayır (7 Aralık 2026).

Açık kalanlar:
1. 15.1–15.3, 15.5–15.7: güçlendirici tavanı, çark payı, kaplamalar (Grup 22), NO ADS, sezon kartı, tema iadesi.
