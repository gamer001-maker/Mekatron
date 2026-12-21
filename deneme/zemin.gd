# DENEME: oyuncunun bastığı yumuşak zemin. Çukurun ekranda görünen yüzeyini çarpışma olarak kurar.
# İşçi, araba ve ekskavatör hücre kurallarını kullanmaya devam eder; bu katmana yalnız oyuncu basar.
extends Node3D

const LAYER := 32
const PER := 4  # metre başına örnek
const SIDE := 100 * PER + 1
const CHUNK := 10 * PER
const HALF := 50 * PER
const WARP := 16 * PER  # yüzey kaydırma deseni 16 m'de bir tekrar eder
const ROUGH := 11 * PER  # pürüz deseni 11 m'de bir tekrar eder
## Bir fizik adımında en çok bu kadar hücre işlenir; ekskavatörün 9 hücresi birkaç adıma yayılır.
const PER_STEP := 3

var kit: Node
var t: DigTerrain
var player: Player
var raw := PackedFloat32Array()
var high := PackedFloat32Array()
var known := PackedFloat32Array()
## Her örnek için: ilk hücre (x, z) ve beşer ağırlık
var base_x := PackedInt32Array()
var base_z := PackedInt32Array()
var wx := PackedFloat32Array()
var wz := PackedFloat32Array()
var off := PackedVector2Array()
var rough := PackedFloat32Array()
var queue: Array[Vector2i] = []
var dirty: Dictionary[Vector2i, bool] = {}
var shapes: Dictionary[Vector2i, HeightMapShape3D] = {}
var frame: MeshInstance3D
var framed := Vector3i(-1, -1, -1)
var cost := 0.0


func setup_ground(main: Node, k: Node) -> void:
	kit = k
	t = main.get_node("Terrain")
	player = main.get_node("Player")
	raw.resize(SIDE * SIDE)
	high.resize(SIDE * SIDE)
	known.resize(10000)
	_tables()
	for key: Vector2i in t._chunks:
		(t._chunks[key] as StaticBody3D).collision_layer = 1 | LAYER
	(main.get_node("Surroundings") as StaticBody3D).collision_layer |= LAYER
	for y in 100:
		for x in 100:
			_apply(Vector2i(x, y))
	_flush_shapes()
	EventBus.cell_dug.connect(_on_dug)
	t.smooth = self
	player.ground_mask = LAYER
	player.collision_mask = (player.collision_mask & ~1) | LAYER
	player.floor_max_angle = deg_to_rad(46.0)
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.7
	(player.get_node("Shape") as CollisionShape3D).shape = body
	frame = MeshInstance3D.new()
	frame.material_override = player.get_node("CellHighlight").material
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(frame)
	for e in player.get_node("CellHighlight").get_children():
		if e is MeshInstance3D:
			e.hide()
	process_physics_priority = -10
	process_priority = 110


## Desenler tekrar ettiği için ağırlıklar başta bir kez hesaplanır.
func _tables() -> void:
	for j in WARP:
		for i in WARP:
			var b: Color = kit.bump(float(i) / PER, float(j) / PER, 16.0)
			var o := Vector2((b.r - 0.5) * 0.6, (b.g - 0.5) * 0.6)
			off.append(o)
			var gx := float(i) / PER + o.x
			var gz := float(j) / PER + o.y
			base_x.append(floori(gx) - 2)
			base_z.append(floori(gz) - 2)
			wx.append_array(_weights(gx))
			wz.append_array(_weights(gz))
	for j in ROUGH:
		for i in ROUGH:
			var n: Color = kit.bump(float(i) / PER, float(j) / PER, 11.0)
			rough.append((n.b - 0.5) * 0.34 + (n.a - 0.5) * 0.12)


