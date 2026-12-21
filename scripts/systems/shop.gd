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
		if _previous_of(item) or not item.is_visible_in_shop():
			continue
		var current: ShopItem = item
		while current.is_sold_out() and _next_of(current):
			current = _next_of(current)
		offered.append(current)
	return offered


## Ürünün serisindeki seviye (1'den başlar). Tek başına duran üründe 0.
func level_of(item: ShopItem) -> int:
	if item.line_key == "":
		return 0
	var level: int = 2 if item.is_sold_out() else 1
	var before: ShopItem = _previous_of(item)
	while before:
		level += 1
		before = _previous_of(before)
	return level


## Aynı serinin bir önceki ürünü; serinin ilkiyse null.
func _previous_of(item: ShopItem) -> ShopItem:
	for other: ShopItem in items:
		if other.id == item.requires and other.line_key == item.line_key and item.line_key != "":
			return other
	return null


func _next_of(item: ShopItem) -> ShopItem:
	for other: ShopItem in items:
		if _previous_of(other) == item:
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
	GameState.hand_capacity = maxi(GameState.hand_capacity, item.hand_capacity)
	GameState.worker_capacity = maxi(GameState.worker_capacity, item.worker_capacity)
	if item.worker_dig_time > 0.0:
		GameState.worker_dig_time = minf(GameState.worker_dig_time, item.worker_dig_time)
	EventBus.item_bought.emit(item)
	return true
