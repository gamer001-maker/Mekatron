# Arazinin ızgara verisi: her hücre kendi derinliğini (darbe sayısı) ve malzemesini tutar.
class_name TerrainGrid
extends RefCounted

enum CellMaterial { SOIL }

var size: int
var _steps: PackedByteArray = PackedByteArray()
var _materials: PackedByteArray = PackedByteArray()


func _init(grid_size: int) -> void:
	size = grid_size
	_steps.resize(size * size)
	_materials.resize(size * size)
	_materials.fill(CellMaterial.SOIL)


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size and cell.y < size


## Hücrenin kaç darbe kazıldığı. Alanın dışı hiç kazılmamış sayılır.
func get_steps(cell: Vector2i) -> int:
	return _steps[cell.y * size + cell.x] if has_cell(cell) else 0


## Bütün hücrelerin darbe sayıları (y * size + x sırasıyla), yalnız okumak için.
func all_steps() -> PackedByteArray:
	return _steps


## Kayıttan gelen darbe sayılarını yükler. Boyutu tutmayan veri yok sayılır.
func load_steps(steps: PackedByteArray) -> bool:
	if steps.size() != size * size:
		return false
	_steps = steps
	return true


func set_steps(cell: Vector2i, steps: int) -> void:
	_steps[cell.y * size + cell.x] = steps


func get_cell_material(cell: Vector2i) -> int:
	return _materials[cell.y * size + cell.x]
