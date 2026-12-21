# DENEME: dükkân tezgâhı, mağaza panosu, depo, el arabası ve eldeki küreğin gerçekçi modelleri.
# Çarpışma, satış ve taşıma kuralları oyunun kendi scriptlerinde kalır.
extends "res://deneme/isci.gd"

var tone := 0.5
var cart: Wheelbarrow
var wheel: Node3D
var cart_was: Vector3
var spin := 0.0
var heap: MultiMesh


func mat_of(k: String) -> Material:
	if mats.has(k):
		return mats[k]
	if k.begins_with("tahta"):
		var m := ShaderMaterial.new()
		m.shader = load("res://deneme/tahta.gdshader")
		m.set_shader_parameter("axis", "xyz".find(k[-1]))
		m.set_shader_parameter("bump_map", kit.btex_mip())
		mats[k] = m
		return m
	var defs := {"al": [Color(0.52, 0.06, 0.035), 0.0, 0.42, 1.1], "yesil": [Color(0.09, 0.24, 0.14), 0.0, 0.42, 1.0], "galvaniz": [Color(0.5, 0.52, 0.53), 0.55, 0.5, 0.7],
		"varil": [Color(0.12, 0.26, 0.42), 0.0, 0.45, 1.3], "pasli": [Color(0.3, 0.13, 0.06), 0.35, 0.8, 1.3]}
	if defs.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://deneme/boya.gdshader")
		m.set_shader_parameter("base", defs[k][0])
		m.set_shader_parameter("metal", defs[k][1])
		m.set_shader_parameter("rough", defs[k][2])
		m.set_shader_parameter("wear", defs[k][3])
		m.set_shader_parameter("bump_map", kit.btex_mip())
		m.set_shader_parameter("mud_tex", load("res://deneme/tex/brown_mud_rocks_01_diff.jpg"))
		mats[k] = m
		return m
	if k == "ampul":
		var s := StandardMaterial3D.new()
		s.albedo_color = Color(1, 0.9, 0.7)
		s.emission_enabled = true
		s.emission = Color(1, 0.75, 0.42)
		s.emission_energy_multiplier = 1.6
		mats[k] = s
		return s
	return super.mat_of(k)


func tri3(s: SurfaceTool, p: Array, n: Array, wear: float) -> void:
	var face: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if face.length_squared() < 1e-14:
		return
	for i: int in ([0, 1, 2] if face.dot(n[0] + n[1] + n[2]) < 0.0 else [0, 2, 1]):
		var mud := 1.0 - smoothstep(mud_y.x, mud_y.y, p[i].y) if mud_y.y > mud_y.x else 0.0
		s.set_color(Color(wear, mud, tone))
		s.set_normal(n[i])
		s.add_vertex(p[i])


## Tek tahta: her birinin tonu farklı, kenarları hafif yuvarlak. En uzun yönü damar yönüdür.
func plank(c: Vector3, size: Vector3) -> void:
	tone = randf()
	var k := "x" if size.x >= size.y and size.x >= size.z else ("y" if size.y >= size.z else "z")
	box("tahta_" + k, c, size, minf(0.006, minf(size.x, minf(size.y, size.z)) * 0.25), 0.008)


## Eğik kiriş: a'dan b'ye, w yatay en, h kalınlık.
func beam(m: String, a: Vector3, b: Vector3, w: float, h: float) -> void:
	tone = randf()
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP).normalized()
	var v := u.cross(d)
	var c := [u * w + v * h, u * -w + v * h, u * -w - v * h, u * w - v * h]
	var ns := [v, -u, -v, u]
	for i in 4:
		var p: Vector3 = c[i] * 0.5
		var q: Vector3 = c[(i + 1) % 4] * 0.5
		quad(st(m), [a + p, a + q, b + q, b + p], [ns[i], ns[i], ns[i], ns[i]], 0.1)
	for e: Array in [[a, -d], [b, d]]:
		quad(st(m), [e[0] + c[0] * 0.5, e[0] + c[1] * 0.5, e[0] + c[2] * 0.5, e[0] + c[3] * 0.5], [e[1], e[1], e[1], e[1]], 0.3)


