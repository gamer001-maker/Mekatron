# Ekskavatör satıcısı: mağazadan ekskavatör alınınca onu bekleme yerine getirir.
class_name ExcavatorDealer
extends Node3D

@export var excavator_scene: PackedScene
## Yeni ekskavatörün duracağı yer ve yönü.
@export var spot: Marker3D


func _ready() -> void:
	EventBus.item_bought.connect(_on_item_bought)


func deliver() -> Excavator:
	var excavator: Excavator = excavator_scene.instantiate() as Excavator
	add_child(excavator)
	excavator.global_transform = spot.global_transform
	excavator.reset_physics_interpolation()
	EventBus.message_requested.emit("MSG_EXCAVATOR_ARRIVED")
	return excavator


func _on_item_bought(item: ShopItem) -> void:
	if item.id == &"excavator":
		deliver()
