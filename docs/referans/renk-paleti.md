# Renk paleti

Mekatron'daki bütün modeller bu 12 renkten oluşur. Doku (texture) kullanılmaz, her yüzey
paletteki renklerden birini alır. Işık ve gölge oyunda Godot tarafından eklenir, bu yüzden
renkler ışıksız temel renklerdir ve render'da biraz daha koyu görünür.

![Renk paleti](renk-paleti.png)

| # | Ad | Anahtar | Hex | Kullanım |
| --- | --- | --- | --- | --- |
| 1 | Çimen | `grass` | `#7FA84A` | Çimen, yapraklar, çalılar |
| 2 | Toprak (üst) | `soil_top` | `#9A6B43` | Kazılan toprağın ilk metresi |
| 3 | Toprak (derin) | `soil_deep` | `#6E4A2F` | 1 metreden derin katman |
| 4 | Taş | `stone` | `#9C9A94` | Kayalar, taş duvar, çakıl |
| 5 | Ahşap | `wood` | `#B08458` | Kürek sapı, tezgâh, ağaç gövdesi |
| 6 | Demir cevheri | `iron_ore` | `#5E6B7D` | Demir parçaları. Topraktan kolayca ayrışmalı. |
| 7 | Pas kırmızısı | `rust_red` | `#CD6043` | El arabası kasası, tabelalar |
| 8 | Makine sarısı | `machine_yellow` | `#E8A23A` | Ekskavatör, iş makineleri |
| 9 | Krem | `cream` | `#F3E0B1` | Tente, kağıt, arayüz zemini |
| 10 | Gök mavisi | `sky_blue` | `#7CC0E8` | Gökyüzü, su, cam |
| 11 | Altın | `gold` | `#F7D046` | Nadir buluntular. Metalik malzemeyle kullanılır. |
| 12 | Koyu | `dark` | `#33312E` | Lastik, metal detaylar, kömür |

## Doku atlası: `assets/textures/palette.png`

256 × 192 piksellik bir görsel. 4 sütun, 3 satır, her renk 64 × 64 piksellik bir kare.
Sıra yukarıdaki tabloyla aynı, soldan sağa ve yukarıdan aşağıya.

**Blender'da kullanımı:** Modelin tek bir malzemesi olur ve bu malzeme `palette.png`'yi kullanır.
Her yüzeyin UV'si, olması gereken rengin karesinin ortasına küçültülerek yerleştirilir.
Böylece bütün modeller tek bir dokuyu paylaşır, oyun hızlı çalışır ve renkler her zaman paletle aynı kalır.

**Godot'ta içe aktarma ayarları:** Filter: Nearest, Mipmaps: kapalı. Yoksa renkler kenarlarda birbirine karışır.

## AI ile model üretirken (Meshy, Tripo, Blender MCP)

Prompt'a şu açıklamayı ekleyin:

> Low-poly, flat shaded, no textures, solid colors only. Use only these colors:
> #7FA84A, #9A6B43, #6E4A2F, #9C9A94, #B08458, #5E6B7D, #CD6043, #E8A23A, #F3E0B1, #7CC0E8, #F7D046, #33312E.

Üretilen modelin renkleri yine de birebir tutmayabilir. Blender'da UV'ler atlas'a yerleştirilirken
renkler zaten paletteki karşılıklarına oturur.

## Kurallar

- Yeni renk gerekirse önce bu dosyaya eklenir, sonra modelde kullanılır.
- Bir renk değişirse hem `palette.png` hem bu tablo güncellenir.
