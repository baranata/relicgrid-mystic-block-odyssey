# Google Play dışındaki Android mağazaları

Hazırlanış: 7 Aralık 2026. Ücret ve koşullar değişebiliyor. Hesap açmadan önce her mağazanın kendi geliştirici sayfasından kontrol edilmeli.

## Önemli: reklam ve satın alma

- **Reklam (AdMob):** Çoğu mağazada çalışır.
- **Satın alma (Play Billing):** Yalnızca Google Play'de çalışır. Diğer mağazaların kendi ödeme sistemi var.
  İlk sürümde başka mağazalarda **satın almalar kapalı** (yalnızca reklamlı sürüm) yayınlamak en kolayı.
  NO ADS ve altın paketleri o sürümde gizlenir.
  Huawei cihazlarda Google servisleri yok. Orada AdMob yerine Huawei Ads gerekir; bu ayrı bir iş.
- **Paket adı:** Her mağazada aynı paket adı kullanılabilir. İmza anahtarı aynı kalmalı.
  Böylece oyuncu mağaza değiştirse de kaydı korunur.

## Mağazalar (geliştirici kaydı ücretsiz olanlar)

| Mağaza | Neden | Not |
|---|---|---|
| **Samsung Galaxy Store** | Her Samsung telefonda yüklü; Türkiye'de Samsung payı yüksek | Kayıt ücretsiz. AdMob çalışır. Öncelik 1 |
| **Huawei AppGallery** | Yeni Huawei telefonlarda Google Play yok | Kayıt ücretsiz, kimlik doğrulaması ister. Reklam için Huawei Ads gerekir |
| **Xiaomi GetApps** | Xiaomi/Redmi/POCO telefonlarda yüklü; Türkiye'de yaygın | Geliştirici kaydı Xiaomi hesabıyla yapılıyor |
| **Aptoide** | Büyük bağımsız mağaza | Ücretsiz yükleme |
| **APKPure** | Çok kullanılan APK sitesi | Ücretsiz geliştirici yüklemesi |
| **Uptodown** | Avrupa ve Latin Amerika'da popüler | Ücretsiz geliştirici hesabı |
| **TapTap** | Oyun odaklı topluluk mağazası | Ücretsiz; oyun sayfası ve topluluk özellikleri var |
| **itch.io** | Bağımsız oyun sitesi; tanıtım ve geri bildirim için iyi | Ücretsiz; APK ya da web sürümü yüklenebilir |

Uygun olmayanlar:
- **F-Droid:** Yalnızca açık kaynak ve reklamsız uygulamaları kabul ediyor.
- **Amazon Appstore:** Amazon, Android telefonlardaki Amazon Appstore'u 2025'te kapattı; yalnızca Fire tabletlerde sürüyor. Bunu kendi sayfasından teyit et.

## Dikkat: Google'ın geliştirici doğrulaması

Google, Play dışından yüklenen uygulamalar için de geliştirici doğrulaması getiriyor:
- Sertifikalı Android cihazlarda paket adının doğrulanmış bir geliştiriciye kayıtlı olması gerekecek.
- Önce birkaç ülkede başlıyor, 2027'den itibaren tüm dünyada.

Play Console hesabını zaten açacağımız için paket adımız orada doğrulanmış olur; diğer mağazalarda da sorun çıkmaz.

## Önerilen sıra

1. Google Play (kapalı test → yayın)
2. Samsung Galaxy Store ve Xiaomi GetApps: aynı AAB/APK, satın almalar kapalı
3. Aptoide, APKPure, Uptodown, TapTap: aynı APK
4. Huawei AppGallery: Huawei Ads uyarlaması yapılınca
5. itch.io: tanıtım sayfası ve geri bildirim
