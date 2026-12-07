# Google Play Console — İçerik Derecelendirmesi (IARC) Anket Notları

Bu belge, Play Console **Uygulama içeriği > İçerik derecelendirmesi** anketini doldururken verilecek yanıtları özetler.

- **Kategori:** Oyun (Bulmaca / Puzzle)
- **Şiddet:** Hayır (blok yerleştirme ve satır temizleme efektleri, gerçekçi/çizgi şiddet yok)
- **Korku / Kan / Küfür / Cinsellik / Alkol-Tütün-Uyuşturucu:** Hayır
- **Kumar / Simüle Kumar:** Hayır (Hediye Çarkı gerçek para ile oynanmaz ve nakit/gerçek dünya ödülü vermez; yalnızca oyun içi ücretsiz ödül verir)
- **Kullanıcılar arası etkileşim (sohbet, içerik paylaşımı):** Hayır (lig ve klan rakipleri bilgisayar simülasyonudur; serbest metin sohbeti yoktur)
- **Dijital ürün satın alma (Uygulama içi satın alma):** **Evet** (NO ADS, Premium Sezon Kartı, Altın paketleri, Başlangıç Paketi — Google Play Billing üzerinden)
- **Reklam içeriyor mu:** **Evet** (Google AdMob: Ödüllü ve Hediyeli Geçiş reklamları)
- **Beklenen derecelendirme:** PEGI 3 / Everyone (E) / USK 0
- **Hedef kitle beyanı:** 13+ (çocuklara yönelik değildir)

## İmzalı Release Keystore & GitHub Secrets Kurulumu
Keystore dosyası repoya **kesinlikle** eklenmez. Yerelde tek seferlik oluşturulup GitHub Secrets'a girilir:

```bash
keytool -genkeypair -v -keystore relicgrid-release.keystore -alias relicgrid -keyalg RSA -keysize 2048 -validity 10000 -storetype PKCS12
base64 -w 0 relicgrid-release.keystore > keystore.b64
```

GitHub Repo → **Settings → Secrets and variables → Actions** altına şu 3 gizli değişkeni ekleyin:
1. `ANDROID_KEYSTORE_BASE64`: `keystore.b64` içeriği
2. `ANDROID_KEYSTORE_USER`: `relicgrid`
3. `ANDROID_KEYSTORE_PASSWORD`: belirlediğiniz şifre
