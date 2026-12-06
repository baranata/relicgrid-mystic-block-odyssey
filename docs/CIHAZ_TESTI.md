# Cihaz testi kontrol listesi (Android)

Bu liste gerçek telefonda yapılacak ölçümler içindir. PC'de ölçülenler: kayıt ~12,6 ms, tepsi derin arama en uzun 4–8 ms.

## 1. Hazırlık
- **Debug** APK kurun (PerfProbe mağaza/release sürümünde hiç çalışmaz).
- Ölçeri açın: `adb shell run-as <paket_adı> touch files/perf_probe.on`, sonra uygulamayı yeniden başlatın.
- Log izleyin: `adb logcat -s godot | findstr PERF` (Windows) ya da `adb logcat -s godot | grep PERF`.
- İlk satır cihazı, dpi'yi, ekranı ve **dokunma halkası** birimini yazar (48 dp karşılığı, 64–120 arası olmalı).

## 2. Senaryolar (her biri ≥ 60 sn)
| # | Senaryo | Hedef |
|---|---------|-------|
| 1 | Ana menü boşta | p95 ≤ 17 ms, takılma 0 |
| 2 | Normal sonsuz oyun, hızlı yerleştirme | p95 ≤ 20 ms, p99 ≤ 33 ms |
| 3 | Fever + çoklu satır temizleme | p99 ≤ 40 ms, maks < 100 ms |
| 4 | Sezon kartı hızlı kaydırma | p95 ≤ 20 ms |
| 5 | Mağaza / Klan / Haftalık açılış | açılış karesi < 150 ms |
| 6 | 15 dk sürekli oyun | bellek artışı < 30 MB, nesne sayısı sabit |
| 7 | Oyun ortasında uygulamayı kapat-aç | kayıt geri gelir, `kayıt=` < 30 ms |

## 3. Dokunma (48 dp) kontrolü
- Küçük düğmelerin (kapat ✕, ayarlar, geri, sekmeler, ±) **hemen dışına** dokunun: düğme çalışmalı.
- İki küçük düğmenin arasına dokunun: yakın olan çalışmalı, ikisi birden asla.
- Tahta ve tepsi kenarındaki düğmeler: parçayı sürüklerken yanlışlıkla düğme tetiklenmemeli.
- Düğmeye basıp parmağı kaydırın: tetiklenmemeli.
- Görünüş değişmemeli (halka görünmez).

## 4. Sonuç
`user://perf_log.csv` dosyasını alın: `adb exec-out run-as <paket_adı> cat files/perf_log.csv > perf_log.csv`.
Cihaz modeli, Android sürümü ve CSV'yi PR'a ekleyin. Ölçer kapatmak için: `adb shell run-as <paket_adı> rm files/perf_probe.on`.