## Oluklu sac: x boyunca dalgalı, a hattından b hattına (z, y).
func wavy(m: String, x0: float, x1: float, a: Vector2, b: Vector2) -> void:
	var steps := roundi((x1 - x0) / 0.0245)
	var up := Vector3(0, absf(b.x - a.x), -(b.y - a.y) * signf(b.x - a.x)).normalized()
	for i in steps:
		var q := []
		var n := []
		for j: int in [i, i + 1]:
			var x := lerpf(x0, x1, float(j) / steps)
			var f := (x - x0) / 0.147 * TAU
			for e: Vector2 in ([a, b] if j == i else [b, a]):
				q.append(Vector3(x, e.y, e.x) + up * sin(f) * 0.018)
				n.append((up - Vector3.RIGHT * cos(f) * 0.76).normalized())
		quad(st(m), q, n, 0.12)
		quad(st(m), q.map(func(p: Vector3) -> Vector3: return p - up * 0.003), n.map(func(p: Vector3) -> Vector3: return -p), 0.3)


func torus(m: String, c: Vector3, big: float, small: float, seg := 32, sides := 12) -> void:
	var at := func(i: int, j: int) -> Array:
		var a := TAU * i / seg
		var b := TAU * j / sides
		var o := Vector3(0, cos(a), sin(a))
		var n := o * cos(b) + Vector3.RIGHT * sin(b)
		return [c + o * big + n * small, n]
	for i in seg:
		for j in sides:
			var q := [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			quad(st(m), q.map(func(e: Array) -> Vector3: return e[0]), q.map(func(e: Array) -> Vector3: return e[1]), 0.0)


func lump(no: int, r: float) -> ArrayMesh:
	var src := SphereMesh.new()
	src.radial_segments = 12
	src.rings = 7
	src.radius = r
	src.height = r * 2.0
	var f := FastNoiseLite.new()
	f.seed = no
	f.frequency = 0.9
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	for p in src.get_faces():
		s.add_vertex(p * Vector3(1.0, 0.78, 0.9) * (1.0 + f.get_noise_3dv(p / r) * 0.75))
	s.generate_normals()
	return s.commit()


func hide_old(root: Node3D, keep: Array) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not keep.any(func(k: String) -> bool: return k in str(root.get_path_to(mi))):
			mi.mesh = null


func holder(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "GercekModel"
	parent.add_child(n)
	return n


func setup_props(main: Node, k: Node) -> void:
	kit = k
	seed(21)
	colors = {"kirmizi": Color(0.5, 0.07, 0.05), "krem": Color(0.78, 0.7, 0.55), "kagit": Color(0.8, 0.75, 0.62), "murekkep": Color(0.09, 0.09, 0.1),
		"cevher": Color(0.24, 0.24, 0.26), "pas": Color(0.4, 0.16, 0.08), "gomlek": Color(0.2, 0.24, 0.3), "eldiven": Color(0.5, 0.38, 0.22),
		"sap": Color(0.5, 0.33, 0.18), "ten": Color(0.72, 0.48, 0.35), "lastik": Color(0.035, 0.035, 0.035), "sakal_var": false}
	stall(main.get_node("SellStall"))
	board(main.get_node("ShopBoard"))
	depot(main.get_node("Depot"))
	barrow(main.get_node("Wheelbarrow"))
	if cache.has("kurek"):
		in_hand(main.get_node("Player"))


func stall(root: Node3D) -> void:
	hide_old(root, ["SellZone"])
	var n := holder(root)
	mud_y = Vector2(0.0, 0.45)
	for x: float in [-1.5, 1.5]:
		plank(Vector3(x, 1.36, -0.4), Vector3(0.12, 2.72, 0.12))
		plank(Vector3(x, 1.2, 1.44), Vector3(0.12, 2.4, 0.1))
		beam("tahta_z", Vector3(x, 2.77, -0.92), Vector3(x, 2.38, 1.66), 0.08, 0.1)
		beam("tahta_y", Vector3(x, 2.05, -0.36), Vector3(x, 2.6, 0.2), 0.06, 0.07)
		for y_: float in [0.3, 0.75]:
			plank(Vector3(x, y_, 0.55), Vector3(0.03, 0.14, 1.85))
	plank(Vector3(0, 2.62, -0.4), Vector3(3.2, 0.12, 0.09))
	for i in 11:
		plank(Vector3(randf_range(-0.02, 0.02), 0.13 + i * 0.212, 1.5), Vector3(3.12, 0.2, 0.032))
	for i in 14:
		plank(Vector3(-1.365 + i * 0.21, 0.49 + randf_range(-0.008, 0.008), -0.4), Vector3(0.198, 0.9, 0.03))
	for y_: float in [0.12, 0.86]:
		plank(Vector3(0, y_, -0.43), Vector3(2.96, 0.1, 0.035))
	for i in 4:
		plank(Vector3(randf_range(-0.015, 0.015), 1.0, -0.39 + i * 0.253), Vector3(3.12, 0.05, 0.245))
	mud_y = Vector2(1, 0)
	wavy("galvaniz", -1.75, 1.75, Vector2(-0.98, 2.85), Vector2(1.76, 2.44))
	# kumaş saçak
	for i in 13:
		var x := -1.69 + i * 0.26
		var pts := [Vector3(x, 2.8, -0.985), Vector3(x + 0.26, 2.8, -0.985)]
		for j in 7:
			var a := PI * j / 6.0
			pts.append(Vector3(x + 0.13 + cos(a) * 0.13, 2.6 - sin(a) * 0.09, -0.985 - 0.03 * sin(a) - 0.01 * sin(i * 2.1)))
		var m := "kirmizi" if i % 2 == 0 else "krem"
		sheet(m, pts, Vector3.FORWARD)
		sheet(m, pts.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, 0.004)), Vector3.BACK)
	# tabela
	for i in 2:
		plank(Vector3(0, 3.13 + i * 0.245, -0.6), Vector3(1.32, 0.235, 0.045))
	for x: float in [-0.5, 0.5]:
		plank(Vector3(x, 3.1, -0.56), Vector3(0.06, 0.75, 0.04))
	(root.get_node("Sign/Text") as Label3D).position.y = 0.26
	# baskül
	box("koyu", Vector3(-0.9, 1.06, 0), Vector3(0.42, 0.07, 0.4), 0.012, 0.03)
	box("celik", Vector3(-0.9, 1.135, -0.03), Vector3(0.4, 0.018, 0.32), 0.005, 0.02)
	for x: float in [-0.15, 0.15]:
		tube("koyu", Vector3(-0.9 + x, 1.09, -0.03), Vector3(-0.9 + x, 1.13, -0.03), 0.02)
	tube("koyu", Vector3(-0.9, 1.08, 0.18), Vector3(-0.9, 1.5, 0.18), 0.028)
	tube("yesil", Vector3(-0.9, 1.56, 0.21), Vector3(-0.9, 1.56, 0.12), 0.165, 0.165, 32)
	tube("krem", Vector3(-0.9, 1.56, 0.121), Vector3(-0.9, 1.56, 0.115), 0.145, 0.145, 32)
	for i in 12:
		var o := Vector3(sin(TAU * i / 12), cos(TAU * i / 12), 0)
		tube("murekkep", Vector3(-0.9, 1.56, 0.112) + o * 0.115, Vector3(-0.9, 1.56, 0.112) + o * 0.135, 0.003, 0.003, 5)
	tube("kirmizi", Vector3(-0.9, 1.56, 0.11), Vector3(-0.83, 1.64, 0.11), 0.005, 0.002, 6)
	for i in 5:
		var a := Vector3(-1.02 + i * 0.055, 1.16 + 0.02 * (i % 3), -0.12 + 0.04 * (i % 2))
		tube("pasli", a, a + Vector3(0.08 - 0.03 * i, 0.02, 0.2), 0.014, 0.014, 8)
	# para kasası
	box("yesil", Vector3(0.9, 1.115, 0), Vector3(0.4, 0.17, 0.29), 0.012, 0.02)
	box("yesil", Vector3(0.9, 1.225, 0), Vector3(0.41, 0.045, 0.3), 0.012, 0.02)
	pipe("krom", [Vector3(0.82, 1.24, 0), Vector3(0.84, 1.285, 0), Vector3(0.96, 1.285, 0), Vector3(0.98, 1.24, 0)], 0.007)
	box("krom", Vector3(0.9, 1.19, -0.15), Vector3(0.05, 0.05, 0.012), 0.003, 0.006)
	# defter
	box("kirmizi", Vector3(0.35, 1.035, -0.12), Vector3(0.24, 0.018, 0.32), 0.003, 0.004)
	box("kagit", Vector3(0.352, 1.048, -0.12), Vector3(0.22, 0.014, 0.3), 0.001, 0.002)
	# arkada: variller, sandıklar, raf
	mud_y = Vector2(-0.1, 0.3)
	for b: Array in [[-1.08, 1.1, "varil"], [-0.44, 1.12, "pasli"]]:
		var o := Vector3(b[0], 0, b[1])
		tube(b[2], o, o + Vector3(0, 0.88, 0), 0.28, 0.28, 28)
		for y_: float in [0.02, 0.3, 0.59, 0.87]:
			tube(b[2], o + Vector3(0, y_ - 0.012, 0), o + Vector3(0, y_ + 0.012, 0), 0.292, 0.292, 28)
	for i in 3:
		plank(Vector3(0.85, 0.12 + i * 0.19, 0.86), Vector3(0.7, 0.18, 0.02))
		plank(Vector3(0.85, 0.12 + i * 0.19, 1.34), Vector3(0.7, 0.18, 0.02))
	for i in 3:
		plank(Vector3(0.85, 0.6, 0.94 + i * 0.16), Vector3(0.7, 0.02, 0.155))
	mud_y = Vector2(1, 0)
	plank(Vector3(-0.55, 1.72, 1.37), Vector3(1.5, 0.03, 0.22))
	for i in 5:
		var h := 0.13 + 0.05 * (i % 3)
		var o := Vector3(-1.15 + i * 0.29, 1.735, 1.37)
		if i % 2 == 0:
			tube(["varil", "pasli", "yesil"][i / 2], o, o + Vector3(0, h, 0), 0.065, 0.065, 16)
		else:
			box("galvaniz", o + Vector3(0, h / 2, 0), Vector3(0.18, h, 0.14), 0.006, 0.01)
	tube("siyah", Vector3(0, 2.62, 0.1), Vector3(0, 2.36, 0.1), 0.006, 0.006, 6)
	tube("yesil", Vector3(0, 2.38, 0.1), Vector3(0, 2.3, 0.1), 0.03, 0.15, 20)
	ball("ampul", Vector3(0, 2.29, 0.1), Vector3(0.035, 0.045, 0.035))
	flush(n)
	for i in 4:
		add_lump(n, i, 0.1, Vector3(-0.98 + 0.13 * (i % 3), 1.2 + 0.09 * (i / 3), -0.04 + 0.08 * (i % 2)))
	if cache.has("kurek"):
		var s := part("kurek", Callable())
		s.get_parent().remove_child(s)
		n.add_child(s)
		s.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.BACK, PI), Vector3(1.1, 2.2, 1.44)).scaled_local(Vector3.ONE * 0.95)


