# Birinci şahıs oyuncu: yürüme, zıplama, bakış, basamak çıkma, kürekle kazma ve E ile etkileşim.
class_name Player
extends CharacterBody3D

const MOUSE_SENSITIVITY: float = 0.0022
const GRAVITY: float = 12.0
const ACCELERATION: float = 30.0
const MASK_DIG: int = 1 | 2 | 8
const MASK_INTERACT: int = 1 | 2 | 4 | 8
## Havada bundan uzun kalınca inişte adım sesi çalar (saniye).
const LANDING_AIR_TIME: float = 0.25
## Eldeki demirin atıldığı uzaklık (metre).
const THROW_DISTANCE: float = 1.6
const EYE_HEIGHT: float = 1.55
const SHOVEL_REST: Vector3 = Vector3(0.36, -0.4, -0.55)

@export var balance: Stage1Balance

var cart: Wheelbarrow = null
## Bindiği araç (ekskavatör). Binmişken oyuncu gizlenir ve hareket etmez.
var vehicle: Node3D = null
var target: Vector2i = Vector2i(-1, -1)
## Bastığı zeminin çarpışma katmanı. Gerçekçi denemede yumuşak zemine çevrilir.
var ground_mask: int = 1
var _has_target: bool = false
var _looked_at: Node = null
var _dig_elapsed: float = -1.0
var _dig_hit_done: bool = false
var _camera_offset: float = 0.0
var _air_time: float = 0.0
var _last_prompt: String = ""
var _terrain: DigTerrain

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera
@onready var _shovel: Node3D = $Head/Camera/Shovel
@onready var _hand_ore: Node3D = $Head/Camera/HandOre
@onready var _highlight: CellHighlight = $CellHighlight
@onready var _dirt: CPUParticles3D = $Dirt
@onready var _dig_sound: AudioStreamPlayer = $DigSound
@onready var _footsteps: Footsteps = $Footsteps


func _ready() -> void:
	add_to_group("player")
	add_to_group(SaveSystem.GROUP)
	_terrain = get_tree().get_first_node_in_group("terrain") as DigTerrain
	EventBus.hand_changed.connect(func(count: int) -> void: _hand_ore.visible = count > 0)
	_hand_ore.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func save_state() -> Dictionary:
	return {
		"position": SaveSystem.pack_vector(global_position),
		"yaw": rotation.y, "pitch": _head.rotation.x,
		# Bindiği ekskavatörün sırası; yayaysa -1.
		"vehicle": get_tree().get_nodes_in_group("excavators").find(vehicle),
	}


func load_state(data: Dictionary) -> void:
	global_position = SaveSystem.unpack_vector(data["position"])
	rotation.y = data["yaw"]
	_head.rotation.x = data["pitch"]
	reset_physics_interpolation()
	var excavators: Array[Node] = get_tree().get_nodes_in_group("excavators")
	var index: int = int(data["vehicle"])
	if index >= 0 and index < excavators.size():
		excavators[index].call("interact", self)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.ui_open:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		rotation.y -= motion.relative.x * MOUSE_SENSITIVITY
		_head.rotation.x = clampf(_head.rotation.x - motion.relative.y * MOUSE_SENSITIVITY, -1.5, 1.5)
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		# Oyuna dönmek için yapılan tık kazma sayılmaz.
		Input.action_release("dig")
	elif event.is_action_pressed("interact"):
		_interact()
	elif event.is_action_pressed("drop_ore"):
		_drop_ore()


func _physics_process(delta: float) -> void:
	_move(delta)
	_update_aim()
	_update_dig(delta)


func _process(delta: float) -> void:
	_camera_offset = lerpf(_camera_offset, 0.0, 1.0 - exp(-14.0 * delta))
	# Baş, fare gecikmesin diye gövdenin ara karelerini kendisi izler (top_level).
	_head.global_position = get_global_transform_interpolated().origin \
		+ Vector3.UP * (EYE_HEIGHT + _camera_offset)
	_head.rotation.y = rotation.y
	_pose_shovel()


