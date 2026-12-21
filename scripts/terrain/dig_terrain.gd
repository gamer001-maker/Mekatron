# Kazılabilir arazi. Izgarayı parçalar (chunk) halinde çizer;
# bir darbede yalnız değişen parçalar yeniden üretilir.
class_name DigTerrain
extends Node3D

const CHUNK_CELLS: int = 10
const GRASS_LIP: float = 0.08
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

@export var balance: Stage1Balance

var grid: TerrainGrid
## Gerçekçi denemenin yumuşak zemini; yoksa hücreler basamaklıdır.
var smooth: Node = null
var _chunks: Dictionary[Vector2i, StaticBody3D] = {}
var _material: StandardMaterial3D = StandardMaterial3D.new()
var _verts: PackedVector3Array = PackedVector3Array()
var _normals: PackedVector3Array = PackedVector3Array()
var _colors: PackedColorArray = PackedColorArray()


func _ready() -> void:
	add_to_group(SaveSystem.GROUP)
	grid = TerrainGrid.new(balance.grid_size)
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 1.0
	var count: int = ceili(float(balance.grid_size) / CHUNK_CELLS)
	for y: int in count:
		for x: int in count:
			_create_chunk(Vector2i(x, y))


## Kazılan hücreler sıkıştırılıp metne çevrilir (100 × 100 hücre birkaç yüz karakter tutar).
func save_state() -> Dictionary:
	var packed: PackedByteArray = grid.all_steps().compress(FileAccess.COMPRESSION_DEFLATE)
	return {"size": grid.size, "steps": Marshalls.raw_to_base64(packed)}


func load_state(data: Dictionary) -> void:
	var cells: int = int(data["size"]) * int(data["size"])
	var packed: PackedByteArray = Marshalls.base64_to_raw(data["steps"])
	if not grid.load_steps(packed.decompress(cells, FileAccess.COMPRESSION_DEFLATE)):
		push_warning("Kayıttaki arazi boyutu tutmuyor, arazi yüklenmedi.")
		return
	for key: Vector2i in _chunks:
		_rebuild_chunk(key)


func half_extent() -> float:
	return balance.grid_size * balance.cell_size * 0.5


func cell_at(world: Vector3) -> Vector2i:
	var local: Vector3 = to_local(world)
	return Vector2i(
		floori((local.x + half_extent()) / balance.cell_size),
		floori((local.z + half_extent()) / balance.cell_size)
	)


## Işının değdiği noktadan hedef hücreyi bulur. Duvara bakılıyorsa duvarın arkasındaki hücredir.
func target_cell(hit: Vector3, normal: Vector3) -> Vector2i:
	if smooth:
		return smooth.call("cell_under", hit, normal)
	return cell_at(hit - normal * 0.05)


func depth_of(cell: Vector2i) -> float:
	return grid.get_steps(cell) * balance.dig_step


## İki komşu hücre arasında yürünebilir mi (en fazla bir darbelik fark).
func is_step(a: Vector2i, b: Vector2i) -> bool:
	return absf(depth_of(a) - depth_of(b)) <= balance.dig_step + 0.001


func ground_height(world: Vector3) -> float:
	return global_position.y - depth_of(cell_at(world))


## Hücre tabanının orta noktası.
func cell_top(cell: Vector2i) -> Vector3:
	var half: float = half_extent()
	return to_global(Vector3(
		(cell.x + 0.5) * balance.cell_size - half,
		-depth_of(cell),
		(cell.y + 0.5) * balance.cell_size - half
	))


## limit: en fazla derinlik; verilmezse kürek sınırı (balance.max_depth).
func can_dig(cell: Vector2i, limit: float = -1.0) -> bool:
	if limit < 0.0:
		limit = balance.max_depth
	return grid.has_cell(cell) and depth_of(cell) + balance.dig_step <= limit + 0.001


