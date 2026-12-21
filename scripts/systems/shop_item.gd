# Mağazadaki bir ürünün tanımı. Örnek: data/shop/shovel_speed_1.tres
class_name ShopItem
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
## Seviyeli ürünlerin ortak adı (Kürek Hız I ve II için "Kürek"). Boşsa name_key yazılır.
@export var line_key: String = ""
@export var icon: Texture2D
@export var description_key: String = ""
@export var price: int = 10
## Her alımda fiyata eklenen tutar (işçi gibi tekrar alınan ürünler için).
@export var price_step: int = 0
## En fazla kaç tane alınır. 0 ise sınırsız.
@export var max_count: int = 1
## Bu ürün görünmeden önce alınmış olması gereken ürün. Boşsa yok.
@export var requires: StringName = &""
@export_group("Etki")
## 0'dan büyükse kürek darbe süresini bu değere indirir.
@export var dig_time: float = 0.0
## 0'dan büyükse oyuncunun çantası bu kadar demir alır.
@export var hand_capacity: int = 0
## 0'dan büyükse her işçi bu kadar demir taşır.
@export var worker_capacity: int = 0
## 0'dan büyükse işçilerin darbe süresini bu değere indirir.
@export var worker_dig_time: float = 0.0


func current_price() -> int:
	return price + price_step * GameState.owned_count(id)


func is_visible_in_shop() -> bool:
	return requires == &"" or GameState.owned_count(requires) > 0


func is_sold_out() -> bool:
	return max_count > 0 and GameState.owned_count(id) >= max_count
