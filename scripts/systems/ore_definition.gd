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
## Ekskavatör derinlikleri: very_deep_from metreden sonra ve deepest_from metreden sonra şans.
@export_range(0.0, 1.0) var very_deep_chance: float = 0.12
@export var very_deep_from: float = 2.0
@export_range(0.0, 1.0) var deepest_chance: float = 0.14
@export var deepest_from: float = 4.0
## Şanssızlık koruması: en geç bu darbede kesin çıkar.
@export var guaranteed_at: int = 20


## Hücre bu derinliğe inince darbe başına demir şansı. Sınır derinlik bir üstteki banda sayılır.
func chance_at(depth: float) -> float:
	if depth > deepest_from + 0.001:
		return deepest_chance
	if depth > very_deep_from + 0.001:
		return very_deep_chance
	if depth > deep_from + 0.001:
		return deep_chance
	return shallow_chance
