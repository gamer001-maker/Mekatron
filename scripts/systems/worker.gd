# İşçi: yakındaki kazılabilir hücreyi seçer, oraya yürür ve kürekle kazar.
# Çantası dolunca demiri depoya taşır. Maaşı ödenmezse çantasındakini depoya bırakıp bekler.
class_name Worker
extends Node3D

enum State { SEARCH, WALK, DIG, STOPPED }

const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
## Arama bu kadar hücreden sonra durur (her arama tek seferlik, her karede değil).
const SEARCH_LIMIT: int = 6000
const CLAIM_DELAY: float = 0.6
const STUCK_WAIT: float = 3.0

@export_group("Ses")
@export var grunt_sounds: AudioStream
@export var sigh_sounds: AudioStream
## Kürek darbesinde zorlanma sesi çıkarma ihtimali.
@export_range(0.0, 1.0) var grunt_chance: float = 0.15
## Darbeden sonra ve depoya demir bırakınca oflama ihtimali.
@export_range(0.0, 1.0) var sigh_chance: float = 0.03
@export_range(0.0, 1.0) var delivery_sigh_chance: float = 0.6

var economy: EconomyBalance
var crew: WorkerCrew
var carried: int = 0
## Şu an kazmak için seçtiği hücre. Başka işçi aynı hücreyi seçmez.
var target: Vector2i = Vector2i(-1, -1)
var state: State = State.SEARCH
var delivered: int = 0
## Ödenmemiş maaşı. Sıfırdan büyükken bu işçi kazmaz.
var unpaid: int = 0

var _terrain: DigTerrain
var _path: Array[Vector3] = []
var _after_walk: Callable
var _timer: float = 0.0
var _struck: bool = false
## Depoya demir götürüyor ya da deponun yanındaki bekleme yerine gidiyor.
var _homeward: bool = false
var _anim: float = 0.0
## Yarım kalabilen arazi gezintisi (bkz. _flood_to).
## Hücre numarası (y * boyut + x) -> bir önceki hücrenin numarası; -1 ise henüz varılmadı.
var _parents: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _head: int = 0

@onready var _body: Node3D = $Body
@onready var _shovel: Node3D = $Body/Shovel
@onready var _load: Node3D = $Body/Load
@onready var _alert: Label3D = $Alert
@onready var _dig_sound: AudioStreamPlayer3D = $DigSound
@onready var _voice: AudioStreamPlayer3D = $Voice
@onready var _footsteps: Footsteps = $Footsteps


func _ready() -> void:
	add_to_group("workers")
	_terrain = get_tree().get_first_node_in_group("terrain") as DigTerrain
	_load.visible = false
	_alert.visible = false
	# Her işçinin sesi biraz farklı olsun.
	_voice.pitch_scale = randf_range(0.9, 1.1)


func _physics_process(delta: float) -> void:
	_alert.visible = unpaid > 0 or state == State.STOPPED
	if unpaid > 0 and state != State.STOPPED and not (state == State.WALK and _homeward):
		_quit_work()
		return
	match state:
		State.SEARCH:
			if crew.take_search_turn():
				_search()
		State.WALK:
			_walk(delta)
		State.DIG:
			_dig(delta)
		State.STOPPED:
			_timer -= delta
			if _timer <= 0.0:
				# Yol bulamadı: geçici çözüm olarak depoya döner.
				global_position = crew.depot_point()
				_finish_delivery()


## Maaşı ödenmeyen işçi kazmayı bırakır. Çantasında demir varsa önce depoya götürür:
## yoksa demir çantada kilitli kalır, oyuncu onu satıp maaşı ödeyemezdi.
func _quit_work() -> void:
	target = Vector2i(-1, -1)
	state = State.SEARCH
	if carried > 0 and crew.take_search_turn():
		_go_deliver()


func _process(delta: float) -> void:
	_anim += delta
	_body.position.y = absf(sin(_anim * 9.0)) * 0.05 if state == State.WALK else 0.0
	if state == State.DIG:
		var t: float = clampf(_timer / GameState.worker_dig_time, 0.0, 1.0)
		_shovel.rotation.x = lerpf(-1.1, 0.5, smoothstep(0.25, 0.45, t)) * (1.0 - smoothstep(0.6, 1.0, t))
	else:
		_shovel.rotation.x = 0.0


## Yeni işçi depoda başlar ve işe yürür.
func start(at: Vector3) -> void:
	global_position = at
	state = State.SEARCH


func save_state() -> Dictionary:
	return {
		"position": SaveSystem.pack_vector(global_position), "yaw": rotation.y,
		"carried": carried, "delivered": delivered, "unpaid": unpaid,
	}


## İşçi yüklenince yarım kalan işine değil, yeni bir hücre aramaya başlar.
func load_state(data: Dictionary) -> void:
	rotation.y = data["yaw"]
	carried = int(data["carried"])
	delivered = int(data["delivered"])
	unpaid = int(data["unpaid"])
	_load.visible = carried > 0
	reset_physics_interpolation()


