# DENEME: gerçekçi işçi modeli. Çizim araçlarını kazici.gd'den alır; davranış worker.gd'de kalır.
# Kol ve bacaklar eklemden bükülür, ayaklar yumuşak çukurun yüzeyine basar.
extends "res://deneme/kazici.gd"

const THIGH := 0.44
const SHIN := 0.42
const UPPER := 0.29
const FORE := 0.30
const ANKLE := 0.09
const SHAFT := 1.12
## Kazma: [ilerleme, sap ucu, kürek ucu, eğilme]
const DIG := [[0.0, Vector3(0.16, 1.2, -0.12), Vector3(0.0, 0.5, -1.0), 0.28], [0.27, Vector3(0.24, 1.36, 0.02), Vector3(0.02, 0.72, -0.95), 0.12],
	[0.45, Vector3(0.12, 0.98, -0.34), Vector3(0.0, -0.16, -0.92), 0.6], [0.55, Vector3(0.12, 0.92, -0.34), Vector3(0.0, -0.2, -0.95), 0.66],
	[0.7, Vector3(0.2, 0.86, -0.02), Vector3(0.04, 0.34, -1.0), 0.5], [0.84, Vector3(0.0, 1.05, -0.12), Vector3(0.85, 0.9, -0.75), 0.2], [1.0, Vector3(0.16, 1.2, -0.12), Vector3(0.0, 0.5, -1.0), 0.28]]

static var cache := {}

var w: Worker
var colors := {}
var parts := {}
var phase := 0.0
var speed := 0.0
var yaw := 0.0
var grip := Vector3(0.3, 0.95, 0.4)
var tip := Vector3(0.32, 0.8, -0.8)
var lean := 0.1
var left_hand := Vector3(-0.25, 0.9, 0.0)
var hold := 0.0
var act := 0
var was: Vector3
var ground := 0.0
var fresh := true


func mat_of(k: String) -> Material:
	if mats.has(k):
		return mats[k]
	if k == "ten":
		var s := StandardMaterial3D.new()
		s.albedo_color = colors["ten"]
		s.roughness = 0.52
		s.metallic_specular = 0.35
		s.backlight_enabled = true
		s.backlight = Color(0.12, 0.03, 0.02)
		mats[k] = s
		return s
	if k == "serit":
		var s := StandardMaterial3D.new()
		s.albedo_color = Color(0.72, 0.74, 0.75)
		s.metallic = 0.35
		s.roughness = 0.35
		mats[k] = s
		return s
	if colors.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://deneme/boya.gdshader")
		m.set_shader_parameter("base", colors[k])
		m.set_shader_parameter("rough", 0.38 if k == "baret" else 0.85)
		m.set_shader_parameter("wear", 0.5 if k == "baret" else 0.0)
		m.set_shader_parameter("bump_map", kit.btex_mip())
		m.set_shader_parameter("mud_tex", load("res://deneme/tex/brown_mud_rocks_01_diff.jpg"))
		mats[k] = m
		return m
	return super.mat_of(k)


## Bir parçayı bir kez çizer, sonraki işçiler aynı çizimi kendi renkleriyle kullanır.
func part(id: String, draw: Callable) -> Node3D:
	if not cache.has(id):
		draw.call()
		var list := []
		for k: String in sts:
			list.append([k, sts[k].commit()])
		sts.clear()
		cache[id] = list
	var n := Node3D.new()
	add_child(n)
	for e: Array in cache[id]:
		var mi := MeshInstance3D.new()
		mi.mesh = e[1]
		mi.material_override = mat_of(e[0])
		n.add_child(mi)
	return n