func add_lump(parent: Node3D, no: int, r: float, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = lump(no, r)
	mi.material_override = mat_of("cevher")
	mi.position = at
	mi.rotation = Vector3(no, no * 2.3, 0)
	parent.add_child(mi)


func board(root: Node3D) -> void:
	hide_old(root, [])
	var n := holder(root)
	mud_y = Vector2(0.0, 0.5)
	for x: float in [-0.86, 0.86]:
		plank(Vector3(x, 1.18, 0.04), Vector3(0.11, 2.36, 0.11))
		beam("tahta_y", Vector3(x, 0.0, 0.17), Vector3(x, 0.75, 0.08), 0.07, 0.06)
	for i in 6:
		plank(Vector3(randf_range(-0.01, 0.01), 0.96 + i * 0.187, 0), Vector3(1.64, 0.18, 0.03))
	plank(Vector3(0, 2.1, -0.02), Vector3(1.8, 0.2, 0.05))
	mud_y = Vector2(1, 0)
	for s: float in [-1.0, 1.0]:
		wavy("galvaniz", -1.06, 1.06, Vector2(0.03, 2.5), Vector2(0.03 + s * 0.34, 2.33))
	plank(Vector3(0, 2.4, 0.03), Vector3(1.95, 0.08, 0.05))
	# kâğıtlar: işçi, araba, kürek, ekskavatör ve fiyatlar
	var spots := [Vector2(-0.58, 1.68), Vector2(-0.2, 1.7), Vector2(0.19, 1.67), Vector2(0.58, 1.7), Vector2(-0.42, 1.22), Vector2(0.03, 1.19), Vector2(0.47, 1.23)]
	for i in spots.size():
		var a := randf_range(-0.07, 0.07)
		var s := Vector2(0.31, 0.4)
		var at := func(q: Vector2, d := 0.0) -> Vector3:
			var r: Vector2 = (q * s).rotated(a) + spots[i]
			return Vector3(r.x, r.y, -0.024 - d)
		sheet("kagit", [at.call(Vector2(-0.5, -0.5)), at.call(Vector2(0.5, -0.5)), at.call(Vector2(0.5, 0.5)), at.call(Vector2(-0.5, 0.5))], Vector3.FORWARD)
		var draw := func(m: String, pts: Array) -> void: sheet(m, pts.map(func(q: Vector2) -> Vector3: return at.call(q, 0.004)), Vector3.FORWARD)
		var rect := func(m: String, x: float, y_: float, w_: float, h: float) -> void: draw.call(m, [Vector2(x, y_), Vector2(x + w_, y_), Vector2(x + w_, y_ + h), Vector2(x, y_ + h)])
		var disc := func(m: String, c: Vector2, r: float) -> void:
			var pts := []
			for j in 16:
				pts.append(c + Vector2(cos(TAU * j / 16) * r, sin(TAU * j / 16) * r * s.x / s.y))
			draw.call(m, pts)
		match i % 4:
			0:
				disc.call("murekkep", Vector2(0, 0.24), 0.11)
				draw.call("kirmizi", [Vector2(-0.16, 0.26), Vector2(0.16, 0.26), Vector2(0.1, 0.37), Vector2(-0.1, 0.37)])
				draw.call("murekkep", [Vector2(-0.22, -0.08), Vector2(0.22, -0.08), Vector2(0.14, 0.13), Vector2(-0.14, 0.13)])
			1:
				draw.call("murekkep", [Vector2(-0.17, 0.05), Vector2(0.17, 0.05), Vector2(0.27, 0.26), Vector2(-0.27, 0.26)])
				disc.call("murekkep", Vector2(-0.13, -0.02), 0.09)
				draw.call("murekkep", [Vector2(0.1, 0.12), Vector2(0.4, 0.3), Vector2(0.4, 0.34), Vector2(0.1, 0.17)])
			2:
				draw.call("murekkep", [Vector2(-0.25, 0.36), Vector2(-0.2, 0.39), Vector2(0.1, 0.1), Vector2(0.05, 0.07)])
				draw.call("murekkep", [Vector2(0.0, 0.08), Vector2(0.13, 0.17), Vector2(0.28, 0.0), Vector2(0.25, -0.08), Vector2(0.14, -0.06)])
			3:
				rect.call("murekkep", -0.36, -0.06, 0.46, 0.08)
				rect.call("murekkep", -0.32, 0.05, 0.36, 0.12)
				rect.call("murekkep", -0.12, 0.17, 0.16, 0.14)
				draw.call("murekkep", [Vector2(0.03, 0.13), Vector2(0.06, 0.1), Vector2(0.27, 0.32), Vector2(0.23, 0.35)])
				draw.call("murekkep", [Vector2(0.23, 0.33), Vector2(0.28, 0.33), Vector2(0.4, 0.02), Vector2(0.26, 0.04)])
		for j in 3:
			rect.call("murekkep", -0.36, -0.2 - j * 0.085, 0.72 - 0.17 * ((i + j) % 3), 0.022)
		tube("kirmizi", at.call(Vector2(0, 0.45)), at.call(Vector2(0, 0.45)) + Vector3(0, 0, -0.012), 0.011, 0.009, 10)
	flush(n)


func depot(root: Node3D) -> void:
	hide_old(root, ["UnloadZone"])
	var n := holder(root)
	mud_y = Vector2(-0.1, 0.4)
	for x: float in [-1.04, 1.04]:
		for z: float in [-0.64, 0.64]:
			plank(Vector3(x, 0.47, z), Vector3(0.1, 0.94, 0.1))
	for i in 4:
		var y_ := 0.17 + i * 0.213
		for z: float in [-0.7, 0.7]:
			plank(Vector3(randf_range(-0.01, 0.01), y_, z), Vector3(2.2, 0.195, 0.032))
		for x: float in [-1.1, 1.1]:
			plank(Vector3(x, y_, randf_range(-0.008, 0.008)), Vector3(0.032, 0.195, 1.38))
	for i in 6:
		plank(Vector3(0, 0.1, -0.56 + i * 0.224), Vector3(2.12, 0.03, 0.215))
	for x: float in [-0.7, 0.0, 0.7]:
		plank(Vector3(x, 0.045, 0), Vector3(0.12, 0.08, 1.4))
	mud_y = Vector2(1, 0)
	for x: float in [-0.35, 0.35]:
		for z: float in [-0.722, 0.722]:
			box("celik", Vector3(x, 0.49, z), Vector3(0.06, 0.88, 0.008), 0.002, 0.004)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for y_: float in [0.12, 0.84]:
				box("celik", Vector3(sx * 1.04, y_, sz * 0.722), Vector3(0.16, 0.07, 0.008), 0.002, 0.004)
				box("celik", Vector3(sx * 1.122, y_, sz * 0.64), Vector3(0.008, 0.07, 0.16), 0.002, 0.004)
				for d: float in [-0.05, 0.05]:
					ball("celik", Vector3(sx * 1.04 + d, y_, sz * 0.727), Vector3.ONE * 0.011, 6)
	flush(n)
	# içindeki demir: depodaki sayı kadar parça görünür
	heap = MultiMesh.new()
	heap.transform_format = MultiMesh.TRANSFORM_3D
	heap.mesh = lump(3, 0.165)
	heap.instance_count = 150
	var spots := []
	for layer in 5:
		var row := []
		for i in 6 - layer / 3:
			for j in 3:
				row.append(Vector3((i - (5 - layer / 3) * 0.5) * 0.32, 0.23 + layer * 0.2, (j - 1) * 0.38) + Vector3(randf_range(-0.05, 0.05), randf_range(-0.02, 0.03), randf_range(-0.04, 0.04)))
		row.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.length_squared() < b.length_squared())
		spots.append_array(row)
	heap.instance_count = spots.size()
	for i in spots.size():
		heap.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.12)), spots[i]))
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = heap
	mm.material_override = mat_of("cevher")
	n.add_child(mm)
	EventBus.depot_changed.connect(show_heap)
	show_heap(GameState.depot_ore)


