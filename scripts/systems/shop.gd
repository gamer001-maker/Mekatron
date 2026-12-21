# Satın alma kuralları: para düşer, ürün sayılır, ürünün etkisi uygulanır.
# Ürünlerin listesi @export ile verilir (data/shop/ altındaki dosyalar).
class_name Shop
extends Node

@export var items: Array[ShopItem] = []


func _ready() -> void:
	add_to_group("shop")


func visible_items() -> Array[ShopItem]:
	return items.filter(func(item: ShopItem) -> bool: return item.is_visible_in_shop())


## Her ürün serisinden sıradakini verir: Kürek Hız I alınınca yerine II gelir, seri bitince sonuncusu kalır.
func offered_items() -> Array[ShopItem]:
	var offered: Array[ShopItem] = []
	for item: ShopItem in items:
		if item.requires != &"":
			continue
		var current: ShopItem = item
		while current.is_sold_out() and _next_of(current):
			current = _next_of(current)
		offered.append(current)
	return offered


## Ürünün serisindeki seviye (1'den başlar). Tek başına duran üründe 0.
func level_of(item: ShopItem) -> int:
	if item.requires == &"" and _next_of(item) == null:
		return 0
	var level: int = 2 if item.is_sold_out() else 1
	var needed: StringName = item.requires
	while needed != &"":
		level += 1
		var before: Array[ShopItem] = items.filter(func(other: ShopItem) -> bool: return other.id == needed)
		needed = before[0].requires if before else &""
	return level


func _next_of(item: ShopItem) -> ShopItem:
	for other: ShopItem in items:
		if other.requires == item.id:
			return other
	return null


func can_buy(item: ShopItem) -> bool:
	return not item.is_sold_out() and GameState.money >= item.current_price()


func buy(item: ShopItem) -> bool:
	if item.is_sold_out() or not GameState.try_spend(item.current_price()):
		return false
	GameState.owned[item.id] = GameState.owned_count(item.id) + 1
	if item.dig_time > 0.0:
		GameState.dig_time = minf(GameState.dig_time, item.dig_time)
	EventBus.item_bought.emit(item)
	return true
