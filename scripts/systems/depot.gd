# Depo: elden ya da el arabasından demir boşaltılır, E ile içindekinin hepsi satılır.
# İşçiler buldukları demiri buraya getirir.
class_name Depot
extends StaticBody3D

@onready var _zone: Area3D = $UnloadZone
@onready var _count: Label3D = $Count
@onready var _drop_sound: AudioStreamPlayer3D = $DropSound


func _ready() -> void:
	EventBus.depot_changed.connect(_show_count)
	_show_count(GameState.depot_ore)


func _physics_process(_delta: float) -> void:
	if GameState.cart_ore == 0:
		return
	for body: Node3D in _zone.get_overlapping_bodies():
		if body is Wheelbarrow:
			GameState.depot_ore += GameState.cart_ore
			GameState.cart_ore = 0
			_drop_sound.play()


func get_prompt() -> String:
	if GameState.hand_ore > 0:
		return "PROMPT_DEPOT_PUT"
	return "PROMPT_DEPOT_SELL" if GameState.depot_ore > 0 else "PROMPT_DEPOT_EMPTY"


func interact(_player: Player) -> void:
	if GameState.hand_ore > 0:
		GameState.depot_ore += GameState.hand_ore
		GameState.hand_ore = 0
		_drop_sound.play()
	else:
		GameState.sell_depot_all()


func _show_count(count: int) -> void:
	_count.text = str(count)
