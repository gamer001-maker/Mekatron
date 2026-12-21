# El arabası: içine demir konur, kollarından tutulup itilir. Yüksekliğini araziden alır.
class_name Wheelbarrow
extends AnimatableBody3D

## Araba hedefinden bu kadar geride kalırsa elden çıkar.
const DROP_GAP: float = 1.1
const HOLD_DISTANCE: float = 1.45
const FALL_SPEED: float = 4.0
const MOVE_STEP: float = 0.06

@export var balance: Stage1Balance

## Arabanın olması gereken yere uzaklığı.
var gap: float = 0.0
var _holder: Player = null
var _leaving: Player = null
var _terrain: DigTerrain
var _last_position: Vector3

@onready var _load: Node3D = $Load
@onready var _shape: CollisionShape3D = $Shape
@onready var _drop_sound: AudioStreamPlayer3D = $DropSound
@onready var _roll_sound: LoopSound = $RollSound


func _ready() -> void:
	add_to_group(SaveSystem.GROUP)
	_terrain = get_tree().get_first_node_in_group("terrain") as DigTerrain
	EventBus.cart_changed.connect(_show_load)
	_show_load(GameState.cart_ore)
	_last_position = global_position


func _physics_process(delta: float) -> void:
	global_position.y = move_toward(global_position.y, _ground(global_position), FALL_SPEED * delta)
	_update_roll_sound(delta)
	# Bırakan oyuncu arabadan uzaklaşana kadar çarpışma kapalı kalır.
	if _leaving and _flat_distance(_leaving.global_position, global_position) > 1.3:
		_leaving.remove_collision_exception_with(self)
		_leaving = null


func save_state() -> Dictionary:
	return {"position": SaveSystem.pack_vector(global_position), "yaw": rotation.y}


func load_state(data: Dictionary) -> void:
	global_position = SaveSystem.unpack_vector(data["position"])
	rotation.y = data["yaw"]
	_last_position = global_position
	reset_physics_interpolation()


## Araba yalnız itilirken ses çıkarır; hızlandıkça ses yükselir.
func _update_roll_sound(delta: float) -> void:
	var speed: float = _flat_distance(global_position, _last_position) / delta
	_last_position = global_position
	var full_speed: float = balance.walk_speed * balance.cart_speed_factor
	_roll_sound.follow(speed / full_speed if _holder else 0.0, delta)


func get_prompt() -> String:
	if GameState.is_cart_full():
		return "PROMPT_CART_FULL"
	return "PROMPT_PUT" if GameState.hand_ore > 0 else "PROMPT_HOLD"


func interact(player: Player) -> void:
	# Araba doluysa eldeki demirle de tutulabilir, yoksa satışa götürülemez.
	if GameState.hand_ore == 0 or GameState.is_cart_full():
		player.hold_cart(self)
	else:
		var count: int = mini(GameState.hand_ore, balance.cart_capacity - GameState.cart_ore)
		GameState.hand_ore -= count
		GameState.cart_ore += count
		_drop_sound.play()


func grab(player: Player) -> void:
	_holder = player
	_leaving = null
	gap = _flat_distance(_goal(player), global_position)
	player.add_collision_exception_with(self)


func release() -> void:
	_leaving = _holder
	_holder = null


## Oyuncunun önündeki yere küçük adımlarla gider; yüksek basamakta ya da engelde durur.
func follow(player: Player) -> void:
	var goal: Vector3 = _goal(player)
	for i: int in 4:
		var flat: Vector3 = Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
		var step: Vector3 = flat.limit_length(MOVE_STEP)
		if step.length() < 0.001:
			break
		if not _try_move(step) and not _try_move(Vector3(step.x, 0.0, 0.0)):
			_try_move(Vector3(0.0, 0.0, step.z))
	rotation.y = lerp_angle(rotation.y, player.rotation.y, 0.25)
	gap = _flat_distance(goal, global_position)


func _goal(player: Player) -> Vector3:
	return player.global_position - player.global_basis.z * HOLD_DISTANCE


func _try_move(step: Vector3) -> bool:
	if step.length_squared() < 0.0000001:
		return false
	var next: Vector3 = global_position + step
	var rise: float = _ground(next) - global_position.y
	if rise > balance.step_height or _hits_prop(next + Vector3.UP * maxf(rise, 0.0)):
		return false
	next.y += maxf(rise, 0.0)
	global_position = next
	return true


func _hits_prop(at: Vector3) -> bool:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _shape.shape
	query.transform = Transform3D(global_basis, at) * _shape.transform
	query.collision_mask = 2
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Arabanın bastığı en yüksek zemin.
func _ground(at: Vector3) -> float:
	var height: float = -INF
	for corner: Vector3 in [Vector3(0.25, 0, 0.3), Vector3(-0.25, 0, 0.3),
			Vector3(0.25, 0, -0.45), Vector3(-0.25, 0, -0.45)]:
		height = maxf(height, _terrain.ground_height(at + corner.rotated(Vector3.UP, rotation.y)))
	return height


func _show_load(count: int) -> void:
	for i: int in _load.get_child_count():
		(_load.get_child(i) as Node3D).visible = i < count


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
