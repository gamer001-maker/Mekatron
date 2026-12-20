# Her kürek darbesinde demir zarını atar ve çıkan demiri sahneye koyar.
class_name OreFinder
extends Node3D

@export var ore: OreDefinition
@export var ore_scene: PackedScene

var misses: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	EventBus.cell_dug.connect(_on_cell_dug)


## Zar atar. Arka arkaya (guaranteed_at - 1) boş darbeden sonra kesin true döner.
func roll(depth: float) -> bool:
	var chance: float = ore.deep_chance if depth > ore.deep_from + 0.001 else ore.shallow_chance
	if misses >= ore.guaranteed_at - 1 or _rng.randf() < chance:
		misses = 0
		return true
	misses += 1
	return false


func _on_cell_dug(_cell: Vector2i, depth: float, top: Vector3) -> void:
	if not roll(depth):
		return
	var piece: OrePiece = ore_scene.instantiate() as OrePiece
	add_child(piece)
	piece.pop_out(top, Vector3(_rng.randf_range(-0.25, 0.25), 0.0, _rng.randf_range(-0.25, 0.25)))
	EventBus.ore_found.emit(top)
