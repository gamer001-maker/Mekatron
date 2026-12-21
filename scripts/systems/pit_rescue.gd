# Çukur kurtarma: oyuncu çıkışı olmayan bir çukurda kalırsa ekranda yazı çıkar;
# T'ye basılı tutunca oyuncu çukurdan çıkabileceği en yakın kenara konur.
class_name PitRescue
extends Node

@export var balance: Stage1Balance

var stuck: bool = false
## Çıkabilen hücreler. Kazı olunca yeniden hesaplanır.
var _free: Dictionary[Vector2i, bool] = {}
var _dirty: bool = true
var _check_timer: float = 0.0
var _hold: float = 0.0
var _terrain: DigTerrain
var _player: Player


func _ready() -> void:
	_terrain = get_tree().get_first_node_in_group("terrain") as DigTerrain
	EventBus.cell_dug.connect(func(_c: Vector2i, _d: float, _t: Vector3, _n: Node) -> void: _dirty = true)


func _physics_process(delta: float) -> void:
	# Oyuncu bu düğümden sonra hazırlandığı için burada aranır.
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null or _player.vehicle != null or GameState.ui_open:
		_set_stuck(false)
		_hold = 0.0
		return
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = 0.5
		_set_stuck(is_stuck())
	if stuck and Input.is_action_pressed("rescue"):
		_hold += delta
		if _hold >= balance.rescue_hold_time:
			rescue()
	else:
		_hold = 0.0


## Oyuncu çukurdan kendi başına (yürüyerek ya da zıplayarak) çıkamıyor mu.
func is_stuck() -> bool:
	if not _player.is_on_floor():
		return false
	var cell: Vector2i = _terrain.cell_at(_player.global_position)
	if not _terrain.grid.has_cell(cell) or _terrain.depth_of(cell) <= balance.rescue_climb + 0.001:
		return false
	return not _free_cells().has(cell)


## Oyuncuyu çıkabileceği en yakın hücreye koyar.
func rescue() -> void:
	var from: Vector2i = _terrain.cell_at(_player.global_position)
	var best: Vector2i = Vector2i(-1, -1)
	var best_distance: float = INF
	for cell: Vector2i in _free_cells():
		var distance: float = Vector2(cell - from).length_squared()
		# Yumuşak zeminde derin çukurun hemen kenarı kaygandır; oraya konmaz.
		if _terrain.smooth and distance < best_distance and not _terrain.smooth.call("safe_cell", cell):
			continue
		if distance < best_distance:
			best_distance = distance
			best = cell
	_hold = 0.0
	if best.x < 0:
		return
	_player.global_position = _terrain.cell_top(best) + Vector3.UP * 0.05
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_set_stuck(false)
	_check_timer = 0.5
	EventBus.message_requested.emit("MSG_RESCUED")


## Alanın kenarından başlayıp oyuncunun yürüyerek ya da zıplayarak çıkabildiği hücreleri bulur.
## Bir hücreden komşusuna en fazla rescue_climb kadar yukarı çıkılabilir, aşağı her zaman inilir.
func _free_cells() -> Dictionary[Vector2i, bool]:
	if not _dirty:
		return _free
	_dirty = false
	_free.clear()
	var size: int = _terrain.grid.size
	var queue: Array[Vector2i] = []
	for i: int in size:
		for cell: Vector2i in [Vector2i(i, 0), Vector2i(i, size - 1), Vector2i(0, i), Vector2i(size - 1, i)]:
			if not _free.has(cell) and _terrain.depth_of(cell) <= balance.rescue_climb + 0.001:
				_free[cell] = true
				queue.append(cell)
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var next: Vector2i = cell + side
			if _terrain.grid.has_cell(next) and not _free.has(next) \
					and _terrain.depth_of(next) <= _terrain.depth_of(cell) + balance.rescue_climb + 0.001:
				_free[next] = true
				queue.append(next)
	return _free


func _set_stuck(value: bool) -> void:
	if value != stuck:
		stuck = value
		EventBus.stuck_changed.emit(stuck)
