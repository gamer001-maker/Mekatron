# Mağaza panosu: bakıp E'ye basınca mağaza paneli açılır.
class_name ShopBoard
extends StaticBody3D


func get_prompt() -> String:
	return "PROMPT_SHOP"


func interact(_player: Player) -> void:
	EventBus.shop_requested.emit()