## Halkalardan yumuşak gövde örer. Halka: [merkez, yarı en, yarı derinlik]. fold: kumaş kıvrımı.
func loft(m: String, rings: Array, fold := 0.0, seg := 16, ex_ := 2.2, axis := "y") -> void:
	var fine := []
	for i in rings.size() - 1:
		var a: Array = rings[maxi(i - 1, 0)]
		var b: Array = rings[i]
		var c: Array = rings[i + 1]
		var d: Array = rings[mini(i + 2, rings.size() - 1)]
		for j in 3:
			var t := j / 3.0
			fine.append([b[0].cubic_interpolate(c[0], a[0], d[0], t), cubic_interpolate(b[1], c[1], a[1], d[1], t), cubic_interpolate(b[2], c[2], a[2], d[2], t)])
	fine.append(rings[-1])
	var side := Vector3.BACK if axis == "y" else Vector3.UP
	var rows := fine.size()
	var pts := []
	for i in rows:
		var row := []
		for j in seg:
			var an := TAU * j / seg
			var f := 1.0 + fold * (sin(an * 3.0 + i * 1.7) * 0.6 + sin(an * 5.0 - i * 2.3) * 0.4)
			row.append(fine[i][0] + Vector3.RIGHT * signf(cos(an)) * pow(absf(cos(an)), 2.0 / ex_) * fine[i][1] * f + side * signf(sin(an)) * pow(absf(sin(an)), 2.0 / ex_) * fine[i][2] * f)
		pts.append(row)
	var ns := []
	for i in rows:
		var row := []
		for j in seg:
			var n: Vector3 = (pts[i][(j + 1) % seg] - pts[i][(j + seg - 1) % seg]).cross(pts[mini(i + 1, rows - 1)][j] - pts[maxi(i - 1, 0)][j]).normalized()
			row.append(-n if n.dot(pts[i][j] - fine[i][0]) < 0.0 else n)
		ns.append(row)
	var s := st(m)
	for i in rows - 1:
		for j in seg:
			var k := (j + 1) % seg
			quad(s, [pts[i][j], pts[i][k], pts[i + 1][k], pts[i + 1][j]], [ns[i][j], ns[i][k], ns[i + 1][k], ns[i + 1][j]], 0.0)
	for e: Array in [[0, 1], [rows - 1, rows - 2]]:
		var n: Vector3 = (fine[e[0]][0] - fine[e[1]][0]).normalized()
		for j in seg:
			tri3(s, [fine[e[0]][0], pts[e[0]][j], pts[e[0]][(j + 1) % seg]], [n, n, n], 0.0)


func ball(m: String, c: Vector3, r: Vector3, seg := 14) -> void:
	var rings := []
	for i in 6:
		var a := lerpf(-1.45, 1.45, i / 5.0)
		rings.append([c + Vector3.UP * sin(a) * r.y, cos(a) * r.x, cos(a) * r.z])
	loft(m, rings, 0.0, seg, 2.0)


func y(h: float, a: float, b: float, z := 0.0) -> Array:
	return [Vector3(0, h, z), a, b]


