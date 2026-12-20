# 2. ve 3. aşamanın genel denge sayıları. Değerler data/economy_balance.tres içindedir.
class_name EconomyBalance
extends Resource

## Bir oyun günü kaç gerçek saniye.
@export var day_length: float = 600.0
## Güneşin gün içindeki en alçak ve en yüksek açısı (derece).
@export var sun_min_angle: float = 25.0
@export var sun_max_angle: float = 60.0
