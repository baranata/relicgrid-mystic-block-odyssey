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
| 15.4 | Altın paketleri | 800 / 2500 / 7000 (`BillingManager.COINS_*`) | 1200 / 4000 / 12000 | Satın alma değeri artar. Fiyat etiketleri aynı kalır. SKU adları (`coins_500/1500/5000`) değişmez |
| 15.5 | NO ADS alan oyuncu | Zorunlu reklam kalkıyor, ama çark ve Reklam Yolu hâlâ ödüllü reklam izlemeyi istiyor | Günde 1 bedava çark + Reklam Yolu adımı reklamsız ilerler | Para veren oyuncu cezalandırılmaz |
| 15.6 | Sezon kartı temposu | Ölçülmedi | Aktif oyuncu ~21., sıradan oyuncu ~28. günde bitirsin | 14 günlük modelle ayarlanacak |
| 15.7 | Premium kartta zaten alınmış tema | Tema tekrar veriliyor, değeri yok | Altın iadesi; sezonun son 5 gününde "sezon bitiyor" uyarısı | Kullanıcıya adil |
| 15.8 | `gift_intro` deneyi | Kollar A=5 sn, B=3 sn | Karar gerekli: 3 sn kol politika açısından riskli olabilir (ödüllü reklamın "atlanabilir, isteğe bağlı" olduğu açık görünmeli) | A/B rastgele kalır; yalnızca kolun süresi ya da metni değişir |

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
| 16.1 | Günlük 3 yıldız sınırı | `PAR_SLACK_DAILY` 0,70; açgözlü bot günlüklerin ~%55'inde 3 yıldız alıyor | 0,40 civarı, ölçerek. Hedef: açgözlü bot ~%30, usta oyuncu daha sık | Zorluk görünmez, yalnızca 3. yıldız zorlaşır. Kazanma oranı değişmez |
| 16.3 | Kombo zinciri ara sıra kopsun | Kombo, temizlemesiz 6 hamleye kadar sürüyor (`COMBO_GRACE_MAX`) | Seçenek A: tavan 6 → 4. Seçenek B: aynı kalır | Kombo anı değer kazanır ama zayıf oyuncu da kombo kaybeder. "Zayıfa kolay" ilkesiyle A'yı yalnızca Sonsuz'da öneriyorum |
| 16.5 | Özel modda 200. hamle duvarı | 12b'den sonra özel oyunların ortancası 170 hamle; duvar yeniden ölçülmeli | Ölçüm sonucu duvar hâlâ varsa zorluk artışı 150–250 arasına yayılsın | Önce ölçüm, sonra karar |
| 16.7 | A/B kazanan kolu | Deneyler rastgele | Kapalı testin gerçek verisiyle karar; o zamana kadar değişiklik yok | Bilgi için |

## Senden istenen

Her satır için tek kelime yeter: **evet**, **hayır** ya da **şu değerle**. Özellikle:

1. 15.4 altın paketleri 1200 / 4000 / 12000 olsun mu?
2. 15.8 `gift_intro` için 3 sn kol kalsın mı, 5 sn'ye mi eşitlensin?
3. 16.1 günlük 3 yıldız sınırı sıkılaşsın mı?
4. 16.3 kombo tavanı yalnızca Sonsuz'da mı düşsün, hiç mi düşmesin?