func _move(delta: float) -> void:
	var input: Vector2 = Vector2.ZERO
	if not GameState.ui_open:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var speed: float = balance.walk_speed * (balance.cart_speed_factor if cart else 1.0)
	var wish: Vector3 = (basis * Vector3(input.x, 0.0, input.y)) * speed
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(wish, ACCELERATION * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	var was_on_floor: bool = is_on_floor()
	if not was_on_floor:
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump") and cart == null and not GameState.ui_open:
		velocity.y = balance.jump_velocity
	var before: Vector3 = global_position
	if was_on_floor and velocity.y <= 0.0:
		_step_up(delta)
	move_and_slide()
	if cart:
		_push_cart(before)
	if was_on_floor and is_on_floor():
		_camera_offset = clampf(_camera_offset + before.y - global_position.y, -0.6, 0.6)
	_update_footsteps(before, delta)


func _update_footsteps(before: Vector3, delta: float) -> void:
	if not is_on_floor():
		_air_time += delta
		return
	var depth: float = _terrain.depth_of(_terrain.cell_at(global_position))
	if _air_time > LANDING_AIR_TIME:
		_footsteps.step(depth)
	_air_time = 0.0
	_footsteps.walk(Vector2(global_position.x - before.x, global_position.z - before.z).length(), depth)


## Bir darbelik (0,25 m) basamakları zıplamadan çıkar.
func _step_up(delta: float) -> void:
	var motion: Vector3 = Vector3(velocity.x, 0.0, velocity.z) * delta
	if motion.length_squared() < 0.000001 or not test_move(global_transform, motion):
		return
	var lift: Vector3 = Vector3.UP * balance.step_height
	var lifted: Transform3D = global_transform.translated(lift)
	if test_move(global_transform, lift) or test_move(lifted, motion):
		return
	var landing: KinematicCollision3D = KinematicCollision3D.new()
	if test_move(lifted.translated(motion), -lift, landing) and landing.get_normal().y > 0.7:
		var height: float = balance.step_height + landing.get_travel().y
		if height > 0.01:
			global_position.y += height + 0.005


func _push_cart(before: Vector3) -> void:
	var gap_before: float = cart.gap
	cart.follow(self)
	if cart.gap > Wheelbarrow.DROP_GAP:
		release_cart()
	elif cart.gap > 0.2 and cart.gap >= gap_before:
		# Araba takıldı: oyuncu da arabanın içine yürüyemez.
		global_position.x = before.x
		global_position.z = before.z


func _ray(mask: int) -> Dictionary:
	var from: Vector3 = _camera.global_position
	var to: Vector3 = from - _camera.global_basis.z * (minf(balance.reach, 5.0) if mask == MASK_INTERACT else balance.reach)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, (mask & ~1) | ground_mask, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)


func _update_aim() -> void:
	_has_target = false
	_looked_at = null
	var prompt: String = ""
	if cart:
		prompt = "PROMPT_RELEASE"
	else:
		var hit: Dictionary = _ray(MASK_DIG)
		if hit and (hit["collider"] as CollisionObject3D).collision_layer & ground_mask:
			target = _terrain.target_cell(hit["position"], hit["normal"])
			_has_target = _terrain.grid.has_cell(target)
		var seen: Dictionary = _ray(MASK_INTERACT)
		if seen and (seen["collider"] as Node).has_method("interact"):
			_looked_at = seen["collider"]
			prompt = _looked_at.call("get_prompt")
	if _has_target:
		_highlight.show_cell(_terrain.cell_top(target), _terrain.can_dig(target))
	else:
		_highlight.hide()
	if prompt != _last_prompt:
		_last_prompt = prompt
		EventBus.prompt_changed.emit(prompt)


func _interact() -> void:
	if cart:
		release_cart()
	elif is_instance_valid(_looked_at):
		_looked_at.call("interact", self)


