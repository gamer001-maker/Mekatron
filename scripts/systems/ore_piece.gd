# Yerdeki demir parçası: topraktan fırlar, zemine oturur, E ile ele alınır.
class_name OrePiece
extends StaticBody3D

const POP_VELOCITY: float = 3.2
const GRAVITY: float = 9.8
const REST_OFFSET: float = 0.12

var _vertical_speed: float = 0.0
var _slide: Vector3 = Vector3.ZERO
var _terrain: DigTerrain

@onready var _flash: OmniLight3D = $Flash
@onready var _sparkle: CPUParticles3D = $Sparkle


func _ready() -> void:
	_terrain = get_tree().get_first_node_in_group("terrain") as DigTerrain


func pop_out(from: Vector3, offset: Vector3) -> void:
	global_position = from + Vector3.UP * REST_OFFSET
	rotation.y = randf() * TAU
	reset_physics_interpolation()
	_vertical_speed = POP_VELOCITY
	_slide = offset / (2.0 * POP_VELOCITY / GRAVITY)
	_sparkle.restart()
	_flash.light_energy = 3.0
	create_tween().tween_property(_flash, "light_energy", 0.0, 0.7)


func _physics_process(delta: float) -> void:
	# Altındaki hücre kazılırsa parça da aşağı düşer.
	var rest: float = _terrain.ground_height(global_position) + REST_OFFSET
	if _vertical_speed <= 0.0 and global_position.y <= rest + 0.001:
		global_position.y = rest
		_vertical_speed = 0.0
		_slide = Vector3.ZERO
		return
	_vertical_speed -= GRAVITY * delta
	global_position += (_slide + Vector3.UP * _vertical_speed) * delta
	global_position.y = maxf(global_position.y, rest)


func get_prompt() -> String:
	return "PROMPT_HAND_FULL" if GameState.is_hand_full() else "PROMPT_TAKE"


func interact(_player: Player) -> void:
	if not GameState.is_hand_full():
		GameState.hand_ore += 1
		queue_free()