func build() -> void:
	parts["kalca"] = part("kalca", func() -> void:
		mud_y = Vector2(-0.6, 0.1)
		loft("pantolon", [y(-0.13, 0.12, 0.09), y(-0.07, 0.165, 0.118), y(0.03, 0.168, 0.12), y(0.1, 0.156, 0.113)], 0.015)
		mud_y = Vector2(1, 0)
		loft("siyah", [y(0.07, 0.162, 0.119), y(0.115, 0.161, 0.118)], 0.0)
		box("celik", Vector3(0, 0.092, -0.121), Vector3(0.05, 0.04, 0.012), 0.003, 0.006))
	parts["govde"] = part("govde", func() -> void:
		mud_y = Vector2(-0.35, 0.4)
		loft("gomlek", [y(-0.02, 0.15, 0.11), y(0.12, 0.158, 0.114), y(0.28, 0.183, 0.124), y(0.38, 0.19, 0.118), y(0.435, 0.155, 0.1), y(0.475, 0.088, 0.078), y(0.5, 0.07, 0.07)], 0.015, 20)
		loft("yelek", [y(0.0, 0.17, 0.128), y(0.13, 0.174, 0.13), y(0.28, 0.195, 0.139), y(0.375, 0.186, 0.132), y(0.44, 0.146, 0.112), y(0.468, 0.105, 0.092)], 0.02, 24)
		mud_y = Vector2(1, 0)
		for h: float in [0.075, 0.215]:
			var a := lerpf(0.177, 0.19, h / 0.28)
			loft("serit", [y(h, a, a * 0.752), y(h + 0.045, a + 0.004, a * 0.752 + 0.003)], 0.0, 24)
		box("siyah", Vector3(0, 0.2, -0.139), Vector3(0.012, 0.38, 0.01), 0.003, 0.004)
		for x: float in [-0.1, 0.1]:
			box("serit", Vector3(x, 0.335, -0.131), Vector3(0.035, 0.15, 0.012), 0.003, 0.004)
			box("yelek", Vector3(x, 0.155, -0.134), Vector3(0.095, 0.075, 0.02), 0.006, 0.01)
		loft("ten", [y(0.46, 0.056, 0.058, 0.01), y(0.56, 0.052, 0.056, -0.004)]))
	parts["bas"] = part("bas" + ("_sakal" if colors["sakal_var"] else ""), _head)
	for s: String in ["L", "R"]:
		parts["uyluk" + s] = part("uyluk", func() -> void:
			mud_y = Vector2(-0.75, 0.0)
			loft("pantolon", [y(0.04, 0.07, 0.075), y(0.0, 0.088, 0.095), y(-0.15, 0.084, 0.09), y(-0.3, 0.071, 0.077), y(-0.41, 0.066, 0.072), y(-0.47, 0.05, 0.056)], 0.03)
			box("pantolon", Vector3(0, -0.4, -0.066), Vector3(0.1, 0.14, 0.025), 0.008, 0.02))
		parts["baldir" + s] = part("baldir", func() -> void:
			mud_y = Vector2(-0.52, 0.02)
			loft("pantolon", [y(0.05, 0.045, 0.05), y(0.0, 0.066, 0.071), y(-0.12, 0.068, 0.075, 0.008), y(-0.26, 0.061, 0.067, 0.004), y(-0.35, 0.068, 0.076), y(-0.4, 0.062, 0.07)], 0.045))
		parts["ayak" + s] = part("ayak", func() -> void:
			mud_y = Vector2(-0.1, 0.11)
			loft("bot", [y(0.09, 0.052, 0.06), y(0.02, 0.05, 0.062), y(-0.05, 0.05, 0.066)])
			loft("bot", [[Vector3(0, -0.03, 0.075), 0.03, 0.025], [Vector3(0, -0.025, 0.05), 0.045, 0.042], [Vector3(0, -0.02, -0.03), 0.047, 0.05], [Vector3(0, -0.037, -0.11), 0.053, 0.036], [Vector3(0, -0.044, -0.17), 0.047, 0.028], [Vector3(0, -0.05, -0.195), 0.026, 0.017]], 0.0, 16, 2.4, "z")
			prism("siyah", soft_poly([Vector2(-0.045, -0.085), Vector2(0.045, -0.085), Vector2(0.058, 0.1), Vector2(0.04, 0.2), Vector2(-0.04, 0.2), Vector2(-0.058, 0.1)], 0.04), -ANKLE, -0.062, 0.005, "y"))
		parts["kol" + s] = part("kol", func() -> void:
			mud_y = Vector2(-1.0, 0.0)
			loft("gomlek", [y(0.055, 0.03, 0.035), y(0.03, 0.058, 0.062), y(-0.03, 0.065, 0.068), y(-0.15, 0.056, 0.058), y(-0.27, 0.049, 0.05), y(-0.32, 0.034, 0.035)], 0.04))
		parts["onkol" + s] = part("onkol", func() -> void:
			mud_y = Vector2(-0.6, -0.05)
			loft("gomlek", [y(0.035, 0.03, 0.03), y(0.0, 0.048, 0.049), y(-0.08, 0.049, 0.05), y(-0.17, 0.041, 0.042), y(-0.195, 0.044, 0.045)], 0.045)
			loft("ten", [y(-0.18, 0.033, 0.03), y(-0.24, 0.028, 0.025)])
			mud_y = Vector2(-0.5, -0.1)
			loft("eldiven", [y(-0.21, 0.037, 0.034), y(-0.25, 0.034, 0.03), y(-0.285, 0.036, 0.03), y(-0.325, 0.034, 0.028)])
			for i in 4:
				var x := -0.028 + i * 0.0187
				tube("eldiven", Vector3(x, -0.32, 0.012), Vector3(x, -0.345, -0.012), 0.0105, 0.0105, 7)
				tube("eldiven", Vector3(x, -0.342, -0.01), Vector3(x, -0.318, -0.036), 0.0105, 0.009, 7)
			tube("eldiven", Vector3(0.03, -0.27, -0.01), Vector3(0.022, -0.305, -0.036), 0.013, 0.01, 7))
	parts["kurek"] = part("kurek", func() -> void:
		mud_y = Vector2(1, 0)
		tube("sap", Vector3.ZERO, Vector3(0, 0, -SHAFT), 0.017, 0.019, 10)
		pipe("siyah", [Vector3(-0.05, 0, 0.09), Vector3(0.05, 0, 0.09)], 0.013)
		for x: float in [-0.05, 0.05]:
			pipe("celik", [Vector3(x, 0, 0.09), Vector3(x * 0.2, 0, 0.0)], 0.008)
		tube("celik", Vector3(0, 0, -SHAFT + 0.1), Vector3(0, 0, -SHAFT - 0.06), 0.024, 0.02, 12)
		prism("celik", soft_poly([Vector2(-0.095, SHAFT), Vector2(0.095, SHAFT), Vector2(0.1, SHAFT + 0.17), Vector2(0.0, SHAFT + 0.29), Vector2(-0.1, SHAFT + 0.17)], 0.05), -0.006, 0.004, 0.002, "y")
		for x: float in [-0.094, 0.094]:
			tube("celik", Vector3(x, 0.006, -SHAFT - 0.01), Vector3(x, 0.006, -SHAFT - 0.17), 0.006, 0.006, 6))
	var soil := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 12
	sm.rings = 7
	soil.mesh = sm
	soil.material_override = mat_of("toprak")
	soil.position = Vector3(0, 0.02, -SHAFT - 0.13)
	soil.scale = Vector3(0.17, 0.11, 0.2)
	parts["kurek"].add_child(soil)
	parts["toprak"] = soil
	parts["cevher"] = part("cevher", func() -> void:
		ball("cevher", Vector3.ZERO, Vector3(0.09, 0.075, 0.08), 9)
		ball("cevher", Vector3(0.06, 0.02, 0.03), Vector3(0.06, 0.055, 0.06), 8)
		ball("pas", Vector3(-0.03, 0.05, -0.03), Vector3(0.035, 0.03, 0.035), 6))