## Eldeki demirlerden birini öne, yere atar. Önü kapalıysa engelin berisine düşer.
func _drop_ore() -> void:
	if GameState.hand_ore == 0 or cart != null:
		return
	var from: Vector3 = global_position + Vector3.UP * 1.1
	var forward: Vector3 = -global_basis.z
	var reach: float = THROW_DISTANCE + 0.3
	# Alçaktan bakılır: tezgâh ve el arabası da engel sayılsın.
	var low: Vector3 = global_position + Vector3.UP * 0.35
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		low, low + forward * reach, MASK_DIG, [get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		reach = low.distance_to(hit["position"])
	GameState.hand_ore -= 1
	EventBus.ore_thrown.emit(from, forward * maxf(reach - 0.3, 0.0))


func enter_vehicle(new_vehicle: Node3D) -> void:
	if cart:
		release_cart()
	vehicle = new_vehicle
	_dig_elapsed = -1.0
	velocity = Vector3.ZERO
	_highlight.hide()
	_set_active(false)
	_last_prompt = ""
	EventBus.prompt_changed.emit("")


func exit_vehicle(at: Vector3, yaw: float) -> void:
	vehicle = null
	global_position = at
	rotation.y = yaw
	_head.rotation.x = 0.0
	velocity = Vector3.ZERO
	_set_active(true)
	reset_physics_interpolation()
	_camera.current = true


func _set_active(active: bool) -> void:
	visible = active
	$Shape.disabled = not active
	set_physics_process(active)
	set_process(active)
	set_process_unhandled_input(active)


func hold_cart(new_cart: Wheelbarrow) -> void:
	cart = new_cart
	_dig_elapsed = -1.0
	cart.grab(self)


func release_cart() -> void:
	cart.release()
	cart = null


func _update_dig(delta: float) -> void:
	if _dig_elapsed >= 0.0:
		_dig_elapsed += delta
		if not _dig_hit_done and _dig_elapsed >= _impact_time():
			_dig_hit_done = true
			_strike()
		if _dig_elapsed >= GameState.dig_time:
			_dig_elapsed = -1.0
	if _dig_elapsed < 0.0 and cart == null and _has_target and not GameState.ui_open \
			and Input.is_action_pressed("dig"):
		if _terrain.can_dig(target):
			_dig_elapsed = 0.0
			_dig_hit_done = false
		elif Input.is_action_just_pressed("dig"):
			EventBus.message_requested.emit("MSG_TOO_DEEP")


## Kürek yükseltilince vuruş anı da darbe süresiyle orantılı kısalır.
func _impact_time() -> float:
	return balance.dig_impact_time * GameState.dig_time / balance.dig_time


func _strike() -> void:
	if not _has_target or not _terrain.dig(target, self):
		return
	_dig_sound.play()
	_dirt.global_position = _terrain.cell_top(target) + Vector3.UP * 0.1
	_dirt.color = Palette.SOIL_TOP if _terrain.depth_of(target) <= 1.001 else Palette.SOIL_DEEP
	_dirt.restart()


## Geçici kazma animasyonu: geri çek, sapla, toprağı savur.
func _pose_shovel() -> void:
	_shovel.visible = cart == null
	var offset: Vector3 = Vector3.ZERO
	var tilt: float = 0.0
	if _dig_elapsed >= 0.0:
		var hit: float = _impact_time()
		var raised: Vector3 = Vector3(0.0, 0.16, 0.2)
		var planted: Vector3 = Vector3(-0.1, -0.12, -0.4)
		if _dig_elapsed < hit * 0.55:
			var t: float = smoothstep(0.0, hit * 0.55, _dig_elapsed)
			offset = raised * t
			tilt = 0.45 * t
		elif _dig_elapsed < hit:
			var t: float = pow((_dig_elapsed - hit * 0.55) / (hit * 0.45), 2.0)
			offset = raised.lerp(planted, t)
			tilt = lerpf(0.45, -0.55, t)
		else:
			var t: float = smoothstep(hit, GameState.dig_time, _dig_elapsed)
			offset = planted.lerp(Vector3.ZERO, t) + Vector3(0.12, 0.14, 0.0) * sin(t * PI)
			tilt = lerpf(-0.55, 0.0, t) + 0.4 * sin(t * PI)
	_shovel.position = SHOVEL_REST + offset
	_shovel.rotation = Vector3(tilt, 0.12, 0.0)
