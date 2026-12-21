# DENEME: arazinin çevresi. Ufukta ormanlı tepeler, oyun sınırında ahşap çit ve kapı, kayalar, yabani otlar.
# Hepsi görüntüdür; oyuncuyu durduran görünmez sınır eskisi gibi yerinde.
extends "res://deneme/esya.gd"

const EDGE := 74.6
const RINGS := [89.0, 95.0, 104.0, 118.0, 136.0, 160.0, 190.0, 230.0, 290.0, 370.0, 480.0, 640.0]
const AROUND := 160
const GATE := Vector2(-2.984, 2.984)

var shape := FastNoiseLite.new()
var wood := FastNoiseLite.new()


## Tepelerin yüksekliği. s: merkezden kare uzaklığı.
func hill(x: float, z: float) -> float:
	var s := maxf(absf(x), absf(z))
	var up := smoothstep(94.0, 330.0, s)
	var n := 0.5 + 0.5 * shape.get_noise_2d(x, z)
	return -0.12 + up * (6.0 + 78.0 * n * n) + smoothstep(92.0, 125.0, s) * 2.2 * (0.5 + 0.5 * shape.get_noise_2d(x * 4.0, z * 4.0))


func setup_land(_main: Node, k: Node) -> void:
	kit = k
	seed(33)
	shape.seed = 12
	shape.frequency = 0.0042
	shape.fractal_octaves = 3
	wood.seed = 5
	wood.frequency = 0.012
	hills()
	forest()
	fence()
	rocks()


func around(s: float, i: int) -> Vector2:
	var a := TAU * i / AROUND
	var d := Vector2(cos(a), sin(a))
	return d * s / maxf(absf(d.x), absf(d.y))


func hills() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: float in RINGS:
		for i in AROUND:
			var p := around(r, i)
			var n := Vector3(hill(p.x - 2.0, p.y) - hill(p.x + 2.0, p.y), 4.0, hill(p.x, p.y - 2.0) - hill(p.x, p.y + 2.0)).normalized()
			s.set_normal(n)
			s.add_vertex(Vector3(p.x, hill(p.x, p.y), p.y))
	for r in RINGS.size() - 1:
		for i in AROUND:
			var a := r * AROUND + i
			var b := r * AROUND + (i + 1) % AROUND
			for v: int in [a, a + AROUND, b, b, a + AROUND, b + AROUND]:
				s.add_index(v)
	var mi := MeshInstance3D.new()
	mi.mesh = s.commit()
	mi.material_override = kit.mat.duplicate()
	(mi.material_override as ShaderMaterial).shader = load("res://deneme/tepe.gdshader")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func forest() -> void:
	var lists := []
	for c in kit.cards:
		lists.append([])
	var made := 0
	for i in 30000:
		if made >= 2600:
			break
		var a := randf() * TAU
		var s := 92.0 + 420.0 * pow(randf(), 1.5)
		var d := Vector2(cos(a), sin(a))
		var p := d * s / maxf(absf(d.x), absf(d.y))
		var dense := smoothstep(-0.12, 0.25, wood.get_noise_2d(p.x, p.y)) * lerpf(0.35, 1.0, smoothstep(95.0, 170.0, s))
		if randf() > dense:
			continue
		# yolun üstü boş kalır
		if p.y > 0.0 and absf(p.x - lerpf(-6.0, -30.0, (p.y - 90.0) / 60.0)) < 7.0 and p.y < 160.0:
			continue
		var k := randi() % lists.size()
		var tall: float = randf_range(7.0, 13.0) / (kit.cards[k] as Mesh).get_aabb().size.y
		lists[k].append(Transform3D(Basis().scaled(Vector3.ONE * tall), Vector3(p.x, hill(p.x, p.y) - 0.15, p.y)))
		made += 1
	for k in lists.size():
		if not lists[k].is_empty():
			many(kit.cards[k], lists[k], null, false)


