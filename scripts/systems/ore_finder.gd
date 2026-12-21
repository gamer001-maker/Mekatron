# Her kazmada demir zarını atar ve çıkan demiri sahneye koyar.
# Şanssızlık sayacı her kazıcı (oyuncu, her işçi) için ayrı tutulur.
class_name OreFinder
extends Node3D

@export var ore: OreDefinition
@export var ore_scene: PackedScene

## Kazıcının kimliği -> art arda boş geçen zar sayısı.
var _misses: Dictionary[int, int] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(SaveSystem.GROUP)
	_rng.randomize()
	EventBus.cell_dug.connect(_on_cell_dug)
	EventBus.ore_thrown.connect(_on_ore_thrown)


## Zar atar. Aynı kazıcı (guaranteed_at - 1) kez boş geçtiyse kesin true döner.
func roll(depth: float, digger_id: int = 0) -> bool:
	var chance: float = ore.chance_at(depth)
	var misses: int = _misses.get(digger_id, 0)
	if misses >= ore.guaranteed_at - 1 or _rng.randf() < chance:
		_misses[digger_id] = 0
		return true
	_misses[digger_id] = misses + 1
	return false


func misses_of(digger: Node) -> int:
	return _misses.get(_id(digger), 0)


func set_misses(digger: Node, value: int) -> void:
	_misses[_id(digger)] = value


## Yerdeki demirleri ve her kazıcının şanssızlık sayacını kaydeder.
func save_state() -> Dictionary:
	var pieces: Array[Array] = []
	for node: Node in get_children():
		if node is OrePiece and not node.is_queued_for_deletion():
			pieces.append(SaveSystem.pack_vector((node as OrePiece).global_position))
	return {
		"pieces": pieces,
		"misses": _diggers().map(func(digger: Node) -> int: return misses_of(digger)),
	}


func load_state(data: Dictionary) -> void:
	for saved: Array in data["pieces"]:
		var piece: OrePiece = ore_scene.instantiate() as OrePiece
		add_child(piece)
		piece.global_position = SaveSystem.unpack_vector(saved)
		piece.reset_physics_interpolation()
	var diggers: Array[Node] = _diggers()
	var misses: Array = data["misses"]
	for i: int in mini(diggers.size(), misses.size()):
		set_misses(diggers[i], int(misses[i]))


## Bütün kazıcılar, hep aynı sırayla: oyuncu, işçiler, ekskavatörler.
func _diggers() -> Array[Node]:
	var list: Array[Node] = []
	for group: StringName in [&"player", &"workers", &"excavators"]:
		list.append_array(get_tree().get_nodes_in_group(group))
	return list


func _on_ore_thrown(from: Vector3, offset: Vector3) -> void:
	var piece: OrePiece = ore_scene.instantiate() as OrePiece
	add_child(piece)
	piece.throw(from, offset)


func _on_cell_dug(_cell: Vector2i, depth: float, top: Vector3, digger: Node) -> void:
	if not roll(depth, _id(digger)):
		return
	var piece: OrePiece = ore_scene.instantiate() as OrePiece
	add_child(piece)
	# Ekskavatör gibi kazıcılar demiri kendi bıraktığı yere düşürür.
	var at: Vector3 = top
	if is_instance_valid(digger) and digger.has_method("ore_drop_point"):
		at = digger.call("ore_drop_point")
	piece.pop_out(at, Vector3(_rng.randf_range(-0.25, 0.25), 0.0, _rng.randf_range(-0.25, 0.25)))
	EventBus.ore_found.emit(at)
	# İşçi kendi bulduğu demiri kendisi toplar.
	if is_instance_valid(digger) and digger.has_method("claim_ore"):
		digger.call("claim_ore", piece)


func _id(digger: Node) -> int:
	return digger.get_instance_id() if is_instance_valid(digger) else 0
