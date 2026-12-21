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

- Oyuncunun çantası **3 demir** alır; mağazadan 5, sonra 8 demire çıkar. Yerdeki demire bakıp **E** ile alır,
  **Q** ile yere atar. Kürek **sol tık** ya da **F** ile vurur.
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

## Ortak: gün döngüsü, mağaza, depo

- **Oyun günü:** 10 gerçek dakika. Güneş gün boyunca gökte ilerler, gece yoktur.
  Gün sonunda maaşlar kesilir ve ekranda kısa bir gün özeti çıkar (kazanç, maaş).
- **Mağaza:** Hurdacı tezgâhının yanında bir pano. Bakıp **E** ile açılır. Liste `data/` altındaki
  ürün dosyalarından gelir: işçi, kürek yükseltmesi, merdiven, ekskavatör.
  Para yetmeyen ürün soluk görünür. Ofis aşamasında aynı liste oyun içi bilgisayara taşınır.
- **Depo:** Tezgâhın yanında bir sandık. İşçiler buldukları demiri buraya getirir. Oyuncu da elindeki
  demiri **E** ile ya da el arabasını depo alanına iterek boşaltabilir. Depoya bakıp **E** ile içindeki
  bütün demir satılır. Kapasite sınırı yoktur.
- **Kürek yükseltmesi (öneri, Mehmet onayı bekliyor):** Kürek 2 m'de kalacağı için derinlik
  yükseltmesi yok, yalnız hız var. Hız I: $10, darbe süresi 0,8 → 0,68 sn.
  Hız II: $25, 0,68 → 0,56 sn. Dakika modelinde ekskavatör anı Hız I ile ~42-43 dk,
  Hız I + II ile ~46-47 dk olur. İkinci seviye 40 dk hedefini uzattığı için Hız II 3. aşamaya da kayabilir.

## Aşama 2: İlk işçiler

Hedef his: "artık ben kazmasam da para geliyor". Sorun: maaş.

| Değer | Başlangıç | Not |
| --- | --- | --- |
| İlk işçi | $20 | Mağazadan alınır, depo yanında belirir |
| Her yeni işçide artış | $5 | 2. işçi $25, 3. işçi $30 |
| İşçinin net hızı | Dakikada ~1,4 demir, son geliştirmede ~2,5 | Kazma, yürüme ve depoya taşıma dahil |
| Maaş | Günde $5 | Gün sonunda otomatik kesilir |

- İşçi kürekle kazar, oyuncuyla aynı kurallar: darbe başına aynı şans tablosu, en fazla 2 m.
- **Çalışma alanı:** İşçi alınınca çalışma alanı seçilir: oyuncunun kazdığı yerlerin ortası
  (derinliğe göre ağırlıklı). Oyuncu hiç kazmadıysa kapıdan 12 hücre içeride bir nokta. Alanın
  yarıçapı 4 + işçi sayısı hücre; orada yer kalmazsa işçiler alanı adım adım genişletir.
- İşçi alandaki **en sığ** hücreyi kazar (aynı derinlikte olanlardan kendine en yakınını). Böylece
  alan kat kat iner, tek sıra hendek açılmaz. Dükkân tarafındaki kenarın 4 hücrelik şeridine kazmaz,
  oradan yalnız geçer.
- **Geliştirme (Osman, 21 Ara):** İşçi başta 1 demir taşır. Mağazadaki işçi geliştirmesi bütün işçileri
  birden etkiler: 2, 3, 5 demir taşırlar ve daha hızlı kazarlar.
- Çantası dolunca ya da kazacak yer kalmayınca bulduğu demiri depoya taşır.
- **Kimseyi hapsetmeme kuralı:** İşçi bir hücreyi ancak hiçbir komşusu ondan yüksekte değilse kazar.
  Böylece hiçbir basamak 0,25 m'yi geçmez, çukurlar basamaklı bir kase gibi açılır ve her işçi her
  zaman alandan çıkabilir. Alanın kenarındaki hücreler (dışarısı 0 m sayılır) işçilerce kazılmaz.
- İşçi oyuncunun durduğu hücreye ve hemen yanına kazmaz. İki işçi aynı hücreyi seçmez.
- Oyuncu kazarak bir işçinin yolunu keserse işçi "!" gösterir ve 3 saniye sonra depoya döner (geçici).
- İşçinin darbe süresi 1,7 sn, yürüme hızı 3,2 m/sn. Otomatik testte 3 geliştirmesiz işçiyle işçi
  başına dakikada ~1,4 demir (alan depoya yakınken) ve ~0,9 demir (alan 40 m uzaktayken), son
  geliştirmede ~2,5 demir (yakın) ölçüldü.
  Uzak kazmak yürüme yüzünden daha az getirir. Kesin ayar #46'da.