func _head() -> void:
	mud_y = Vector2(1, 0)
	loft("ten", [y(-0.12, 0.034, 0.034, -0.044), y(-0.098, 0.055, 0.062, -0.026), y(-0.06, 0.068, 0.084, -0.009), y(0.0, 0.074, 0.094), y(0.05, 0.076, 0.097, 0.003), y(0.1, 0.06, 0.08, 0.006), y(0.125, 0.025, 0.03, 0.006)], 0.0, 20)
	loft("ten", [y(0.018, 0.008, 0.008, -0.092), y(-0.012, 0.012, 0.016, -0.098), y(-0.03, 0.017, 0.018, -0.099), y(-0.038, 0.01, 0.01, -0.095)], 0.0, 10)
	loft("agiz", [[Vector3(-0.022, -0.067, -0.084), 0.004, 0.003], [Vector3(0.022, -0.067, -0.084), 0.004, 0.003]], 0.0, 6, 2.0, "z")
	for x: float in [-0.028, 0.028]:
		ball("goz", Vector3(x, 0.014, -0.08), Vector3(0.0115, 0.0065, 0.011), 10)
		ball("siyah", Vector3(x, 0.014, -0.0895), Vector3(0.0062, 0.0062, 0.004), 8)
		ball("sac", Vector3(x, 0.033, -0.089), Vector3(0.018, 0.0045, 0.008), 8)
		ball("ten", Vector3(signf(x) * 0.073, -0.002, 0.012), Vector3(0.012, 0.03, 0.02), 10)
		# baret kayışı
		pipe("siyah", [Vector3(signf(x) * 0.078, 0.05, -0.01), Vector3(signf(x) * 0.069, -0.05, -0.025), Vector3(signf(x) * 0.03, -0.118, -0.04)], 0.0035)
	loft("sac", [y(-0.05, 0.06, 0.06, 0.028), y(0.0, 0.074, 0.075, 0.026), y(0.055, 0.079, 0.082, 0.022)], 0.02, 18)
	if colors["sakal_var"]:
		loft("sac", [y(-0.13, 0.036, 0.036, -0.045), y(-0.106, 0.059, 0.066, -0.028), y(-0.08, 0.067, 0.08, -0.015), y(-0.074, 0.05, 0.05, -0.01)], 0.03, 20)
		ball("sac", Vector3(0, -0.049, -0.088), Vector3(0.034, 0.009, 0.013), 10)
	# baret, siperlik, lamba
	loft("baret", [y(0.045, 0.106, 0.128, 0.004), y(0.08, 0.104, 0.126, 0.004), y(0.125, 0.09, 0.11, 0.004), y(0.158, 0.057, 0.07, 0.004), y(0.17, 0.015, 0.02, 0.004)], 0.0, 28)
	loft("baret", [y(0.04, 0.119, 0.142, -0.002), y(0.05, 0.106, 0.128, 0.004)], 0.0, 28)
	prism("baret", soft_poly([Vector2(-0.09, 0.08), Vector2(0.09, 0.08), Vector2(0.06, 0.19), Vector2(-0.06, 0.19)], 0.05), 0.037, 0.046, 0.003, "y")
	for x: float in [-0.022, 0.0, 0.022]:
		pipe("baret", [Vector3(x, 0.13, -0.094), Vector3(x, 0.166, -0.04), Vector3(x, 0.169, 0.04), Vector3(x, 0.13, 0.104)], 0.006)
	box("siyah", Vector3(0, 0.092, -0.128), Vector3(0.05, 0.04, 0.03), 0.006, 0.01)
	tube("far", Vector3(0, 0.092, -0.142), Vector3(0, 0.092, -0.147), 0.015, 0.015, 12)


