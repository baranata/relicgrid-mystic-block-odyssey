"""Sezon kartı temposu modeli (Grup 15.6). Çalıştır: python tools/sezon_karti_modeli.py
Varsayımlar (oyun içi formüllerden: BattlePass._total_game_xp, DailyQuests XP'leri):
- Macera galibiyeti ~265 XP (puan/20 en çok 200 -> ~150, +80 galibiyet, +~35 yıldız)
- Sonsuz oyunu ~200 XP (puan/20 tavanı), günlük bulmacanın ilk bitişi +150
- Görevler: 3 görev, ortalama ~100 XP
"""
TIERS = 50
profiles = {
    # ad: (oynadığı gün/hafta, macera oyunu/gün, sonsuz/gün, günlük bulmaca, biten görev)
    "aktif (her gün ~45 dk)": (7, 6, 2, 1, 3),
    "düzenli (haftada 5 gün ~20 dk)": (5, 3, 0, 1, 2),
    "hafif (haftada 3 gün ~10 dk)": (3, 2, 0, 0, 1),
}
def per_day(p):
    days, camp, endl, daily, q = p
    xp = camp * 265 + endl * 200 + daily * 150 + q * 100
    return xp * days / 7.0
for per_tier in (650, 1150):
    total = TIERS * per_tier
    print(f"XP_PER_TIER={per_tier} (toplam {total})")
    for name, p in profiles.items():
        d = per_day(p)
        finish = total / d
        tier28 = min(TIERS, int(d * 28 / per_tier))
        print(f"  {name:32s} {d:6.0f} XP/gün  bitiş: {finish:5.1f}. gün  28. günde kademe: {tier28}")
