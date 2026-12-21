# 2. ve 3. aşamanın genel denge sayıları. Değerler data/economy_balance.tres içindedir.
class_name EconomyBalance
extends Resource

## Yeni oyunun başlangıç parası: ilk işçiyi hemen almaya yeter.
@export var starting_money: int = 20
## Bir oyun günü kaç gerçek saniye.
@export var day_length: float = 600.0
## Güneşin gün içindeki en alçak ve en yüksek açısı (derece).
@export var sun_min_angle: float = 25.0
@export var sun_max_angle: float = 60.0

@export_group("İşçi")
## Gün sonunda işçi başına kesilen maaş.
@export var worker_wage: int = 5
## İşçinin bir kürek darbesi (saniye). Net hızı dakikada ~2 demir tutacak şekilde ayarlanır.
@export var worker_dig_time: float = 1.7
@export var worker_walk_speed: float = 3.2
## İşçi elinde bu kadar demir olunca depoya gider.
@export var worker_hand_capacity: int = 3
## Çalışma alanının yarıçapı (hücre); her işçi bir hücre ekler.
@export var worker_zone_radius: int = 4
## Oyuncu hiç kazmadıysa çalışma alanı kapıdan bu kadar hücre içeride olur.
@export var worker_default_distance: int = 12
## Dükkân tarafındaki kenarın bu kadar hücresine işçi kazmaz.
@export var worker_edge_buffer: int = 4
