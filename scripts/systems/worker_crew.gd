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

var _terrain: DigTerrain
var _player: Node3D


func _ready() -> void:
	_terrain = get_tree().get_first_node_in_group("terrain") as DigTerrain
	_player = get_tree().get_first_node_in_group("player") as Node3D
	EventBus.item_bought.connect(_on_item_bought)


func workers() -> Array[Worker]:
	var list: Array[Worker] = []
	for node: Node in get_children():
		if node is Worker:
			list.append(node)
	return list


func hire() -> Worker:
	var worker: Worker = worker_scene.instantiate() as Worker
	worker.economy = economy
	worker.crew = self
	add_child(worker)
	worker.start(depot_point() + Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6)))
	EventBus.worker_hired.emit(workers().size())
	return worker


func depot_point() -> Vector3:
	return depot_marker.global_position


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


func is_taken(cell: Vector2i, asking: Worker) -> bool:
	for worker: Worker in workers():
		if worker != asking and (worker.target == cell or worker.current_cell() == cell):
			return true
	return false


## Oyuncunun durduğu hücreye ya da hemen yanına işçi kazmaz.
func near_player(cell: Vector2i) -> bool:
	if _player == null:
		return false
	var player_cell: Vector2i = _terrain.cell_at(_player.global_position)
	return absi(player_cell.x - cell.x) <= 1 and absi(player_cell.y - cell.y) <= 1


func _on_item_bought(item: ShopItem) -> void:
	if item.id == &"worker":
		hire()
