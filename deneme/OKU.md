# Gerçekçi görünüm denemesi

Bu dal **karar için bir denemedir, `main` dalına birleştirilmez.** Oyunun kuralları aynı, görünümü değişik.
Resimler: `deneme/resimler/`.

## Nasıl açılır

1. Godot'u kapat. Repo klasöründe:
   ```
   git fetch
   git switch gercekci-deneme
   git lfs pull
   ```
2. Godot 4.7.2 ile projeyi aç. İlk açılışta modeller ve dokular hazırlanır, bitmesini bekle.
3. Dosya listesinden `deneme/oyna.tscn` sahnesini aç ve **F6**'ya bas (açık sahneyi çalıştır).
   **F5** eski görünümlü asıl oyunu açar.

Deneme kolay olsun diye oyun 500 $ ile başlar ve kürek 8 m uzağa yetişir.
**G**'ye basılı tutunca zaman hızlı akar: sabah, öğlen, akşam ve kısa gece görülebilir. Gün bitince maaşlar yine kesilir.
Çukurda artık görünmez basamak yok: oyuncu ekranda görünen toprağın üstünde yürür (`zemin.gd`), beyaz kare de eğime oturur. İşçi, el arabası ve ekskavatör eski hücre kurallarıyla çalışır.

**Q**: eldeki demirlerden birini yere atar (E ile geri alınır). Araba tutarken çalışmaz.

Geri dönmek için: `git switch main`

## Bilinenler

- Yalnız bir bilgisayarda denendi (RTX 4050). Zayıf ekran kartı için kalite ayarı daha yok.
- Çukurun görüntüsü yumuşak ama çarpışması hâlâ basamaklı.
- `AGENTS.md`'deki "düz renkli, dokusuz, low-poly" kararıyla uyuşmaz. Bu stile geçilecekse önce o karar değişmeli.

## Kaynaklar

Dokular, ağaç modeli ve gökyüzü [Poly Haven](https://polyhaven.com) sitesinden, CC0 lisanslı.
İşçi, ekskavatör, dükkân, depo, pano, araba ve kürek modelleri kodla çizilir.

**Mağaza ve ekran:** Çanta, işçi ve kürek geliştirmeleri mağazada. Kürek **sol tık** ya da **F** ile vurur.
**Kayıt:** Deneme kendi dosyasına kaydeder (`deneme_kaydi.json`), asıl oyunun kaydına dokunmaz. Baştan başlamak için F9'a basılı tut.
