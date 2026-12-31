# Ekskavatör: oyuncu E ile biner ve iner, WASD ile sürer, sol tıkla önündeki 3×3 hücreyi
# tek kepçede kazar. Bulunan demir ekskavatörün yanına düşer. Arada arızalanır; arızalıyken
# duman çıkarır, sürülmez ve kazmaz, dışarıdan E ile para ödenerek tamir edilir.
class_name Excavator
extends AnimatableBody3D

## Paletlerin zemine bastığı noktalar (ekskavatörün kendi ekseninde).
const FOOTPRINT: Array[Vector3] = [Vector3(1.0, 0, 1.4), Vector3(-1.0, 0, 1.4),
	Vector3(1.0, 0, -1.4), Vector3(-1.0, 0, -1.4), Vector3.ZERO]
const ARM_RAISED: float = 0.35
const ARM_LOWERED: float = -0.5
## Kol kepçe süresinin bu oranında kalkmaya başlar.
const ARM_RAISE_START: float = 0.6
## İnerken oyuncunun konulabileceği yerler: sağ, sol, arka, ön.
const EXIT_SPOTS: Array[Vector3] = [Vector3(2.2, 0, 0), Vector3(-2.2, 0, 0), Vector3(0, 0, 2.6), Vector3(0, 0, -2.6)]

@export var settings: ExcavatorBalance
@export_group("Ses")
@export var arm_lower_sound: AudioStream
@export var arm_raise_sound: AudioStream
## Motorun tonu: rölantide ve tam yükte.
@export var engine_idle_pitch: float = 1.0
@export var engine_load_pitch: float = 1.3

var driver: Player = null
var scoop_count: int = 0
var speed: float = 0.0
## Arızalıyken motor durur, ekskavatör sürülmez ve kazmaz.
var broken: bool = false
var _terrain: DigTerrain
## Kepçe başladığından beri geçen süre; kepçe yokken -1.
var _scoop_elapsed: float = -1.0
var _scoop_done: bool = false
var _raise_started: bool = false
## Son fizik karesinde ne kadar hareket ettiği (0-1). Palet sesi ve motor yükü bundan gelir.
var _motion: float = 0.0
## Biten kepçe bir şey kazdıysa sonunda arıza zarı atılır.
var _scoop_dug: bool = false

@onready var _shape: CollisionShape3D = $Shape
@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera
@onready var _arm: Node3D = $Arm
@onready var _drop: Marker3D = $DropPoint
@onready var _dirt: CPUParticles3D = $Dirt
@onready var _dig_sound: AudioStreamPlayer3D = $DigSound
@onready var _engine_sound: LoopSound = $EngineSound
@onready var _track_sound: LoopSound = $TrackSound
@onready var _arm_sound: AudioStreamPlayer3D = $ArmSound
@onready var _smoke: CPUParticles3D = $Smoke
@onready var _breakdown_sound: AudioStreamPlayer3D = $BreakdownSound
@onready var _repair_sound: AudioStreamPlayer3D = $RepairSound
@onready var _denied_sound: AudioStreamPlayer3D = $DeniedSound


func _ready() -> void:
	add_to_group("excavators")
	sync_to_physics = false
	_terrain = get_tree().get_first_node_in_group("terrain") as DigTerrain
	_arm.rotation.x = ARM_RAISED


func get_prompt() -> String:
	return "PROMPT_EXCAVATOR_REPAIR" if broken else "PROMPT_EXCAVATOR_ENTER"


func interact(player: Player) -> void:
	if broken:
		get_viewport().set_input_as_handled()
		repair()
		return
	driver = player
	player.enter_vehicle(self)
	_head.rotation = Vector3.ZERO
	_camera.current = true
	get_viewport().set_input_as_handled()
	EventBus.vehicle_changed.emit(true)


func is_scooping() -> bool:
	return _scoop_elapsed >= 0.0


func _unhandled_input(event: InputEvent) -> void:
	if driver == null or GameState.ui_open:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		_head.rotation.y = clampf(_head.rotation.y - Settings.mouse_turn(motion.relative.x), -2.4, 2.4)
		_head.rotation.x = clampf(_head.rotation.x - Settings.mouse_turn(motion.relative.y), -1.2, 0.7)
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		Input.action_release("dig")
	elif event.is_action_pressed("interact") and not is_scooping():
		get_viewport().set_input_as_handled()
		exit()


