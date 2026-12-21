# Yerdeki demir parçası: topraktan fırlar, zemine oturur, E ile ele alınır.
class_name OrePiece
extends StaticBody3D

const POP_VELOCITY: float = 3.2
const GRAVITY: float = 9.8
const REST_OFFSET: float = 0.12
const THROW_VELOCITY: float = 1.5

var _vertical_speed: float = 0.0
var _slide: Vector3 = Vector3.ZERO
## Oyuncu attıysa yere değince ses çıkarır.
var _thrown: bool = false
var _terrain: DigTerrain

@onready var _flash: OmniLight3D = $Flash
@onready var _sparkle: CPUParticles3D = $Sparkle
@onready var _drop_sound: AudioStreamPlayer3D = $DropSound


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


## Oyuncunun elinden atılır: düz yerde offset kadar öteye düşer.
func throw(from: Vector3, offset: Vector3) -> void:
	global_position = from
	rotation.y = randf() * TAU
	reset_physics_interpolation()
	_thrown = true
	_vertical_speed = THROW_VELOCITY
	var fall: float = maxf(from.y - _terrain.ground_height(from) - REST_OFFSET, 0.0)
	_slide = offset * GRAVITY / (THROW_VELOCITY + sqrt(THROW_VELOCITY * THROW_VELOCITY + 2.0 * GRAVITY * fall))


func _physics_process(delta: float) -> void:
	# Altındaki hücre kazılırsa parça da aşağı düşer.
	var rest: float = _terrain.ground_height(global_position) + REST_OFFSET
	if _vertical_speed <= 0.0 and global_position.y <= rest + 0.001:
		global_position.y = rest
		_vertical_speed = 0.0
		_slide = Vector3.ZERO
		if _thrown:
			_thrown = false
			_drop_sound.play()
		return
	_vertical_speed -= GRAVITY * delta
	# Atılan parça çukurun duvarına çarparsa duvarın dibine düşer.
	if _thrown and _terrain.ground_height(global_position + _slide * delta) > global_position.y:
		_slide = Vector3.ZERO
	global_position += (_slide + Vector3.UP * _vertical_speed) * delta
	global_position.y = maxf(global_position.y, rest)


func get_prompt() -> String:
	return "PROMPT_HAND_FULL" if GameState.is_hand_full() else "PROMPT_TAKE"


func interact(_player: Player) -> void:
	if not GameState.is_hand_full():
		GameState.hand_ore += 1
		queue_free()