## OreFinder bu işçinin bulduğu demiri verir; kısa süre sonra işçi onu toplar.
func claim_ore(piece: OrePiece) -> void:
	await get_tree().create_timer(CLAIM_DELAY).timeout
	if is_instance_valid(piece):
		piece.queue_free()
		carried += 1
		_load.visible = true


func current_cell() -> Vector2i:
	return _terrain.cell_at(global_position)


func _in_field() -> bool:
	return _terrain.grid.has_cell(current_cell())


func _search() -> void:
	target = Vector2i(-1, -1)
	_homeward = false
	if carried >= GameState.worker_capacity:
		_go_deliver()
		return
	var start: Vector2i = current_cell() if _in_field() else crew.gate_cell()
	_start_flood(start)
	for radius: int in crew.search_radii():
		var choice: Array[Vector2i] = _best_target(radius)
		if not choice.is_empty():
			target = choice[0]
			_walk_cells(_cells_to(choice[1]), _begin_dig)
			return
	if carried > 0:
		_go_deliver()
	else:
		_stop()


## Başlangıçtan yürüyerek varılabilen hücreleri gezmeye başlar.
func _start_flood(start: Vector2i) -> void:
	var size: int = _terrain.grid.size
	_parents.resize(size * size)
	_parents.fill(-1)
	var index: int = start.y * size + start.x
	_parents[index] = index
	_queue = PackedInt32Array([index])
	_head = 0


func _reached(cell: Vector2i) -> bool:
	return _terrain.grid.has_cell(cell) and _parents[cell.y * _terrain.grid.size + cell.x] >= 0


## Hücreye varana kadar gezer, varınca durur; sonraki çağrı kaldığı yerden sürer.
## Bütün araziyi her aramada gezmek oyunu takıyordu. Hücreye yürüyerek varılamıyorsa false döner.
func _flood_to(goal: Vector2i) -> bool:
	while not _reached(goal):
		if _head >= _queue.size() or _head >= SEARCH_LIMIT:
			return false
		_flood_next()
	return true


## Sıradaki hücrenin yürünebilen komşularını ekler ve o hücreyi döndürür.
## Çok sık çalıştığı için hücre numaralarıyla, çağrı yapmadan hesaplar.
func _flood_next() -> Vector2i:
	var size: int = _terrain.grid.size
	var steps: PackedByteArray = _terrain.grid.all_steps()
	var index: int = _queue[_head]
	_head += 1
	var x: int = index % size
	var step: int = steps[index]
	# Sıra SIDES ile aynı: sağ, sol, aşağı, yukarı.
	if x < size - 1 and _parents[index + 1] < 0 and absi(steps[index + 1] - step) <= 1:
		_parents[index + 1] = index
		_queue.append(index + 1)
	if x > 0 and _parents[index - 1] < 0 and absi(steps[index - 1] - step) <= 1:
		_parents[index - 1] = index
		_queue.append(index - 1)
	if index + size < steps.size() and _parents[index + size] < 0 and absi(steps[index + size] - step) <= 1:
		_parents[index + size] = index
		_queue.append(index + size)
	if index >= size and _parents[index - size] < 0 and absi(steps[index - size] - step) <= 1:
		_parents[index - size] = index
		_queue.append(index - size)
	return Vector2i(x, index / size)


## Çalışma alanında kazılacak hücreyi ve yanında durulacak hücreyi seçer.
## Önce en sığ hücreler kazılır: alan kat kat iner, tek sıra hendek açılmaz.
## Aynı derinlikte olanlardan işçiye en yakını seçilir. Bulamazsa boş dizi döner.
func _best_target(radius: int) -> Array[Vector2i]:
	# Önce yol hesaplamadan en iyi hücre seçilir. Yalnız oraya varılamıyorsa
	# gezinti tamamlanmıştır ve varılabilenler arasından yeniden seçilir.
	if _head >= _queue.size() or _head >= SEARCH_LIMIT:
		return _pick_target(radius, true)
	var best: Array[Vector2i] = _pick_target(radius, false)
	if best.is_empty() or _flood_to(best[1]):
		return best
	return _pick_target(radius, true)


func _pick_target(radius: int, only_reached: bool) -> Array[Vector2i]:
	var anchor: Vector2i = crew.work_anchor
	var here: Vector2i = current_cell() if _in_field() else crew.gate_cell()
	var best: Array[Vector2i] = []
	var best_score: float = INF
	for y: int in range(anchor.y - radius, anchor.y + radius + 1):
		for x: int in range(anchor.x - radius, anchor.x + radius + 1):
			var cell: Vector2i = Vector2i(x, y)
			if (cell - anchor).length_squared() > radius * radius or not _terrain.can_dig(cell):
				continue
			var depth_score: float = _terrain.depth_of(cell) * 1000.0
			if depth_score >= best_score:
				continue
			var stand_score: float = best_score
			var stand_cell: Vector2i
			for side: Vector2i in SIDES:
				var stand: Vector2i = cell + side
				if not _terrain.grid.has_cell(stand) or (only_reached and not _reached(stand)):
					continue
				var score: float = depth_score + Vector2(stand - here).length()
				if score < stand_score:
					stand_score = score
					stand_cell = stand
			# En pahalı denetim en sona: yalnız öncekinden iyi olan hücre için yapılır.
			if stand_score < best_score and _can_work_on(cell):
				best_score = stand_score
				best = [cell, stand_cell]
	return best


