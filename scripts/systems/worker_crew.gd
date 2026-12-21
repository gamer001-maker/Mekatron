# İşçi ekibi: mağazadan işçi alınınca depoda yeni işçi çıkarır,
# işçilere depo ve alana giriş noktalarını, hangi hücrenin dolu olduğunu söyler.
class_name WorkerCrew
extends Node3D

@export var economy: EconomyBalance
@export var worker_scene: PackedScene
## İşçilerin demiri bıraktığı ve yeni işçinin çıktığı nokta (depo önü).
@export var depot_marker: Marker3D
## Kazı alanına girilen nokta (alanın kenarının hemen dışı).
@export var gate_marker: Marker3D

## İşçilerin çalıştığı alanın ortası. İşçi alınınca oyuncunun kazdığı yere göre seçilir.
var work_anchor: Vector2i = Vector2i(-1, -1)

var _terrain: DigTerrain
var _player: Node3D
var _last_search_frame: int = -1


func _ready() -> void:
	add_to_group(SaveSystem.GROUP)
	_terrain = get_tree().get_first_node_in_group("terrain") as DigTerrain
	EventBus.item_bought.connect(_on_item_bought)


func workers() -> Array[Worker]:
	var list: Array[Worker] = []
	for node: Node in get_children():
		if node is Worker:
			list.append(node)
	return list


func hire() -> Worker:
	work_anchor = _choose_anchor()
	var worker: Worker = _add_worker(depot_point() + Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6)))
	EventBus.worker_hired.emit(workers().size())
	return worker


func _add_worker(at: Vector3) -> Worker:
	var worker: Worker = worker_scene.instantiate() as Worker
	worker.economy = economy
	worker.crew = self
	add_child(worker)
	worker.start(at)
	return worker


func save_state() -> Dictionary:
	return {
		"anchor": [work_anchor.x, work_anchor.y],
		"workers": workers().map(func(worker: Worker) -> Dictionary: return worker.save_state()),
	}


func load_state(data: Dictionary) -> void:
	work_anchor = Vector2i(int(data["anchor"][0]), int(data["anchor"][1]))
	for saved: Dictionary in data["workers"]:
		_add_worker(SaveSystem.unpack_vector(saved["position"])).load_state(saved)


## Çalışma alanının yarıçapları (hücre). Önce dar alanda, yer kalmazsa daha geniş alanda arar.
func search_radii() -> Array[int]:
	var base: int = economy.worker_zone_radius + workers().size()
	return [base, base + 4, base + 8, base + 14]


## Oyuncunun kazdığı yerlerin derinliğe göre ağırlıklı ortası; hiç kazılmadıysa kapıdan
## alanın içine doğru bir nokta. Dükkân tarafındaki kenardan uzak tutulur.
func _choose_anchor() -> Vector2i:
	var grid: TerrainGrid = _terrain.grid
	var sum: Vector2 = Vector2.ZERO
	var weight: float = 0.0
	for y: int in grid.size:
		for x: int in grid.size:
			var depth: float = _terrain.depth_of(Vector2i(x, y))
			if depth > 0.0:
				sum += Vector2(x, y) * depth
				weight += depth
	var gate: Vector2i = _terrain.cell_at(gate_marker.global_position)
	var anchor: Vector2 = sum / weight if weight > 0.0 else Vector2(gate.x, gate.y - economy.worker_default_distance)
	var keep_out: int = economy.worker_edge_buffer + economy.worker_zone_radius
	return Vector2i(clampi(roundi(anchor.x), keep_out, grid.size - 1 - keep_out),
		clampi(roundi(anchor.y), keep_out, grid.size - 1 - keep_out))


## Dükkân tarafındaki kenara yakın şerit: işçiler buradan geçer ama kazmaz.
func is_reserved_edge(cell: Vector2i) -> bool:
	return cell.y >= _terrain.grid.size - economy.worker_edge_buffer


func depot_point() -> Vector3:
	return depot_marker.global_position


## Maaşını bekleyen işçinin duracağı yer: deponun önünde yan yana dizilirler.
func waiting_point(worker: Worker) -> Vector3:
	var index: int = workers().find(worker)
	return depot_point() + Vector3(-0.8 - 0.9 * (index / 5), 0.0, 0.9 * (index % 5))


## Kapıya en yakın, dışarıdan girilebilen kenar hücresi.
func gate_cell() -> Vector2i:
	var gate: Vector2i = _terrain.cell_at(gate_marker.global_position)
	var edge: int = _terrain.grid.size - 1
	gate.y = clampi(gate.y, 0, edge)
	for offset: int in _terrain.grid.size:
		for x: int in [gate.x - offset, gate.x + offset]:
			if is_exit(Vector2i(x, gate.y)):
				return Vector2i(x, gate.y)
	return gate


## Alanın kapı tarafındaki kenarında ve dışarıdaki zeminle bir basamak farkında mı.
func is_exit(cell: Vector2i) -> bool:
	return _terrain.grid.has_cell(cell) and cell.y == _terrain.grid.size - 1 \
		and _terrain.depth_of(cell) <= _terrain.balance.dig_step + 0.001


## Kenar hücresinin hemen dışındaki nokta.
func gate_point(edge_cell: Vector2i) -> Vector3:
	var top: Vector3 = _terrain.cell_top(edge_cell)
	return Vector3(top.x, 0.0, gate_marker.global_position.z)


## Aynı fizik adımında yalnız bir işçi yer ya da yol arar; ötekiler bir sonraki adımı bekler.
## Böylece çok işçi aynı anda arayıp oyunu takmaz.
func take_search_turn() -> bool:
	var frame: int = Engine.get_physics_frames()
	if frame == _last_search_frame:
		return false
	_last_search_frame = frame
	return true


func is_taken(cell: Vector2i, asking: Worker) -> bool:
	for worker: Worker in workers():
		if worker != asking and (worker.target == cell or worker.current_cell() == cell):
			return true
	for excavator: Node in get_tree().get_nodes_in_group("excavators"):
		if (excavator as Excavator).covers_cell(cell):
			return true
	return false


## Oyuncunun durduğu hücreye ya da hemen yanına işçi kazmaz.
func near_player(cell: Vector2i) -> bool:
	# Oyuncu bu düğümden sonra hazırlandığı için burada aranır.
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return false
	var player_cell: Vector2i = _terrain.cell_at(_player.global_position)
	return absi(player_cell.x - cell.x) <= 1 and absi(player_cell.y - cell.y) <= 1


func _on_item_bought(item: ShopItem) -> void:
	if item.id == &"worker":
		hire()