func _weights(g: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var sum := 0.0
	for c in 5:
		var d := floorf(g) - 2.0 + c + 0.5 - g
		out.append(exp(-d * d * 2.0))
		sum += out[c]
	for c in 5:
		out[c] /= sum
	return out


func _on_dug(cell: Vector2i, _depth: float, _top: Vector3, _who: Node) -> void:
	if not queue.has(cell):
		queue.append(cell)


func _physics_process(_delta: float) -> void:
	if not queue.is_empty():
		var a := Time.get_ticks_usec()
		for i in mini(PER_STEP, queue.size()):
			_apply(queue.pop_front())
		_flush_shapes()
		cost = maxf(cost, (Time.get_ticks_usec() - a) / 1000.0)
	# Oyuncu hiçbir durumda yüzeyin altında kalmaz (T ile kurtarma, araçtan inme).
	if player.vehicle == null:
		var p := player.global_position
		var h := height_at(p.x, p.z)
		if p.y < h - 0.12:
			player.global_position.y = h + 0.02
			player.velocity.y = 0.0


## Hücrenin yeni derinliğini çevresindeki örneklere yayar.
func _apply(cell: Vector2i) -> void:
	var id := cell.y * 100 + cell.x
	var more := t.depth_of(cell) - known[id]
	if more < 0.001:
		return
	known[id] += more
	var i0 := maxi((cell.x - 3) * PER, 0)
	var i1 := mini((cell.x + 4) * PER, SIDE - 1)
	var j0 := maxi((cell.y - 3) * PER, 0)
	var j1 := mini((cell.y + 4) * PER, SIDE - 1)
	for j in range(j0, j1 + 1):
		var mj := posmod(j - HALF, WARP) * WARP
		var rj := posmod(j - HALF, ROUGH) * ROUGH
		var dj := cell.y - 50 - (j - HALF - mj / WARP) / PER
		var row := j * SIDE
		for i in range(i0, i1 + 1):
			var mi := posmod(i - HALF, WARP)
			var m := mj + mi
			var cx := cell.x - 50 - (i - HALF - mi) / PER - base_x[m]
			var cz := dj - base_z[m]
			if cx < 0 or cx > 4 or cz < 0 or cz > 4:
				continue
			var d := raw[row + i] + more * wx[m * 5 + cx] * wz[m * 5 + cz]
			raw[row + i] = d
			high[row + i] = 0.0 if d < 0.0005 else -d + minf(d, 1.0) * rough[rj + posmod(i - HALF, ROUGH)]
	for y in range(maxi(j0 - 1, 0) / CHUNK, mini(j1, SIDE - 2) / CHUNK + 1):
		for x in range(maxi(i0 - 1, 0) / CHUNK, mini(i1, SIDE - 2) / CHUNK + 1):
			dirty[Vector2i(x, y)] = true


func _flush_shapes() -> void:
	for key in dirty:
		var data := PackedFloat32Array()
		for j in CHUNK + 1:
			var from := (key.y * CHUNK + j) * SIDE + key.x * CHUNK
			data.append_array(high.slice(from, from + CHUNK + 1))
		# Şekil PER katı büyük kurulup eşit ölçekle küçültülür, yükseklik de ona göre çarpılır.
		for n in data.size():
			data[n] *= PER
		if not shapes.has(key):
			var s := HeightMapShape3D.new()
			s.map_width = CHUNK + 1
			s.map_depth = CHUNK + 1
			shapes[key] = s
			s.map_data = data
			var body := StaticBody3D.new()
			body.collision_layer = LAYER
			body.collision_mask = 0
			var c := CollisionShape3D.new()
			c.shape = s
			c.scale = Vector3.ONE / PER
			body.position = Vector3(key.x * 10 - 45, 0, key.y * 10 - 45)
			body.add_child(c)
			add_child(body)
			(t._chunks[key] as StaticBody3D).collision_layer = 1
		else:
			shapes[key].map_data = data
	dirty.clear()


func height_at(x: float, z: float) -> float:
	var gx := (x + 50.0) * PER
	var gz := (z + 50.0) * PER
	if gx < 0.0 or gz < 0.0 or gx >= SIDE - 1 or gz >= SIDE - 1:
		return 0.0
	var i := int(gx)
	var j := int(gz)
	var n := j * SIDE + i
	return lerpf(lerpf(high[n], high[n + 1], gx - i), lerpf(high[n + SIDE], high[n + SIDE + 1], gx - i), gz - j)


## Hücrenin ortası ve çevresi yatık mı: kurtarılan oyuncu buradan geri kaymaz.
func safe_cell(cell: Vector2i) -> bool:
	var x := cell.x - 49.5
	var z := cell.y - 49.5
	var h := height_at(x, z)
	for e: Vector2 in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
		if absf(height_at(x + e.x, z + e.y) - h) > 0.3:
			return false
	return absf(h + t.depth_of(cell)) < 0.4


func _off(x: float, z: float) -> Vector2:
	return off[posmod(roundi(z * PER), WARP) * WARP + posmod(roundi(x * PER), WARP)]


## Çerçeve kırık durmasın diye komşu örneklerin ortalaması alınır.
func _soft_off(x: float, z: float) -> Vector2:
	var sum := Vector2.ZERO
	for i in 9:
		sum += _off(x + (i % 3 - 1) * 0.25, z + (i / 3 - 1) * 0.25)
	return sum / 9.0


## Bakılan noktanın hücresi. Yamaca bakılıyorsa yamacın yüksek tarafındaki hücredir.
func cell_under(hit: Vector3, normal: Vector3) -> Vector2i:
	var p := hit - Vector3(normal.x, 0.0, normal.z) * 0.3
	var o := _off(p.x, p.z)
	return Vector2i(floori(p.x + 50.0 + o.x), floori(p.z + 50.0 + o.y))


## Hücrenin çerçevesini çukurun yüzeyine serer.
func _process(_delta: float) -> void:
	var h: Node3D = player.get_node("CellHighlight")
	frame.visible = h.visible and player.visible
	if not frame.visible:
		return
	var c: Vector2i = player.target
	var now := Vector3i(c.x, c.y, roundi(1000.0 * raw[mini((c.y * PER + 2), SIDE - 1) * SIDE + c.x * PER + 2]))
	if now == framed:
		return
	framed = now
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outer := []
	var inner := []
	for side in 4:
		for n in 8:
			var a := Vector2(n / 8.0 - 0.5, -0.5).rotated(side * PI / 2)
			var mid := Vector2(c.x - 49.5, c.y - 49.5)
			var shift := _soft_off(a.x + mid.x, a.y + mid.y)
			for e: Array in [[outer, 1.0], [inner, 0.86]]:
				var q := a * float(e[1]) + mid - shift
				e[0].append(Vector3(q.x, height_at(q.x, q.y) + 0.035, q.y))
	for n in 32:
		var k := (n + 1) % 32
		for v: Vector3 in [outer[n], outer[k], inner[k], outer[n], inner[k], inner[n]]:
			s.set_normal(Vector3.UP)
			s.add_vertex(v)
	frame.mesh = s.commit()