func _can_work_on(cell: Vector2i) -> bool:
	return _terrain.can_dig(cell) and _keeps_paths(cell) and not crew.is_reserved_edge(cell) \
		and not crew.is_taken(cell, self) and not crew.near_player(cell)


## Hücrenin hiçbir komşusu ondan yüksekte değilse, onu bir darbe kazmak hiçbir komşuyla
## arasındaki basamağı 0,25 m'den fazla yapmaz. Böylece işçiler kimsenin yolunu kesmez,
## çukurlar basamaklı bir kase gibi açılır. Alanın dışı hiç kazılmamış sayılır.
func _keeps_paths(cell: Vector2i) -> bool:
	var depth: float = _terrain.depth_of(cell)
	for side: Vector2i in SIDES:
		if _terrain.depth_of(cell + side) < depth - 0.001:
			return false
	return true


func _cells_to(cell: Vector2i) -> Array[Vector2i]:
	var size: int = _terrain.grid.size
	var cells: Array[Vector2i] = [cell]
	var index: int = cell.y * size + cell.x
	while _parents[index] != index:
		index = _parents[index]
		cells.append(Vector2i(index % size, index / size))
	cells.reverse()
	return cells


## Hücre listesini yürüme noktalarına çevirir. Alanın dışındaysa önce kapıya gider.
func _walk_cells(cells: Array[Vector2i], then: Callable) -> void:
	_path.clear()
	if not _in_field():
		_path.append(crew.gate_point(cells[0]))
	for cell: Vector2i in cells:
		_path.append(_terrain.cell_top(cell))
	_after_walk = then
	state = State.WALK


func _walk(delta: float) -> void:
	if _path.is_empty():
		state = State.SEARCH
		_after_walk.call()
		return
	var goal: Vector3 = _path[0]
	var flat: Vector3 = Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	var step: float = economy.worker_walk_speed * delta
	if flat.length() <= step:
		global_position.x = goal.x
		global_position.z = goal.z
		_path.pop_front()
	else:
		global_position += flat.normalized() * step
		_footsteps.walk(step, _terrain.depth_of(current_cell()))
		_face(goal)
	var ground: float = _terrain.ground_height(global_position)
	global_position.y = move_toward(global_position.y, ground, 4.0 * delta)


func _begin_dig() -> void:
	if not _terrain.can_dig(target):
		state = State.SEARCH
		return
	_face(_terrain.cell_top(target))
	_timer = 0.0
	_struck = false
	state = State.DIG


func _dig(delta: float) -> void:
	_timer += delta
	if not _struck and _timer >= GameState.worker_dig_time * 0.45:
		_struck = true
		if _terrain.dig(target, self):
			_dig_sound.play()
			_speak(grunt_sounds, grunt_chance)
	if _timer >= GameState.worker_dig_time:
		_speak(sigh_sounds, sigh_chance)
		state = State.SEARCH


## İşçi konuşurken ikinci bir ses başlatmaz.
func _speak(sounds: AudioStream, chance: float) -> void:
	if _voice.playing or randf() >= chance:
		return
	_voice.stream = sounds
	_voice.play()


func _go_deliver() -> void:
	target = Vector2i(-1, -1)
	_homeward = true
	if not _in_field():
		_path = [crew.depot_point()]
		_after_walk = _finish_delivery
		state = State.WALK
		return
	_start_flood(current_cell())
	while _head < _queue.size() and _head < SEARCH_LIMIT:
		var cell: Vector2i = _flood_next()
		if crew.is_exit(cell):
			_walk_cells(_cells_to(cell), func() -> void: pass)
			_path.append(crew.gate_point(cell))
			_path.append(crew.depot_point())
			_after_walk = _finish_delivery
			return
	_stop()


func _finish_delivery() -> void:
	if carried > 0:
		GameState.depot_ore += carried
		delivered += carried
		carried = 0
		_speak(sigh_sounds, delivery_sigh_chance)
	_load.visible = false
	state = State.SEARCH
	if unpaid > 0:
		_path = [crew.waiting_point(self)]
		_after_walk = func() -> void: pass
		state = State.WALK


func _stop() -> void:
	target = Vector2i(-1, -1)
	_timer = STUCK_WAIT
	state = State.STOPPED


func _face(point: Vector3) -> void:
	var flat: Vector3 = Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if flat.length_squared() > 0.0001:
		rotation.y = atan2(-flat.x, -flat.z)
