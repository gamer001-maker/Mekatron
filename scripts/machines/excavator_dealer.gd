# Ekskavatör satıcısı: mağazadan ekskavatör alınınca onu bekleme yerine getirir.
class_name ExcavatorDealer
extends Node3D

@export var excavator_scene: PackedScene
## Yeni ekskavatörün duracağı yer ve yönü.
@export var spot: Marker3D


func _ready() -> void:
	add_to_group(SaveSystem.GROUP)
	EventBus.item_bought.connect(_on_item_bought)


func deliver() -> Excavator:
	var excavator: Excavator = _add_excavator(spot.global_transform)
	EventBus.message_requested.emit("MSG_EXCAVATOR_ARRIVED")
	return excavator


func _add_excavator(at: Transform3D) -> Excavator:
	var excavator: Excavator = excavator_scene.instantiate() as Excavator
	add_child(excavator)
	excavator.global_transform = at
	excavator.reset_physics_interpolation()
	return excavator


func save_state() -> Dictionary:
	var list: Array[Dictionary] = []
	for node: Node in get_children():
		if node is Excavator:
			var excavator: Excavator = node as Excavator
			list.append({
				"position": SaveSystem.pack_vector(excavator.global_position),
				"yaw": excavator.rotation.y, "scoop_count": excavator.scoop_count,
				"broken": excavator.broken,
			})
	return {"excavators": list}


func load_state(data: Dictionary) -> void:
	for saved: Dictionary in data["excavators"]:
		var at: Transform3D = Transform3D(Basis(Vector3.UP, saved["yaw"]), SaveSystem.unpack_vector(saved["position"]))
		var excavator: Excavator = _add_excavator(at)
		excavator.scoop_count = int(saved["scoop_count"])
		if saved.get("broken", false):
			excavator.break_down(true)


func _on_item_bought(item: ShopItem) -> void:
	if item.id == &"excavator":
		deliver()
