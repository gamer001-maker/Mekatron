# Mekatron — AI ajanları ve geliştiriciler için kurallar

Bu dosya projenin ortak kural dosyasıdır. Claude (VS Code), Claude CLI ve Antigravity
dahil, bu repoda çalışan her AI ajanı işe başlamadan önce bu dosyayı okur ve kurallara uyar.
Bir kural değişirse sadece bu dosya güncellenir.

## Proje özeti

Mekatron (çalışma adı), PC için Steam'e çıkacak, tek oyunculu, 3D bir maden işletmesi oyunu.
Oyuncu elinde kürekle tek başına başlar. Zamanla işçi alır, makine alır, arazi genişletir ve
sonunda işleri ofisten yöneten bir maden şirketinin patronu olur.

Çekirdek döngü: **kaz → maden bul → sat → yatırım yap → daha hızlı ve daha derin kaz.**

| Aşama | Oyuncu ne yapıyor | Açılan yenilik | Gelen sorun |
| --- | --- | --- | --- |
| 1. Kürekçi | Elle kazıyor, şansa bağlı demir buluyor | Satış, ilk para | Yavaşlık |
| 2. İlk işçiler | İşçi alıyor, işçi de kazıyor | Otomatik üretim | Maaş gideri |
| 3. Makineleşme | Ekskavatör alıyor | Tek seferde geniş alan kazma | Makine arızaları |
| 4. Genişleme | Yan arazi ve sondaj makinesi alıyor | Değerli madenler | Derinleştikçe zorlaşan kazı |
| 5. Patron | Ofis kuruyor, işleri yönetiyor | Yönetim ekranları | Zam talepleri |
| 6. Büyük oyun | Krizleri ve fırsatları yönetiyor | Petrol | Madeni su basması |

**Şu anki kapsam: aşama 1-3.** Aşama 4-6 için kod yazılmaz, sadece not alınır.

## Sabit kararlar