func many(mesh: Mesh, xs: Array, m: Material, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Çizilen parçaları tek ağda toplar.
func gather() -> ArrayMesh:
	var out := ArrayMesh.new()
	for k: String in sts:
		sts[k].set_material(mat_of(k))
		sts[k].commit(out)
	sts.clear()
	return out


func fence() -> void:
	# 3 m'lik iki çeşit bölme: direk ve üç tahta
	var kinds := []
	for v in 2:
		mud_y = Vector2(-0.05, 0.4)
		plank(Vector3(0, 0.62, 0), Vector3(0.12, 1.3, 0.12))
		for i in 3:
			var y_ := 0.34 + i * 0.36
			var dip := randf_range(-0.03, 0.03)
			beam("tahta_x", Vector3(-0.08, y_ + dip, 0.075), Vector3(3.08, y_ - dip + randf_range(-0.02, 0.02), 0.075), 0.03, 0.15)
		kinds.append(gather())
	var lists := [[], []]
	var weeds := []
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2)
		for i in 50:
			var at := turn * Vector3(-EDGE + i * EDGE * 2.0 / 50.0, 0, EDGE)
			if side == 0 and at.x > GATE.x - 0.1 and at.x < GATE.y - 0.1:
				continue
			var tilt := Basis(Vector3.BACK, randf_range(-0.012, 0.012)) * Basis(Vector3.RIGHT, randf_range(-0.03, 0.03))
			lists[randi() % 2].append(Transform3D(turn * tilt, at + Vector3(0, randf_range(-0.05, 0.02), 0)))
			for j in 4:
				var w_ := turn * Vector3(randf_range(0.0, 3.0), 0, randf_range(-0.3, 0.4))
				weeds.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.7, 1.5)), at + w_))
	for v in 2:
		many(kinds[v], lists[v], null, true)
	many(kit.tuft(16, 0.5), weeds, null, false)
	# iki kanatlı kapalı kapı
	mud_y = Vector2(-0.05, 0.4)
	for x: float in [GATE.x, GATE.y]:
		plank(Vector3(x, 0.85, EDGE), Vector3(0.2, 1.75, 0.2))
	var half := (GATE.y - GATE.x) * 0.5
	for i in 2:
		var x0 := GATE.x + 0.13 + i * half
		var x1 := x0 + half - 0.16
		for y_: float in [0.3, 0.58, 0.86, 1.14]:
			plank(Vector3((x0 + x1) * 0.5, y_, EDGE), Vector3(x1 - x0, 0.13, 0.035))
		for x: float in [x0 + 0.06, x1 - 0.06]:
			plank(Vector3(x, 0.72, EDGE - 0.035), Vector3(0.1, 1.05, 0.035))
		beam("tahta_x", Vector3(x0 + 0.1, 0.28, EDGE - 0.036), Vector3(x1 - 0.1, 1.16, EDGE - 0.036), 0.03, 0.1)
		box("celik", Vector3(x0 + 0.1 if i == 0 else x1 - 0.1, 1.14, EDGE - 0.06), Vector3(0.3, 0.05, 0.01), 0.002, 0.004)
	flush(self)


func rocks() -> void:
	# Kayalar yalnız çitin dışında: çarpışmaları yok, oyuncu içlerinden geçmesin.
	var m: StandardMaterial3D = kit.tex(StandardMaterial3D.new(), "brown_mud_rocks_01", 0.7, Color(0.95, 0.86, 0.74))
	m.uv1_world_triplanar = true
	for v in 4:
		var xs := []
		for i in 22:
			var side := randi() % 4
			var p := Basis(Vector3.UP, side * PI / 2) * Vector3(randf_range(-86, 86), 0, EDGE + 1.2 + 12.0 * pow(randf(), 1.6))
			if p.z > 70.0 and absf(p.x - 0.0) < 8.0:
				continue
			var s := 0.4 + 1.1 * pow(randf(), 2.5)
			xs.append(Transform3D(Basis.from_euler(Vector3(randf() * 0.4, randf() * TAU, randf() * 0.4)).scaled(Vector3(s * 1.2, s * 0.8, s)), p - Vector3(0, s * 0.2, 0)))
		many(lump(v + 40, 1.0), xs, m, true)
