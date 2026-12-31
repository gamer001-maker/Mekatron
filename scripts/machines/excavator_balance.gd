# Ekskavatörün denge sayıları. Değerler data/excavator_balance.tres içindedir.
class_name ExcavatorBalance
extends Resource

## Bir kepçenin süresi (saniye). Kazma bu sürenin ortasında olur.
@export var scoop_time: float = 6.0
## Ekskavatörün kazabildiği en fazla derinlik (metre). Kürek 2 m'de kalır.
@export var max_depth: float = 6.0
## Kepçe alanının ortasının ekskavatörün ortasına uzaklığı (metre).
@export var reach: float = 3.3
## Kepçe alanı (size × size hücre).
@export var scoop_size: int = 3
## Çıkıp inebildiği en yüksek basamak (metre).
@export var climb_height: float = 0.5
@export var drive_speed: float = 3.0
@export var acceleration: float = 4.0
## Dönüş hızı (radyan / saniye).
@export var turn_speed: float = 1.1
## Her kepçeden sonra arızalanma şansı (0-1). 1/150 ≈ 0.0067: ortalama 150 kepçede bir.
@export_range(0.0, 1.0, 0.0001) var breakdown_chance: float = 0.0067
## Tamir ücreti ($).
@export var repair_cost: int = 25