| Konu | Karar |
| --- | --- |
| Motor | Godot 4 (tam sürüm README.md'de). Motor değişmez. |
| Dil | GDScript, statik tiplerle. C# kullanılmaz. |
| Kamera | Birinci şahıs. Ofis aşamasında da değişmez, yönetim oyun içindeki bilgisayar ekranından yapılır. |
| Görsel stil | Düz renkli, dokusuz, stilize low-poly. Referanslar `docs/referans/` içinde. |
| Arazi | Izgara (hücre) tabanlı. Her hücre kendi derinliğini ve malzemesini tutar. |
| Oyun dilleri | Türkçe ve İngilizce. |
| Kayıt | JSON dosyası. |

## Klasör yapısı

```
assets/        Oyuna giren dosyalar: models/, textures/, audio/, fonts/
scenes/        .tscn sahneleri: world/, player/, machines/, ui/
scripts/       .gd scriptleri: systems/, player/, terrain/, machines/, ui/
data/          Denge ve tanım dosyaları (.tres): maden türleri, fiyatlar, makineler
localization/  translations.csv (tüm oyuncu metinleri)
docs/          tasarim/ (oyun tasarımı), referans/ (görsel referanslar)
```

Yeni bir klasör açmadan önce mevcut yapıya uyup uymadığına bak.

## Kod kuralları

- Godot'un resmi GDScript stil rehberine uy: değişken ve fonksiyonlar `snake_case`,
  `class_name` ve node adları `PascalCase`, sabitler `UPPER_SNAKE_CASE`.
- **Statik tip zorunlu:** `var speed: float = 5.0`, `func sell(amount: int) -> void:`.
- Kod ve dosya adları İngilizce, yorumlar Türkçe.
- Her script dosyasının başında bu dosyanın ne işe yaradığını anlatan 1-2 satırlık Türkçe yorum olur.
- **Oyuncuya görünen hiçbir metin koda yazılmaz.** Metin `tr("ANAHTAR")` ile çağrılır ve
  anahtar `localization/translations.csv` dosyasına Türkçe ve İngilizce karşılığıyla eklenir.
- **Denge sayıları koda yazılmaz.** Fiyat, kazma hızı, bulma şansı, maaş gibi değerler `data/`
  altındaki dosyalarda ya da `@export` değişkenlerde tutulur.
- Sistemler birbirini doğrudan çağırmak yerine sinyallerle haberleşir.
  Ortak olaylar `scripts/systems/event_bus.gd` (autoload) üzerinden yayılır.
- Kalıcı oyun durumu (para, envanter, sahip olunan makineler) tek bir yerde,
  `GameState` autoload'unda tutulur.

## Sahne kuralları

- **Aynı `.tscn` dosyasını aynı anda iki kişi düzenlemez.** Çalışmaya başlamadan önce
  kimin hangi sahnede olduğunu konuşun.
- Büyük sahneler küçük alt sahnelere bölünür: oyuncu, her makine, her arayüz paneli ayrı sahne.
- AI ajanları `.tscn` ve `.tres` dosyalarını metin olarak düzenlerken `uid` değerlerini ve
  `ExtResource` / `SubResource` kimliklerini bozmamalıdır. Emin olunmayan durumda yeni node'u
  ayrı bir sahne olarak oluştur ve mevcut sahneye eklenmesini insana bırak.

## Asset kuralları

- 3D modeller `.glb` formatında, **1 birim = 1 metre**, Y ekseni yukarı.
- Dosya adları İngilizce ve `snake_case`: `excavator_small.glb`, `ore_iron.glb`.
- Modeller sadece 12 renklik paleti kullanır, doku kullanılmaz. Renkler ve kullanımı:
  `docs/referans/renk-paleti.md`. Bütün modeller tek doku atlasını paylaşır:
  `assets/textures/palette.png`.
- AI ile üretilen (Meshy, Tripo, Blender MCP) her model oyuna girmeden önce Blender'da
  ölçeği, pivotu ve renkleri düzeltilir, `docs/referans/` görselleriyle karşılaştırılır.
- Büyük dosyalar Git LFS ile tutulur (`.gitattributes` hazır). LFS kurulu değilse commit atılmaz.

## Git iş akışı

1. `main` her zaman çalışır durumda kalır. `main` dalına doğrudan push yapılmaz.
2. Her iş için kısa ömürlü bir dal açılır: `kazma-sistemi`, `isci-ai`, `dukkan-ui`.
3. Commit mesajları Türkçe, kısa ve ne yapıldığını söyler: `Kürekle tek hücre kazma eklendi`.
4. İş bitince GitHub'da Pull Request açılır. Diğer kişi bakar, sonra `main` dalına birleştirilir.

## AI ajanları için çalışma kuralları

- İşe başlamadan önce bu dosyayı ve ilgili `docs/tasarim/` dosyalarını oku.
- Sadece istenen işin dosyalarına dokun. Kapsam dışı bir sorun görürsen düzeltme, not et ve söyle.
- Yeni bir eklenti, kütüphane ya da autoload eklemeden önce insana sor.
- Bir işi bitirdiğinde:
  1. Godot'ta proje hatasız açılıyor ve ilgili sahne çalışıyor mu, kontrol et.
  2. Yeni metin anahtarlarını `translations.csv` dosyasına eklediğinden emin ol.
  3. Ne değiştirdiğini kısa bir özetle anlat.
  4. Bir kural ya da mimari karar değiştiyse bu dosyayı güncelle.

## Görev takibi

Görevler GitHub Issues'ta tutulur: https://github.com/gamer001-maker/Mekatron/issues
İşler kişiye göre bölünmez. Ekip: Mehmet, Osman, Ciro.

- Her Issue'nun başlığında yol haritasındaki sıra numarası var: `[20] Kürekle tek hücre kazma`.
  Küçük numaralı görevler önce yapılır.
- Her faz bir milestone'dur. Şu an açık olan en küçük numaralı fazın görevleri önceliklidir.
- Issue gövdesindeki "Önce bitmesi gerekenler" listesindeki Issue'lar kapanmadan o işe başlanmaz.
- İşe başlayan Issue'ya kendini atar. İş bir Pull Request ile biter, PR açıklamasına
  `Closes #<issue numarası>` yazılır. PR birleşince Issue kendiliğinden kapanır.
- AI ajanları açık görevleri `gh issue list --milestone "<faz adı>"` ile, bir görevin
  ayrıntısını `gh issue view <numara>` ile okur.
- Yol haritası belgesi (insanlar için özet): https://claude.ai/artifact/YYvCd9q1zb75hpt2kS1pFC
