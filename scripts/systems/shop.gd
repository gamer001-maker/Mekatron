# Satın alma kuralları: para düşer, ürün sayılır, ürünün etkisi uygulanır.
# Ürünlerin listesi @export ile verilir (data/shop/ altındaki dosyalar).
class_name Shop
extends Node

@export var items: Array[ShopItem] = []


func _ready() -> void:
	add_to_group("shop")


func visible_items() -> Array[ShopItem]:
	return items.filter(func(item: ShopItem) -> bool: return item.is_visible_in_shop())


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
