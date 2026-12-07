# Grup 14: Arayüz cilası

Yalnızca oyun ekranı (GameScene) ve tahta (GridBoard) değişti. Ana menü, lig ve klan dosyalarına
Antigravity çalıştığı için dokunulmadı; o maddeler aşağıda ayrı listede.

## Yapılanlar

| Madde | Önce | Şimdi |
|---|---|---|
| Zafer yıldızları | Üç boş dış çizgi | Kazanılanlar altın, sırayla "pop" animasyonuyla gelir; kazanılmayanlar soluk kalır |
| Zafer düğme sırası | 2X ALTIN, sonraki bölüm, TEKRAR | **Sonraki bölüm** birincil, 2X ALTIN ikincil (taş renk, daha küçük), TEKRAR, ANA MENÜ |
| Kayıp düğme sırası | Devam, 2X ALTIN, ödüller, TEKRAR | Ödüller, Devam (reklam), **TEKRAR**, 2X ALTIN ikincil, ANA MENÜ |
| Değeri 0 olan ödül kutusu | Gösteriliyordu | Gizlenir; hepsi 0 ise satır hiç çıkmaz |
| Hedef çubuğu | 6 px | 8 px |
| Fever ve kombo satırı | Görünür olunca tahta küçülüyordu | Yeri baştan ayrılır, yalnızca saydamlık değişir; tahta oyun ortasında oynamaz |
| Güçlendirici şeridi | Zemin yok, etiket 14 pt soluk | Hafif koyu şerit, etiket 16 pt ana yazı renginde (açık ve koyu temada okunur) |
| Uçan puan yazıları | Dış çizgi 6 | Dış çizgi 9 |
| Öğretici adımları | Puan görünüyordu (rehber puanı sonra sıfırlanıyor) | Puan gizli; yeri korunur, öğretici bitince geri gelir |

Testler: 589 / 589 geçti. Reklam, ödül miktarı ve fiyatlara dokunulmadı.

![Önce / sonra](screenshots/14/once_sonra.png)

## Antigravity'ye bırakılanlar (onun dosyalarında)

- Normal Sonsuz'a "SONSUZ ∞" başlığı, kupaya "EN İYİ" etiketi (MainMenu.gd)
- Günlük ödüldeki "Döndür" ikonu (MainMenu.gd)
- "10S" kısaltması: `GameState.get_week_remaining_label` (lig bölümü)
- "RÜN ×1.25" rozeti: ThemeManager `rune_badge`, MainMenu.gd:589'da kullanılıyor
- Uzun ekranda ana menünün ortası, lig ve klan sekmesindeki "alınacak ödül var" rozeti
- Tema renginde kaydırma çubukları: kaydırma alanlarının çoğu ana menü ve klan ekranında
