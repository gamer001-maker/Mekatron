# Hurdacı tezgâhı: satış alanına giren arabadaki demirin hepsini, eldekini E ile tek tek alır.
class_name SellStall
extends StaticBody3D

@onready var _zone: Area3D = $SellZone
@onready var _cash_sound: AudioStreamPlayer = $CashSound


func _ready() -> void:
	EventBus.ore_sold.connect(func(_count: int, _income: int) -> void: _cash_sound.play())


func _physics_process(_delta: float) -> void:
	if GameState.cart_ore == 0:
		return
	for body: Node3D in _zone.get_overlapping_bodies():
		if body is Wheelbarrow:
			GameState.sell_cart_all()


func get_prompt() -> String:
	return "PROMPT_SELL" if GameState.hand_ore > 0 else "PROMPT_STALL"


func interact(_player: Player) -> void:
	GameState.sell_hand_one()
