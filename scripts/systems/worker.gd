# İşçi: yakındaki kazılabilir hücreyi seçer, oraya yürür ve kürekle kazar.
# Elinde yeterli demir olunca depoya taşır. Maaş borcu varken durur.
class_name Worker
extends Node3D

enum State { SEARCH, WALK, DIG, STOPPED }

const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
## Arama bu kadar hücreden sonra durur (her arama tek seferlik, her karede değil).
const SEARCH_LIMIT: int = 6000
const CLAIM_DELAY: float = 0.6
const STUCK_WAIT: float = 3.0

var economy: EconomyBalance
var crew: WorkerCrew
var carried: int = 0
## Şu an kazmak için seçtiği hücre. Başka işçi aynı hücreyi seçmez.
var target: Vector2i = Vector2i(-1, -1)
var state: State = State.SEARCH
var delivered: int = 0
## Ödenmemiş maaşı. Sıfırdan büyükken bu işçi çalışmaz.
var unpaid: int = 0

var _terrain: DigTerrain
var _path: Array[Vector3] = []
var _after_walk: Callable
var _timer: float = 0.0
var _struck: bool = false
var _anim: float = 0.0

@onready var _body: Node3D = $Body
@onready var _shovel: Node3D = $Body/Shovel
@onready var _load: Node3D = $Body/Load
@onready var _alert: Label3D = $Alert


func _ready() -> void:
	add_to_group("workers")
	_terrain = get_tree().get_first_node_in_group("terrain") as DigTerrain
	_load.visible = false
	_alert.visible = false


func _physics_process(delta: float) -> void:
	if unpaid > 0:
		_alert.visible = true
		return
	_alert.visible = state == State.STOPPED
	match state:
		State.SEARCH:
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


func _process(delta: float) -> void:
	_anim += delta
	_body.position.y = absf(sin(_anim * 9.0)) * 0.05 if state == State.WALK else 0.0
	if state == State.DIG:
		var t: float = clampf(_timer / economy.worker_dig_time, 0.0, 1.0)
		_shovel.rotation.x = lerpf(-1.1, 0.5, smoothstep(0.25, 0.45, t)) * (1.0 - smoothstep(0.6, 1.0, t))
	else:
		_shovel.rotation.x = 0.0


## Yeni işçi depoda başlar ve işe yürür.
func start(at: Vector3) -> void:
	global_position = at
	state = State.SEARCH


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
	if carried >= economy.worker_hand_capacity:
		_go_deliver()
		return
	var start: Vector2i = current_cell() if _in_field() else crew.gate_cell()
	var parents: Dictionary[Vector2i, Vector2i] = _reachable(start)
	for radius: int in crew.search_radii():
		var choice: Array[Vector2i] = _best_target(parents, radius)
		if not choice.is_empty():
			target = choice[0]
			_walk_cells(_cells_to(parents, choice[1]), _begin_dig)
			return
	if carried > 0:
		_go_deliver()
	else:
		_stop()


## Başlangıçtan yürüyerek varılabilen hücreler (hücre -> bir önceki hücre).
func _reachable(start: Vector2i) -> Dictionary[Vector2i, Vector2i]:
	var parents: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	var head: int = 0
	while head < queue.size() and head < SEARCH_LIMIT:
		var cell: Vector2i = queue[head]
		head += 1
		for side: Vector2i in SIDES:
			var next: Vector2i = cell + side
			if _terrain.grid.has_cell(next) and not parents.has(next) and _terrain.is_step(cell, next):
				parents[next] = cell
				queue.append(next)
	return parents


## Çalışma alanında kazılacak hücreyi ve yanında durulacak hücreyi seçer.
## Önce en sığ hücreler kazılır: alan kat kat iner, tek sıra hendek açılmaz.
## Aynı derinlikte olanlardan işçiye en yakını seçilir. Bulamazsa boş dizi döner.
func _best_target(parents: Dictionary[Vector2i, Vector2i], radius: int) -> Array[Vector2i]:
	var anchor: Vector2i = crew.work_anchor
	var here: Vector2i = current_cell() if _in_field() else crew.gate_cell()
	var best: Array[Vector2i] = []
	var best_score: float = INF
	for y: int in range(anchor.y - radius, anchor.y + radius + 1):
		for x: int in range(anchor.x - radius, anchor.x + radius + 1):
			var cell: Vector2i = Vector2i(x, y)
			if (cell - anchor).length_squared() > radius * radius or not _can_work_on(cell):
				continue
			for side: Vector2i in SIDES:
				var stand: Vector2i = cell + side
				if not parents.has(stand):
					continue
				var score: float = _terrain.depth_of(cell) * 1000.0 + Vector2(stand - here).length()
				if score < best_score:
					best_score = score
					best = [cell, stand]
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


func _cells_to(parents: Dictionary[Vector2i, Vector2i], cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [cell]
	while parents[cell] != cell:
		cell = parents[cell]
		cells.push_front(cell)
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
	if not _struck and _timer >= economy.worker_dig_time * 0.45:
		_struck = true
		_terrain.dig(target, self)
	if _timer >= economy.worker_dig_time:
		state = State.SEARCH


func _go_deliver() -> void:
	target = Vector2i(-1, -1)
	if not _in_field():
		_path = [crew.depot_point()]
		_after_walk = _finish_delivery
		state = State.WALK
		return
	var start: Vector2i = current_cell()
	var parents: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	var head: int = 0
	while head < queue.size() and head < SEARCH_LIMIT:
		var cell: Vector2i = queue[head]
		head += 1
		if crew.is_exit(cell):
			_walk_cells(_cells_to(parents, cell), func() -> void: pass)
			_path.append(crew.gate_point(cell))
			_path.append(crew.depot_point())
			_after_walk = _finish_delivery
			return
		for side: Vector2i in SIDES:
			var next: Vector2i = cell + side
			if _terrain.grid.has_cell(next) and not parents.has(next) and _terrain.is_step(cell, next):
				parents[next] = cell
				queue.append(next)
	_stop()


func _finish_delivery() -> void:
	if carried > 0:
		GameState.depot_ore += carried
		delivered += carried
		carried = 0
	_load.visible = false
	state = State.SEARCH


func _stop() -> void:
	target = Vector2i(-1, -1)
	_timer = STUCK_WAIT
	state = State.STOPPED


func _face(point: Vector3) -> void:
	var flat: Vector3 = Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if flat.length_squared() > 0.0001:
		rotation.y = atan2(-flat.x, -flat.z)
