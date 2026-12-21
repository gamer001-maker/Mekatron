# Mekatron — ekonomi tablosu

Bütün denge sayıları burada. Bir sayı değişirse önce bu tablo, sonra `data/` dosyası ve
[oyun-tasarimi.md](oyun-tasarimi.md) güncellenir. Para birimi: dolar ($).

## Tempo hedefleri

| Oyun süresi | Olay |
| --- | --- |
| ~0:30 | İlk demir |
| ~5:00 | İlk satış |
| ~15:00 | İlk işçi ($20) |
| ~40:00 | Ekskavatör ($120) |

**Dakika modeli:** Oyuncu yürüme ve satış dahil dakikada ~2,3 demir getirir. Oyun 15. dakikada
$35 ile başlar, işçiler para yettikçe alınır, maaş her 10 dakikada kesilir. Bu modelle ekskavatör
2 işçiyle ~39,6 dk, 3 işçiyle ~40,0 dk'da alınır (Mehmet'in modelinde ~42 dk). İşçinin net hızı
dakikada 1,5 demire düşerse 47-48 dk olur. Oyunda ölçülüp #46'daki denge turunda ayarlanır.

## Gelir

| Kalem | Değer | Oyundaki dosya |
| --- | --- | --- |
| Demir fiyatı | $1 | `data/ore_iron.tres` |

## Demir bulma şansı (darbe ya da hücre başına)

| Derinlik | Şans | Korumayla gerçek | Kim kazabilir | Dosya |
| --- | --- | --- | --- | --- |
| 0 - 1 m | %5 | ~%7,7 | Kürek, işçi, ekskavatör | `data/ore_iron.tres` |
| 1 - 2 m | %10 | ~%11,4 | Kürek, işçi, ekskavatör | `data/ore_iron.tres` |
| 2 - 4 m | %12 | ~%13,0 | Ekskavatör | `data/ore_iron.tres` |
| 4 - 6 m | %14 | ~%14,7 | Ekskavatör | `data/ore_iron.tres` |

Şanssızlık koruması: kazıcı başına ayrı sayaç, en geç 20. zarda kesin demir.

## Oyuncu ve kürek

| Kalem | Değer | Dosya |
| --- | --- | --- |
| Darbe süresi | 0,8 sn | `data/stage1_balance.tres` |
| Bir darbenin derinliği | 0,25 m | `data/stage1_balance.tres` |
| Kürekle en fazla derinlik | 2 m | `data/stage1_balance.tres` |
| Çanta (elde taşınan demir) | 3 | `data/stage1_balance.tres` |
| Çanta geliştirme I / II | $15, 5 demir / $40, 8 demir | `data/shop/bag_1.tres`, `bag_2.tres` |
| El arabası kapasitesi | 10 | `data/stage1_balance.tres` |
| Araba iterken hız | %60 | `data/stage1_balance.tres` |
| Kürek Hız I | $10, 0,68 sn | `data/shop/shovel_speed_1.tres` |
| Kürek Hız II | $25, 0,56 sn | `data/shop/shovel_speed_2.tres` |

## Giderler ve satın almalar

| Kalem | Fiyat | Tekrar | Dosya |
| --- | --- | --- | --- |
| İşçi | $20 | Her yenisinde +$5, en fazla 10 | `data/shop/worker.tres` |
| İşçi maaşı | $5 / gün | Gün = 10 dk | `data/economy_balance.tres` |
| İşçi geliştirme I / II / III | $30 / $60 / $100 | Bütün işçiler: 2 / 3 / 5 demir, darbe 1,45 / 1,25 / 1,05 sn | `data/shop/worker_training_*.tres` |
| Merdiven | $10 | Tek | henüz yok |
| Ekskavatör | $120 | Tek | `data/shop/excavator.tres`, kepçe ve sürüş `data/excavator_balance.tres` |
| Ekskavatör tamiri | $25 | ~150 kepçede bir | henüz yok |

## Üretim hızları (dakikada demir)

| Kazıcı | Brüt | Net | Not |
| --- | --- | --- | --- |
| Oyuncu (kürek) | ~3-4 | ~2,3 | Taşıma ve satış dahil |
| İşçi (geliştirmesiz) | ~1,4 yakın / ~0,9 uzak (ölçüldü) | ~1,0 | Darbe 1,7 sn, yürüme 3,2 m/sn, 1 demir (`data/economy_balance.tres`) |
| İşçi (son geliştirme) | ~2,5 yakın (ölçüldü) | - | Darbe 1,05 sn, 5 demir |
| Ekskavatör | ~9 | ~6,8 | Oyuncunun elle kazmasının yerini alır |
