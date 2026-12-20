# Bir maden türünün tanımı: fiyatı ve bulunma şansı. Örnek: data/ore_iron.tres
class_name OreDefinition
extends Resource

@export var name_key: String = "ORE_IRON"
@export var price: int = 1
## deep_from metreye kadar (dahil) darbe başına şans.
@export_range(0.0, 1.0) var shallow_chance: float = 0.05
## deep_from metreden sonra darbe başına şans.
@export_range(0.0, 1.0) var deep_chance: float = 0.1
@export var deep_from: float = 1.0
## Şanssızlık koruması: en geç bu darbede kesin çıkar.
@export var guaranteed_at: int = 20