## digger: kazan düğüm (oyuncu, işçi, ekskavatör). Şanssızlık sayacı kazıcı başına tutulur.
func dig(cell: Vector2i, digger: Node = null, limit: float = -1.0) -> bool:
	if not can_dig(cell, limit):
		return false
	grid.set_steps(cell, grid.get_steps(cell) + 1)
	var dirty: Dictionary[Vector2i, bool] = {cell / CHUNK_CELLS: true}
	for side: Vector2i in SIDES:
		if grid.has_cell(cell + side):
			dirty[(cell + side) / CHUNK_CELLS] = true
	for key: Vector2i in dirty:
		_rebuild_chunk(key)
	EventBus.cell_dug.emit(cell, depth_of(cell), cell_top(cell), digger)
	return true


func _create_chunk(key: Vector2i) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.material_override = _material
	body.add_child(mesh_instance)
	body.add_child(CollisionShape3D.new())
	add_child(body)
	_chunks[key] = body
	_rebuild_chunk(key)


func _rebuild_chunk(key: Vector2i) -> void:
	_verts = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	var s: float = balance.cell_size
	var half: float = half_extent()
	for cy: int in range(key.y * CHUNK_CELLS, mini((key.y + 1) * CHUNK_CELLS, grid.size)):
		for cx: int in range(key.x * CHUNK_CELLS, mini((key.x + 1) * CHUNK_CELLS, grid.size)):
			var cell: Vector2i = Vector2i(cx, cy)
			var bottom: float = -depth_of(cell)
			var center: Vector3 = Vector3((cx + 0.5) * s - half, bottom, (cy + 0.5) * s - half)
			var shade: float = _shade(cell)
			_add_quad(center, Vector3.RIGHT * s * 0.5, Vector3.BACK * s * 0.5, Vector3.UP,
				_layer_color(-bottom).darkened(shade))
			# Duvarı her zaman alçakta kalan hücre çizer.
			for side: Vector2i in SIDES:
				var top: float = -depth_of(cell + side)
				if top > bottom:
					_add_wall(center, side, top, bottom, shade)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.set_faces(_verts)
	(_chunks[key].get_child(0) as MeshInstance3D).mesh = mesh
	(_chunks[key].get_child(1) as CollisionShape3D).shape = shape


func _add_wall(center: Vector3, side: Vector2i, top: float, bottom: float, shade: float) -> void:
	var out: Vector3 = Vector3(side.x, 0.0, side.y)
	var along: Vector3 = Vector3(side.y, 0.0, side.x) * balance.cell_size * 0.5
	# Duvar; çimen kenarı, üst toprak ve derin toprak şeritlerine bölünür.
	var cuts: Array[float] = [0.0, -GRASS_LIP, -1.0, -INF]
	var tints: Array[Color] = [Palette.GRASS, Palette.SOIL_TOP, Palette.SOIL_DEEP]
	for i: int in tints.size():
		var hi: float = minf(top, cuts[i])
		var lo: float = maxf(bottom, cuts[i + 1])
		if hi - lo < 0.001:
			continue
		var middle: Vector3 = Vector3(center.x, (hi + lo) * 0.5, center.z) + out * balance.cell_size * 0.5
		_add_quad(middle, along, Vector3.UP * (hi - lo) * 0.5, -out, tints[i].darkened(shade))


func _add_quad(center: Vector3, u: Vector3, v: Vector3, normal: Vector3, color: Color) -> void:
	# Godot'ta ön yüz saat yönündedir; kenar sırası normale göre düzeltilir.
	if u.cross(v).dot(normal) > 0.0:
		u = -u
	var a: Vector3 = center - u - v
	var b: Vector3 = center + u - v
	var c: Vector3 = center + u + v
	var d: Vector3 = center - u + v
	for point: Vector3 in [a, b, c, a, c, d]:
		_verts.append(point)
		_normals.append(normal)
		_colors.append(color)


func _layer_color(depth: float) -> Color:
	if depth < 0.001:
		return Palette.GRASS
	return Palette.SOIL_TOP if depth <= 1.001 else Palette.SOIL_DEEP


## Hücreler birbirinden ayırt edilsin diye çok hafif ton farkı.
func _shade(cell: Vector2i) -> float:
	return float(posmod(hash(cell), 100)) * 0.0008
