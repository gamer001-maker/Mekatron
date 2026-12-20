# Oyun içi zaman: günü ilerletir, güneşi döndürür, gün bitince day_ended yayar.
class_name DayCycle
extends Node

@export var economy: EconomyBalance
@export var sun: DirectionalLight3D


func _process(delta: float) -> void:
	GameState.day_time += delta
	if GameState.day_time >= economy.day_length:
		GameState.day_time -= economy.day_length
		var ended: int = GameState.day
		var income: int = GameState.day_income
		GameState.day += 1
		GameState.day_income = 0
		EventBus.day_ended.emit(ended, income)
	_place_sun()


## Gün ilerledikçe güneş doğudan batıya geçer; gece yoktur.
func _place_sun() -> void:
	var progress: float = GameState.day_time / economy.day_length
	var height: float = lerpf(economy.sun_min_angle, economy.sun_max_angle, sin(progress * PI))
	sun.rotation_degrees = Vector3(-height, lerpf(-110.0, 110.0, progress), 0.0)