func _physics_process(delta: float) -> void:
	_motion = 0.0
	if driver:
		_drive(delta)
		if not is_scooping() and not GameState.ui_open and Input.is_action_pressed("dig") \
				and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			start_scoop()
	_update_scoop(delta)
	_update_sounds(delta)


func _process(_delta: float) -> void:
	var t: float = 0.0
	if is_scooping():
		var p: float = _scoop_elapsed / settings.scoop_time
		t = smoothstep(0.0, 0.5, p) * (1.0 - smoothstep(ARM_RAISE_START, 1.0, p))
	_arm.rotation.x = lerpf(ARM_RAISED, ARM_LOWERED, t)


func _drive(delta: float) -> void:
	var input: Vector2 = Vector2.ZERO
	if not GameState.ui_open and not is_scooping() and not broken:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	drive(-input.y, -input.x, delta)


## throttle: 1 ileri, -1 geri. turn: 1 sola, -1 sağa.
func drive(throttle: float, turn: float, delta: float) -> void:
	speed = move_toward(speed, throttle * settings.drive_speed, settings.acceleration * delta)
	if absf(turn) > 0.01:
		var yaw: float = rotation.y + turn * settings.turn_speed * delta
		if _fits(global_position, yaw):
			rotation.y = yaw
			_motion = 0.7 * absf(turn)
	if absf(speed) > 0.001:
		var next: Vector3 = global_position - global_basis.z * speed * delta
		if _fits(next, rotation.y):
			global_position = next
		else:
			speed = 0.0
	_motion = maxf(_motion, absf(speed) / settings.drive_speed)
	global_position.y = _ground(global_position, rotation.y)


## Yeni konumda basamak sınırını aşmıyor, bir eşyaya ya da işçiye çarpmıyor mu.
## Paletlerin bastığı noktalar arasında climb_height'tan büyük fark olamaz: derin çukurun
## kenarında yarı havada durmaz, kenarda durur.
func _fits(at: Vector3, yaw: float) -> bool:
	var ground: float = _ground(at, yaw)
	var lowest: float = INF
	for point: Vector3 in FOOTPRINT:
		lowest = minf(lowest, _terrain.ground_height(at + point.rotated(Vector3.UP, yaw)))
	if ground - lowest > settings.climb_height + 0.001:
		return false
	if absf(ground - _ground(global_position, rotation.y)) > settings.climb_height + 0.001:
		return false
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _shape.shape
	query.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, ground + 0.05, at.z)) * _shape.transform
	query.collision_mask = 2 | 8
	query.exclude = [get_rid()]
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return false
	for worker: Node in get_tree().get_nodes_in_group("workers"):
		var w: Vector3 = (worker as Node3D).global_position
		if Vector2(w.x - at.x, w.z - at.z).length() < 1.9:
			return false
	return true


## Paletlerin bastığı en yüksek zemin.
func _ground(at: Vector3, yaw: float) -> float:
	var height: float = -INF
	for point: Vector3 in FOOTPRINT:
		height = maxf(height, _terrain.ground_height(at + point.rotated(Vector3.UP, yaw)))
	return height


## Kepçenin kazacağı hücreler: önündeki scoop_size × scoop_size alan.
func scoop_cells() -> Array[Vector2i]:
	var center: Vector2i = _terrain.cell_at(global_position - global_basis.z * settings.reach)
	var half: int = settings.scoop_size / 2
	var cells: Array[Vector2i] = []
	for dy: int in range(-half, half + 1):
		for dx: int in range(-half, half + 1):
			cells.append(center + Vector2i(dx, dy))
	return cells


## Ekskavatörün altında ya da kepçe alanında mı. İşçiler bu hücrelere kazmaz.
func covers_cell(cell: Vector2i) -> bool:
	if cell in scoop_cells():
		return true
	var top: Vector3 = _terrain.cell_top(cell)
	return Vector2(top.x - global_position.x, top.z - global_position.z).length() < 2.3


func start_scoop() -> bool:
	if is_scooping() or absf(speed) > 0.05:
		return false
	if broken:
		if Input.is_action_just_pressed("dig"):
			EventBus.message_requested.emit("MSG_EXCAVATOR_BROKEN")
		return false
	var any: bool = false
	for cell: Vector2i in scoop_cells():
		if _terrain.can_dig(cell, settings.max_depth):
			any = true
	if not any:
		if Input.is_action_just_pressed("dig"):
			EventBus.message_requested.emit("MSG_EXCAVATOR_TOO_DEEP")
		return false
	_scoop_elapsed = 0.0
	_scoop_done = false
	_scoop_dug = false
	_raise_started = false
	_play_arm(arm_lower_sound)
	return true