# --- hareket ---

## Kemiği a noktasından b noktasına uzatır (parça -Y yönüne çizilidir). front: ön yüzün baktığı yön.
func bone(k: String, a: Vector3, b: Vector3, front: Vector3) -> void:
	var up := (a - b).normalized()
	var x := front.cross(up)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	parts[k].transform = Transform3D(Basis(-x, up, (-x).cross(up)), a)


## İki kemikli uzuvda dirsek ya da diz noktası.
func joint(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := b - a
	var dist := clampf(d.length(), 0.05, (l1 + l2) * 0.998)
	var dir := d.normalized()
	var along := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var out := (pole - dir * pole.dot(dir)).normalized()
	return a + dir * along + out * sqrt(maxf(l1 * l1 - along * along, 0.0))


func setup_worker(worker: Worker, k: Node) -> void:
	w = worker
	kit = k
	name = "Gercek"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var i: int = kit.get_meta("isci_no", 0)
	kit.set_meta("isci_no", i + 1)
	colors = {
		"baret": [Color(0.93, 0.7, 0.1), Color(0.85, 0.85, 0.83), Color(0.75, 0.12, 0.08), Color(0.1, 0.25, 0.6), Color(0.1, 0.42, 0.2)][i % 5],
		"yelek": [Color(0.95, 0.36, 0.05), Color(0.72, 0.85, 0.08)][i % 2],
		"gomlek": [Color(0.16, 0.22, 0.33), Color(0.36, 0.35, 0.33), Color(0.42, 0.15, 0.12), Color(0.2, 0.28, 0.2)][i % 4],
		"pantolon": [Color(0.13, 0.17, 0.26), Color(0.27, 0.22, 0.16), Color(0.17, 0.17, 0.18)][i % 3],
		"ten": [Color(0.72, 0.48, 0.35), Color(0.55, 0.35, 0.23), Color(0.8, 0.58, 0.45), Color(0.36, 0.22, 0.15)][i % 4],
		"sac": [Color(0.05, 0.035, 0.025), Color(0.16, 0.09, 0.05), Color(0.25, 0.23, 0.21)][i % 3],
		"bot": Color(0.2, 0.12, 0.07), "eldiven": Color(0.5, 0.38, 0.22), "sap": Color(0.5, 0.33, 0.18), "goz": Color(0.6, 0.57, 0.54),
		"agiz": Color(0.32, 0.12, 0.1), "cevher": Color(0.24, 0.24, 0.26), "pas": Color(0.4, 0.16, 0.08), "sakal_var": i % 2 == 0}
	w.get_node("Body").hide()
	w.add_child(self)
	build()
	was = w.global_position
	yaw = w.rotation.y


func _physics_process(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	if w == null or not is_instance_valid(w):
		return
	var at := w.get_global_transform_interpolated().origin
	var moved := Vector2(at.x - was.x, at.z - was.z).length()
	was = at
	if moved < 1.0:
		phase = fposmod(phase + moved / 1.3, 1.0)
	if delta > 0.0:
		speed = lerpf(speed, minf(moved / delta, 4.0) / 3.2, 1.0 - exp(-10.0 * delta))
	yaw = lerp_angle(yaw, w.rotation.y, 1.0 - exp(-12.0 * delta))
	var stopped := w.state == Worker.State.STOPPED or (w.unpaid > 0 and w.state != Worker.State.WALK)
	# Arama yalnız bir an sürer; o sırada önceki hareket korunur.
	hold += delta
	var want := 2 if stopped else (1 if w.state == Worker.State.DIG else 0)
	if want == act or w.state != Worker.State.SEARCH or hold > 0.25 or stopped:
		act = want
		hold = 0.0
	animate_worker(at, delta)


func animate_worker(at: Vector3, delta: float) -> void:
	var soft := 1.0 if fresh else 1.0 - exp(-20.0 * delta)
	var ease := 1.0 if fresh else 1.0 - exp(-9.0 * delta)
	fresh = false
	ground = lerpf(ground, kit.height(at.x, at.z), ease) if soft < 1.0 else kit.height(at.x, at.z)
	global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, ground, at.z))
	var near: bool = kit.cam == null or kit.cam.global_position.distance_to(at) < 22.0
	var walking := clampf(speed, 0.0, 1.0) if act == 0 else 0.0
	var swing := sin(phase * TAU)
	var g := Vector3(0.3, 0.98, 0.38)
	var t := Vector3(0.34, 0.72, -0.98)
	var ln := 0.05 + 0.11 * walking
	var lh := Vector3(-0.27, 0.9 + 0.08 * absf(swing) * walking, -0.05 + 0.3 * swing * walking)
	var full := 0.0
	if act == 1:
		var p := clampf(w._timer / GameState.worker_dig_time, 0.0, 1.0)
		var i := 0
		while i < DIG.size() - 2 and p > DIG[i + 1][0]:
			i += 1
		var u := smoothstep(DIG[i][0], DIG[i + 1][0], p)
		g = DIG[i][1].lerp(DIG[i + 1][1], u)
		t = DIG[i][2].lerp(DIG[i + 1][2], u)
		ln = lerpf(DIG[i][3], DIG[i + 1][3], u)
		full = smoothstep(0.55, 0.66, p) * (1.0 - smoothstep(0.82, 0.88, p))
	elif act == 2:
		g = Vector3(0.36, 1.33, -0.2)
		t = Vector3(0.36, -0.06, -0.26)
		lh = Vector3(-0.19, 1.0, -0.03)
		ln = 0.0
	grip = grip.lerp(g, soft)
	tip = tip.lerp(t, soft)
	lean = lerpf(lean, ln, soft)
	parts["toprak"].visible = full > 0.05
	parts["toprak"].scale = Vector3(0.17, 0.11, 0.2) * maxf(full, 0.05)
	# ayaklar
	var feet := []
	for s in 2:
		var x := -0.11 if s == 0 else 0.11
		var ph := fposmod(phase + s * 0.5, 1.0)
		var z: float
		var up := 0.0
		if ph < 0.55:
			z = lerpf(-0.3, 0.3, ph / 0.55)
		else:
			var u := (ph - 0.55) / 0.45
			z = lerpf(0.3, -0.3, smoothstep(0.0, 1.0, u))
			up = sin(u * PI) * 0.15
		var still := Vector3(x * 1.35, 0, (-0.26 if s == 0 else 0.22) if act == 1 else (-0.03 if s == 0 else 0.04))
		var f := still.lerp(Vector3(x, up, z), walking)
		if near:
			var q := to_global(Vector3(f.x, 0, f.z))
			f.y += clampf(kit.height(q.x, q.z) - ground, -0.35, 0.35)
		feet.append([f, up * walking, z * walking])
	var low := minf(feet[0][0].y, feet[1][0].y)
	var hip := Vector3(0, 0.915 + minf(low, 0.0) * 0.85 - lean * 0.17 - 0.03 * walking + 0.025 * absf(sin(phase * TAU)) * walking, 0.05 + lean * 0.12)
	var twist := (tip.x * 0.45 if act == 1 else swing * 0.14 * walking)
	parts["kalca"].transform = Transform3D(Basis(Vector3.UP, -twist * 0.3) * Basis(Vector3.RIGHT, -lean * 0.4), hip)
	var chest := Basis(Vector3.UP, -twist) * Basis(Vector3.RIGHT, -lean)
	var waist: Vector3 = hip + Vector3(0, 0.08, 0)
	parts["govde"].transform = Transform3D(chest, waist)
	parts["bas"].transform = Transform3D(Basis(Vector3.UP, -twist * 0.6) * Basis(Vector3.RIGHT, -0.45 if act == 1 else -0.05 - lean * 0.2), waist + chest * Vector3(0, 0.53, -0.005) + Vector3(0, 0.085, -0.012 - lean * 0.04))
	for s in 2:
		var n := "L" if s == 0 else "R"
		var root: Vector3 = hip + parts["kalca"].basis * Vector3(-0.09 if s == 0 else 0.09, -0.04, 0)
		var f: Vector3 = feet[s][0]
		var pitch: float = -feet[s][1] * 3.2 + (maxf(feet[s][2] - 0.2, 0.0) * -1.8 if feet[s][1] <= 0.0 else 0.0)
		var ankle := f + Vector3(0, ANKLE - pitch * 0.05, 0)
		var reach: Vector3 = ankle - root
		ankle = root + reach.limit_length((THIGH + SHIN) * 0.997)
		var knee := joint(root, ankle, THIGH, SHIN, Vector3(-0.12 if s == 0 else 0.12, 0, -1))
		bone("uyluk" + n, root, knee, Vector3.FORWARD)
		bone("baldir" + n, knee, ankle, Vector3.FORWARD)
		parts["ayak" + n].transform = Transform3D(Basis(Vector3.UP, 0.14 if s == 0 else -0.14) * Basis(Vector3.RIGHT, pitch), ankle)
	# kürek ve eller
	var dir := (tip - grip).normalized()
	var side := Vector3.UP - dir * dir.y
	if side.length() < 0.15:
		side = Vector3.BACK
	side = side.normalized()
	parts["kurek"].transform = Transform3D(Basis((-dir).cross(side).normalized() * -1.0, side, -dir), grip)
	var carry := act == 0
	var right := grip + dir * (0.5 if carry else (0.0 if act == 1 else 0.02))
	var left := grip + dir * 0.46 if act == 1 else lh
	if w.carried > 0 and act != 1:
		left = Vector3(-0.2, 1.02, -0.3)
	left_hand = left_hand.lerp(left, soft)
	parts["cevher"].visible = w.carried > 0 and act != 1
	parts["cevher"].position = left_hand + Vector3(0.0, 0.09, -0.04)
	_arm("L", waist + chest * Vector3(-0.19, 0.395, 0), left_hand, Vector3(-0.8, -0.5, 0.6) if act != 2 else Vector3(-1, 0, 0.35), dir)
	_arm("R", waist + chest * Vector3(0.19, 0.395, 0), right, Vector3(0.8, -0.5, 0.7), dir)


func _arm(s: String, root: Vector3, hand: Vector3, pole: Vector3, _dir: Vector3) -> void:
	hand = root + (hand - root).limit_length((UPPER + FORE) * 0.995)
	var elbow := joint(root, hand, UPPER, FORE, pole)
	bone("kol" + s, root, elbow, Vector3.FORWARD)
	bone("onkol" + s, elbow, hand, Vector3.FORWARD)
