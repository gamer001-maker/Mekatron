# Mekatron — oyun tasarım dokümanı

Bu dosya oyunun nasıl oynandığını anlatır. Kodu yazan kişi ve AI ajanları mekanikleri buradan okur.
Sorumlu: Mehmet.

## Çekirdek döngü

Kaz → maden bul → sat → yatırım yap → daha hızlı ve daha derin kaz.

## Genel kararlar

- **Para birimi:** Dolar ($). Türkçe ve İngilizce sürümde aynı.
- **Kazılan toprak:** Yok olur. Yığın ya da satılabilir toprak yok.
- Bu dosyadaki bütün sayılar başlangıç değeridir. Oyunda `data/` dosyalarından ya da `@export`
  değişkenlerden okunur, koda yazılmaz. Test sırasında değişmeleri beklenir.

## Aşama 1: Kürekçi

Oyuncu bir kürek ve bir el arabasıyla, küçük bir arazide tek başına başlar.
Hedef his: "her darbede bir şey çıkabilir" heyecanı ve ilk paranın kazanılması.

### Arazi ve kazma

| Değer | Başlangıç | Not |
| --- | --- | --- |
| Hücre boyutu | 1 m × 1 m | Izgaranın bir karesi |
| Kürek darbesi süresi | 0,8 sn | Animasyon dahil |
| Bir darbenin kazdığı derinlik | 0,25 m | |
| Kürekle en fazla derinlik | 2 m | Daha derini sonraki aşamalarda |
| Komşu hücreyle en fazla derinlik farkı | 0,5 m | Aşağıdaki "basamak kuralı" |

- Oyuncu nişangahla baktığı hücreyi kazar. Kazılabilir hücre vurgulanır.
- **Basamak kuralı:** Bir hücre, komşularından en fazla 0,5 m daha derin olabilir. Kural
  aşılacaksa darbe işe yaramaz ve kısa bir "kürek sekti" sesi çalar. Bu sayede oyuncu hiçbir
  zaman çıkamayacağı bir çukura düşmez ve derine inmek için alanı genişletmesi gerekir.

### Demir bulma

Her kürek darbesinde, kazılan hücrenin yeni derinliğine göre şans zarı atılır:

| Hücre derinliği | Darbe başına demir şansı |
| --- | --- |
| 0 - 0,5 m | %1 |
| 0,5 - 1 m | %2,5 |
| 1 - 2 m | %4 |

- **Şanssızlık koruması:** Arka arkaya 60 darbede demir çıkmazsa 61. darbede kesin çıkar.
  Sayaç her demir bulunduğunda sıfırlanır.
- Hedef tempo: dakikada yaklaşık 40 darbe ve karışık derinlikle **dakikada ortalama 1 demir**.
- Bulunan demir, kazılan hücrenin üstünde küçük bir parça olarak fırlar. Kısa bir parlama ve
  "buldum" sesi olur.

### Taşıma: el arabası

- Oyuncu elinde en fazla **1 demir** taşıyabilir. Yerdeki demire bakıp **E** ile alır.
- Elindeki demiri el arabasına bakıp **E** ile içine atar. Demir arabada görünür.
- El arabası kapasitesi: **10 demir**.
- El arabasını itmek için kollarına bakıp **E** ile tutar. İterken yürüme hızı **%60**'a düşer ve
  kazamaz. Tekrar **E** ile bırakır.
- Demir yerde kalırsa kaybolmaz.

### Satış

- Satış noktası: arazinin kenarında bir hurdacı tezgâhı, başlangıç kazı alanına yaklaşık 30 m.
- El arabası tezgâhın önündeki satış alanına itilince içindeki bütün demir satılır.
  Elde taşınan demir de tezgâha bakıp **E** ile tek tek satılabilir.
- Demirin birim fiyatı: **$10**.
- Satışta para sayacı artarken kısa bir "kasa" sesi çalar.

### Hedef tempo

| Oyun süresi | Ne oluyor |
| --- | --- |
| 0:00 | Oyun başlar. Kürek elde, el arabası yanında, satış tezgâhı görünür. |
| ~1:00 | İlk demir bulunur. |
| ~10:00 | El arabası dolar (10 demir), ilk satış: $100. |
| ~15:00 | 2. aşamaya geçecek para birikir. İlk işçinin fiyatı buna göre belirlenir (yaklaşık $150). |

### Bu aşamada olmayanlar

Gün döngüsü, yorgunluk, kürek yükseltmesi ve mağaza 2. aşamada gelir.

## Aşama 2: İlk işçiler

- İşçi fiyatı ve maaşı:
- İşçinin kazma hızı:
- Maaş ödenmezse ne olur:

## Aşama 3: Makineleşme

- Ekskavatör fiyatı:
- Bir seferde kaç hücre kazar:
- Arıza mekaniği:

## Ekonomi tablosu

Tüm denge sayıları ayrıca bir tabloda tutulur. Buradaki sayılar oradan kopyalanır,
oyundaki karşılıkları `data/` klasöründedir.