- **Maaş ödenmezse:** Maaşlar işçi işçi ödenir, önce en eski işçiye. Parası ödenen işçi çalışmaya
  devam eder; parası yetmeyen işçi alacaklı kalır ve durur (başında "!" çıkar). Para gelince alacaklı
  işçiler sırayla ödenir ve işe döner. Bir işçiye maaşının bir kısmı ödenmez, para cepte kalır.
  Duran işçinin çantasında demir varsa önce onu depoya bırakır, sonra deponun yanında bekler; böylece
  oyuncu o demiri satıp maaşı ödeyebilir (Osman, 21 Ara).
  İşten ayrılmazlar, para eksiye düşmez. (Osman, 21 Ara: 8 $ ve 2 işçiyle ikisinin de durması yanlıştı.)

## Aşama 3: Makineleşme

Hedef his: "tek kepçede bir avuç toprak değil, koca bir parça". Sorun: arıza.

| Değer | Başlangıç | Not |
| --- | --- | --- |
| Ekskavatör | $120 | Hedef: oyunun ~40. dakikasında alınabilmesi |
| Bir kepçe | 3 × 3 hücre, her biri 0,25 m | Her hücre ayrı bir demir zarı |
| Kepçe süresi | 6 sn | Zayıf kalırsa 5 sn (fiyat ve 40 dk değişmez) |
| En fazla derinlik | 6 m | Kürek 2 m'de kalır |
| Çıkabildiği basamak | 0,5 m | |
| Arıza | ~150 kepçede bir | Tamiri $25 |

- Oyuncu ekskavatöre **E** ile biner ve iner. Sürerken elle kazamaz.
- Satın alınan ekskavatör dükkânın soluna gelir. **W/S** ileri-geri, **A/D** döndürür, fare kabinden
  etrafa baktırır. **Sol tık** dururken bir kepçe başlatır; kepçe bitene kadar sürülmez ve inilmez.
- Kepçe ekskavatörün 3,3 m önündeki 3 × 3 hücreyi kazar. İçinde işçi ya da yaya oyuncu olan hücre
  atlanır. İşçiler ekskavatörün altına ve kepçe alanına kazmaz.
- **Basamak:** Paletlerin bastığı noktalar arasında 0,5 m'den büyük fark olamaz, olursa ekskavatör
  kenarda durur. Böylece derin çukurun üstünde yarı havada kalmaz ve içine düşmez.
- İnerken oyuncu ekskavatörün sağına konur; orası 0,5 m'den derinse sırayla sol, arka, ön denenir.
- Ekskavatör dakikada ~9 demir çıkarır. Oyuncunun elle kazmasının yerini aldığı için net kazanç
  dakikada ~6,8 demir: $120'ye, yani 6 işçi parasına, ~4,5 işçi kadar net kazanç.
- Bulunan demir kepçenin yanına düşer. Toplamak için el arabası ya da işçiler kullanılır.
- **Arıza:** Her kepçede küçük bir arıza şansı; ortalama 150 kepçede bir (yaklaşık 15 dakika).
  Arızalı ekskavatör duman çıkarır ve kazmaz. Bakıp **E** ile $25 ödenerek tamir edilir.
- **Çukurda kalma (şimdilik):** Oyuncu 0,25 m'lik basamağı yürüyerek, 0,5 m'ye kadarını zıplayarak çıkar.
  Kenara bu yollarla ulaşamadığı bir çukurdaysa ekranda "[T] basılı tut, en yakın kenara çık" yazar;
  T'yi 1 sn basılı tutunca çukurdan çıkabileceği en yakın hücreye konur. Ücretsizdir (Osman, 21 Ara).
  Ayarlar `data/stage1_balance.tres` içinde (`rescue_climb`, `rescue_hold_time`).
- **Derin çukurdan çıkış (sonra):** Mağazada **merdiven** ($10). Bir duvara konur, her yüksekliğe çıkılır.
  Merdiven şimdilik ertelendi.
  El arabası yalnız 0,25 m'lik basamaklardan çıkar; rampayı ekskavatör 3 hücre genişliğinde birkaç
  kepçede açar.

### 2-6 m demir şansı

| Hücre derinliği | Darbe başına şans | Korumayla gerçek şans |
| --- | --- | --- |
| 2 - 4 m | %12 | ~%13,0 |
| 4 - 6 m | %14 | ~%14,7 |

Değerli madenler 4. aşamada gelir; 6 m'ye kadar yalnız demir çıkar.

### Şanssızlık koruması

- Sayaç **her kazıcıya ayrıdır**: oyuncu, her işçi, ekskavatör.
- Ekskavatörde her hücre bir zar sayılır (bir kepçe 9 zar).

## Ekonomi tablosu

Tüm denge sayıları [ekonomi-tablosu.md](ekonomi-tablosu.md) dosyasındadır. Buradaki sayılar
oradan kopyalanır, oyundaki karşılıkları `data/` klasöründedir.