func show_heap(count: int) -> void:
	heap.visible_instance_count = mini(count, heap.instance_count)


func barrow(root: Wheelbarrow) -> void:
	cart = root
	cart_was = root.global_position
	hide_old(root, ["Load"])
	var n := holder(root)
	parts["araba"] = n
	mud_y = Vector2(0.1, 0.62)
	# tekne: dıştan ve içten iki yüzey
	var ring_ := func(y_: float, z0: float, z1: float, w_: float) -> Array:
		return Array(soft_poly([Vector2(-w_, z0), Vector2(w_, z0), Vector2(w_, z1), Vector2(-w_, z1)], 0.11, 5)).map(func(q: Vector2) -> Vector3: return Vector3(q.x, y_, q.y))
	var low: Array = ring_.call(0.36, -0.44, 0.22, 0.21)
	var mid: Array = ring_.call(0.39, -0.49, 0.27, 0.25)
	var top: Array = ring_.call(0.68, -0.72, 0.42, 0.36)
	var c := Vector3(0, 0.6, -0.12)
	for rows: Array in [[low, mid], [mid, top]]:
		for i in top.size():
			var j := (i + 1) % top.size()
			var q := [rows[0][i], rows[0][j], rows[1][j], rows[1][i]]
			var f: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			if f.dot(q[0] - c) < 0.0:
				f = -f
			quad(st("al"), q, [f, f, f, f], 0.05)
			quad(st("al"), q.map(func(p: Vector3) -> Vector3: return p - f * 0.006), [-f, -f, -f, -f], 0.45)
	sheet("al", low, Vector3.DOWN)
	sheet("al", low.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0.006, 0)), Vector3.UP)
	pipe("al", top + [top[0]], 0.012)
	# şasi borusu, tutma kolları, ayaklar
	for s: float in [-1.0, 1.0]:
		pipe("koyu", [Vector3(s * 0.085, 0.2, -0.64), Vector3(s * 0.11, 0.3, -0.42), Vector3(s * 0.21, 0.335, -0.2), Vector3(s * 0.26, 0.4, 0.3), Vector3(s * 0.27, 0.56, 0.66), Vector3(s * 0.27, 0.62, 1.0)], 0.017)
		tube("siyah", Vector3(s * 0.27, 0.6, 0.86), Vector3(s * 0.27, 0.625, 1.03), 0.023, 0.023, 12)
		pipe("koyu", [Vector3(s * 0.235, 0.36, 0.05), Vector3(s * 0.25, 0.03, 0.2), Vector3(s * 0.25, 0.03, 0.34), Vector3(s * 0.262, 0.41, 0.34)], 0.014)
		pipe("koyu", [Vector3(s * 0.085, 0.2, -0.64), Vector3(s * 0.12, 0.45, -0.6)], 0.011)
	pipe("koyu", [Vector3(-0.25, 0.1, 0.33), Vector3(0.25, 0.1, 0.33)], 0.011)
	flush(n)
	wheel = Node3D.new()
	wheel.position = Vector3(0, 0.2, -0.64)
	n.add_child(wheel)
	mud_y = Vector2(1, 0)
	torus("lastik", Vector3.ZERO, 0.155, 0.045)
	for i in 22:
		var o := Vector3(0, cos(TAU * i / 22), sin(TAU * i / 22))
		tube("lastik", o * 0.199 + Vector3(-0.026, 0, 0), o * 0.199 + Vector3(0.026, 0, 0), 0.006, 0.006, 5)
	tube("krem", Vector3(-0.025, 0, 0), Vector3(0.025, 0, 0), 0.115, 0.115, 28)
	for i in 5:
		var o := Vector3(0, cos(TAU * i / 5), sin(TAU * i / 5)) * 0.065
		tube("koyu", o - Vector3(0.0265, 0, 0), o + Vector3(0.0265, 0, 0), 0.021, 0.021, 12)
	tube("celik", Vector3(-0.09, 0, 0), Vector3(0.09, 0, 0), 0.02)
	flush(wheel)
	for i in root.get_node("Load").get_child_count():
		var o: MeshInstance3D = root.get_node("Load").get_child(i)
		o.mesh = lump(i, 0.15)
		o.material_override = mat_of("cevher")
	# iterken kolları tutan eller
	if cache.has("onkol"):
		var hands := Node3D.new()
		n.add_child(hands)
		parts["eller"] = hands
		for s in 2:
			var k := "tut%d" % s
			parts[k] = part("onkol", Callable())
			parts[k].reparent(hands, false)
			var x := -0.27 if s == 0 else 0.27
			var hand := Vector3(x, 0.625, 0.95)
			var elbow := hand + Vector3(signf(x) * 0.09, 0.13, 0.27).normalized() * 0.3
			bone(k, elbow, hand, Vector3.UP)


