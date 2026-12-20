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

Oyuncu bir kürek ve bir el arabasıyla, kendi arazisinde tek başına başlar.
Hedef his: "her darbede bir şey çıkabilir" heyecanı ve ilk paranın kazanılması.
Bu aşamada oyuncu sıkılmamalı: demir sık çıkar ama az para eder.

### Arazi ve kazma

| Değer | Başlangıç | Not |
| --- | --- | --- |
| Kazı alanı | 100 m × 100 m | Değişebilir |
| Hücre boyutu | 1 m × 1 m | Izgaranın bir karesi |
| Kürek darbesi süresi | 0,8 sn | Animasyon dahil |
| Bir darbenin kazdığı derinlik | 0,25 m | |
| Kürekle en fazla derinlik | 2 m | Daha derini sonraki aşamalarda |

- Oyuncu kazı alanının içinde istediği yeri kazar. Nişangahla baktığı hücre vurgulanır.
- Komşu hücrelerle derinlik farkına sınır yoktur: oyuncu tek bir hücreyi 2 m'ye kadar kazabilir.
  Çukurdan çıkmak için yana doğru kazarak kendine basamak açar. Bu yüzden karakter 0,25 m'lik
  basamakları zıplamadan çıkabilmelidir.
- Teknik not: 100 × 100 alan 10.000 hücre demek. Arazi mesh'i parçalara (chunk) bölünmeli,
  bir kazıda sadece o parça yeniden üretilmeli.

### Demir bulma

Her kürek darbesinde, kazılan hücrenin yeni derinliğine göre şans zarı atılır:

| Hücre derinliği | Darbe başına demir şansı |
| --- | --- |
| 0 - 1 m | %5 |
| 1 - 2 m | %10 |

- **Şanssızlık koruması:** Arka arkaya 19 darbede demir çıkmazsa 20. darbede kesin çıkar.
  Sayaç her demir bulunduğunda sıfırlanır.
  Bu koruma ortalama şansı yükseltir: yüzeyde yaklaşık %7,7, derinde yaklaşık %11,4. Böyle kalacak.
- Hedef tempo: dakikada yaklaşık 40 darbeyle yüzeyde dakikada 2, 1 metreden sonra dakikada 4 demir.
- Bulunan demir, kazılan hücrenin üstünde küçük bir parça olarak fırlar. Kısa bir parlama ve
  "buldum" sesi olur.

### Nadir buluntular (fikir aşamasında)

- Çok düşük bir olasılıkla demir yerine nadir eşyalar çıkabilir: antika eşyalar, altın külçesi.
- Her nadir buluntu oyun içi bir başarımla bağlantılı olur.
- Henüz belirlenecekler: eşya listesi, çıkma şansları, satılabilir mi yoksa koleksiyonda mı
  durur, hangi aşamada devreye girer.

### Taşıma: el arabası

- Oyuncu elinde en fazla **3 demir** taşıyabilir. Yerdeki demire bakıp **E** ile alır.
- Elindeki demirlerin hepsini el arabasına bakıp **E** ile içine atar. Demir arabada görünür.
- Araba doluysa **E**, elde demir olsa da arabayı tutar.
- El arabası kapasitesi: **10 demir**.
- El arabasını itmek için kollarına bakıp **E** ile tutar. İterken yürüme hızı **%60**'a düşer ve
  kazamaz. Tekrar **E** ile bırakır.
- Demir yerde kalırsa kaybolmaz.

### Satış

- Satış noktası: kazı alanının kenarında bir hurdacı tezgâhı.
  Oyuncu uzakta kazmayı seçerse satışa daha uzun yol yürür.
- El arabası tezgâhın önündeki satış alanına itilince içindeki bütün demir satılır.
  Elde taşınan demir de tezgâha bakıp **E** ile tek tek satılabilir.
- Demirin birim fiyatı: **$1**.
- Satışta para sayacı artarken kısa bir "kasa" sesi çalar.

### Hedef tempo

| Oyun süresi | Ne oluyor |
| --- | --- |
| 0:00 | Oyun başlar. Kürek elde, el arabası yanında, satış tezgâhı görünür. |
| ~0:30 | İlk demir bulunur. |
| ~5:00 | El arabası dolar (10 demir), ilk satış: $10. |
| ~15:00 | 2. aşamaya geçecek para birikir (yaklaşık 30-40 demir). İlk işçinin fiyatı buna göre belirlenir (yaklaşık $30). |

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