func _update_scoop(delta: float) -> void:
	if not is_scooping():
		return
	_scoop_elapsed += delta
	if not _scoop_done and _scoop_elapsed >= settings.scoop_time * 0.5:
		_scoop_done = true
		_dig_area()
	if not _raise_started and _scoop_elapsed >= settings.scoop_time * ARM_RAISE_START:
		_raise_started = true
		_play_arm(arm_raise_sound)
	if _scoop_elapsed >= settings.scoop_time:
		_scoop_elapsed = -1.0
		if _scoop_dug and randf() < settings.breakdown_chance:
			break_down()


## Arıza: motor durur, duman çıkar. Kayıttan yüklenirken (quiet) ses ve mesaj olmaz.
func break_down(quiet: bool = false) -> void:
	broken = true
	speed = 0.0
	_smoke.emitting = true
	if not quiet:
		_breakdown_sound.play()
		EventBus.message_requested.emit("MSG_EXCAVATOR_BROKEN")


## Para yetiyorsa tamir eder, yetmiyorsa uyarır.
func repair() -> bool:
	if not broken:
		return false
	if GameState.money < settings.repair_cost:
		_denied_sound.play()
		EventBus.message_requested.emit("MSG_EXCAVATOR_REPAIR_NO_MONEY")
		return false
	GameState.money -= settings.repair_cost
	broken = false
	_smoke.emitting = false
	_repair_sound.play()
	EventBus.message_requested.emit("MSG_EXCAVATOR_REPAIRED")
	EventBus.save_requested.emit()
	return true


## Kol inerken ve kalkarken ayrı ses çalar.
func _play_arm(sound: AudioStream) -> void:
	_arm_sound.stream = sound
	_arm_sound.play()


## Motor yalnız sürücü varken çalışır, yük binince tonu yükselir. Paletler yalnız hareket ederken duyulur.
func _update_sounds(delta: float) -> void:
	_engine_sound.follow(1.0 if driver and not broken else 0.0, delta)
	_track_sound.follow(_motion, delta)
	var load_amount: float = 1.0 if is_scooping() else _motion
	_engine_sound.pitch_scale = lerpf(_engine_sound.pitch_scale,
		lerpf(engine_idle_pitch, engine_load_pitch, load_amount), 1.0 - exp(-4.0 * delta))


func _dig_area() -> void:
	var dug: int = 0
	var cells: Array[Vector2i] = scoop_cells()
	for cell: Vector2i in cells:
		if not _someone_on(cell) and _terrain.dig(cell, self, settings.max_depth):
			dug += 1
	if dug == 0:
		return
	scoop_count += 1
	_scoop_dug = true
	_dirt.global_position = _terrain.cell_top(cells[cells.size() / 2]) + Vector3.UP * 0.2
	_dirt.restart()
	_dig_sound.play()


## Hücrede ya da hedefinde bir işçi ya da yaya oyuncu varsa o hücre kazılmaz.
func _someone_on(cell: Vector2i) -> bool:
	for worker: Node in get_tree().get_nodes_in_group("workers"):
		if (worker as Worker).current_cell() == cell or (worker as Worker).target == cell:
			return true
	for player: Node in get_tree().get_nodes_in_group("player"):
		if (player as Node3D).visible and _terrain.cell_at((player as Node3D).global_position) == cell:
			return true
	return false


## OreFinder demiri buraya bırakır: ekskavatörün sağ yanı, zeminin üstü.
func ore_drop_point() -> Vector3:
	var at: Vector3 = _drop.global_position
	at.y = _terrain.ground_height(at) + 0.3
	return at


func exit() -> void:
	if driver == null:
		return
	var ground: float = _ground(global_position, rotation.y)
	var spot: Vector3 = global_position + EXIT_SPOTS[0].rotated(Vector3.UP, rotation.y)
	for offset: Vector3 in EXIT_SPOTS:
		var at: Vector3 = global_position + offset.rotated(Vector3.UP, rotation.y)
		if absf(_terrain.ground_height(at) - ground) <= settings.climb_height + 0.001:
			spot = at
			break
	spot.y = _terrain.ground_height(spot) + 0.05
	var player: Player = driver
	driver = null
	speed = 0.0
	_camera.current = false
	player.exit_vehicle(spot, rotation.y + _head.rotation.y)
	EventBus.vehicle_changed.emit(false)