func in_hand(player: Player) -> void:
	var s: Node3D = player.get_node("Head/Camera/Shovel")
	hide_old(s, [])
	var n := holder(s)
	var d := Vector3(0, 0.309, -0.951)
	var from := Vector3(0, -0.147, 0.5)
	var k := part("kurek", Callable())
	k.reparent(n, false)
	k.transform = Transform3D(Basis.looking_at(d, Vector3.UP).scaled(Vector3.ONE * 0.88), from)
	for e: Array in [["sol", 0.62, Vector3(-0.55, -0.45, 0.6)], ["sag", 0.2, Vector3(0.45, -0.5, 0.6)]]:
		var hand: Vector3 = from + d * e[1]
		var elbow: Vector3 = hand + e[2].normalized() * 0.3
		parts[e[0]] = part("onkol", Callable())
		parts[e[0]].reparent(n, false)
		bone(e[0], elbow, hand, Vector3.UP)
	var ore_: Node3D = player.get_node("Head/Camera/HandOre")
	for i in 2:
		var mi: MeshInstance3D = ore_.get_child(i)
		mi.mesh = lump(i + 5, 0.1 - 0.03 * i)
		mi.material_override = mat_of("cevher")


func _process(delta: float) -> void:
	if cart == null:
		return
	# araba yumuşak çukurun yüzeyine oturur, tekerlek gidilen yola göre döner
	var up: float = kit.lift(cart.global_position)
	parts["araba"].position.y = lerpf(parts["araba"].position.y, up, 1.0 - exp(-12.0 * delta))
	cart.get_node("Load").position.y = parts["araba"].position.y
	var moved := cart.global_position - cart_was
	cart_was = cart.global_position
	if moved.length() < 1.0:
		spin -= moved.dot(-cart.global_basis.z) / 0.2
		wheel.rotation.x = spin
	if parts.has("eller"):
		parts["eller"].visible = cart._holder != null
