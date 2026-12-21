# DENEME: gerçekçi ekskavatör modeli. Bütün parçalar kodla çizilir; oyun kuralları excavator.gd'de kalır.
# Kol, kepçe ilerlemesine göre üç eklemden bükülür; paletler gidilen yola göre döner.
extends Node3D

const L1 := 2.55
const L2 := 1.6
const ARM_X := 0.45
const PIVOT := Vector2(0.95, 1.3)
const LINKS := 46
## Kepçe hareketi: [ilerleme, pim ileri, pim yukarı, kepçe açısı]
const KEYS := [[0.0, 2.75, 1.55, -2.1], [0.2, 4.0, 1.25, 0.05], [0.36, 4.05, 0.62, -0.1], [0.5, 3.45, 0.42, -0.75],
	[0.62, 2.85, 0.75, -1.9], [0.76, 2.9, 1.75, -2.75], [0.86, 3.35, 1.9, -2.6], [0.93, 3.3, 1.85, -0.9], [1.0, 2.75, 1.55, -2.1]]

var ex: Excavator
var kit: Node
var mats := {}
var sts := {}
var mud_y := Vector2(0.2, 1.2)
var boom: Node3D
var stick: Node3D
var bucket: Node3D
var house: Node3D
var load_dirt: MeshInstance3D
var rods := {}
var tracks: Array[MultiMesh] = []
var roll := [0.0, 0.0]
var last: Transform3D
var smoke: CPUParticles3D
var spill: CPUParticles3D
var shake := 0.0
var spilled := false


func mat_of(k: String) -> Material:
	if mats.has(k):
		return mats[k]
	# renk, metal, pürüz, aşınma
	var defs := {
		"sari": [Color(0.93, 0.62, 0.08), 0.0, 0.36, 1.0], "koyu": [Color(0.17, 0.17, 0.18), 0.1, 0.55, 0.8],
		"celik": [Color(0.36, 0.35, 0.34), 0.75, 0.42, 1.0], "siyah": [Color(0.07, 0.07, 0.075), 0.0, 0.6, 0.4],
		"krom": [Color(0.82, 0.83, 0.85), 1.0, 0.12, 0.0], "deri": [Color(0.09, 0.085, 0.08), 0.0, 0.75, 0.0]}
	if defs.has(k):
		var d: Array = defs[k]
		var m := ShaderMaterial.new()
		m.shader = load("res://deneme/boya.gdshader")
		m.set_shader_parameter("base", d[0])
		m.set_shader_parameter("metal", d[1])
		m.set_shader_parameter("rough", d[2])
		m.set_shader_parameter("wear", d[3])
		m.set_shader_parameter("bump_map", kit.btex_mip())
		m.set_shader_parameter("mud_tex", load("res://deneme/tex/brown_mud_rocks_01_diff.jpg"))
		mats[k] = m
		return m
	var s := StandardMaterial3D.new()
	mats[k] = s
	match k:
		"cam":
			s.albedo_color = Color(0.55, 0.7, 0.72, 0.13)
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s.roughness = 0.04
			s.metallic_specular = 0.9
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
		"far":
			s.albedo_color = Color(0.95, 0.93, 0.85)
			s.emission_enabled = true
			s.emission = Color(1, 0.93, 0.75)
			s.emission_energy_multiplier = 0.7
			s.roughness = 0.1
		"ekran":
			s.albedo_color = Color(0.03, 0.05, 0.06)
			s.emission_enabled = true
			s.emission = Color(0.1, 0.45, 0.5)
			s.emission_energy_multiplier = 0.2
		"toprak":
			s.albedo_texture = load("res://deneme/tex/excavated_soil_wall_diff.jpg")
			s.albedo_color = Color(0.75, 0.62, 0.52)
			s.normal_enabled = true
			s.normal_texture = load("res://deneme/tex/brown_mud_rocks_01_nor.jpg")
			s.uv1_triplanar = true
			s.uv1_scale = Vector3.ONE * 0.9
	return s


# --- çizim araçları ---

func st(m: String) -> SurfaceTool:
	if not sts.has(m):
		sts[m] = SurfaceTool.new()
		sts[m].begin(Mesh.PRIMITIVE_TRIANGLES)
	return sts[m]


func flush(parent: Node3D) -> void:
	for k: String in sts:
		var mi := MeshInstance3D.new()
		sts[k].set_material(mat_of(k))
		mi.mesh = sts[k].commit()
		parent.add_child(mi)
		if k == "cam":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sts.clear()


func tri3(s: SurfaceTool, p: Array, n: Array, wear: float) -> void:
	var face: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if face.length_squared() < 1e-14:
		return
	var order := [0, 1, 2] if face.dot(n[0] + n[1] + n[2]) < 0.0 else [0, 2, 1]
	for i: int in order:
		var mud := 1.0 - smoothstep(mud_y.x, mud_y.y, p[i].y) if mud_y.y > mud_y.x else 0.0
		s.set_color(Color(wear, mud, 0))
		s.set_normal(n[i])
		s.add_vertex(p[i])


func quad(s: SurfaceTool, p: Array, n: Array, wear: float) -> void:
	tri3(s, [p[0], p[1], p[2]], [n[0], n[1], n[2]], wear)
	tri3(s, [p[0], p[2], p[3]], [n[0], n[2], n[3]], wear)


## Köşeleri yuvarlar.
func soft_poly(pts: Array, r: float, seg := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := pts.size()
	for i in c:
		var p: Vector2 = pts[i]
		var a: Vector2 = pts[(i + c - 1) % c] - p
		var b: Vector2 = pts[(i + 1) % c] - p
		var k := minf(r, minf(a.length(), b.length()) * 0.45)
		var pa := p + a.normalized() * k
		var pb := p + b.normalized() * k
		for j in seg + 1:
			var t := float(j) / seg
			out.append(pa.lerp(p, t).lerp(p.lerp(pb, t), t))
	return out


func normals2(poly: PackedVector2Array) -> PackedVector2Array:
	var area := 0.0
	var c := poly.size()
	var out := PackedVector2Array()
	for i in c:
		area += poly[i].cross(poly[(i + 1) % c])
	for i in c:
		var e := (poly[(i + 1) % c] - poly[i]).normalized()
		out.append(Vector2(e.y, -e.x) * signf(area))
	return out


## Profili eksen boyunca uzatır, kenarlarını pahlar.
## axis x: profil (ileri, yukarı); axis y: profil (sağ, ileri).
func prism(m: String, poly: PackedVector2Array, w0: float, w1: float, bevel := 0.02, axis := "x") -> void:
	var s := st(m)
	var c := poly.size()
	var en := normals2(poly)
	var inner := PackedVector2Array()
	var vn := []
	var at := func(p: Vector2, w: float) -> Vector3: return Vector3(w, p.y, -p.x) if axis == "x" else Vector3(p.x, w, -p.y)
	var dir := func(n: Vector2) -> Vector3: return Vector3(0, n.y, -n.x) if axis == "x" else Vector3(n.x, 0, -n.y)
	var ax := Vector3.RIGHT if axis == "x" else Vector3.UP
	for i in c:
		var a := en[(i + c - 1) % c]
		var b := en[i]
		var q := a.dot(b)
		inner.append(poly[i] - (a + b) / maxf(1.0 + q, 0.4) * bevel)
		vn.append([(a + b).normalized(), (a + b).normalized()] if q > 0.8 else [a, b])
	for i in c:
		var j := (i + 1) % c
		var na: Vector3 = dir.call(vn[i][1])
		var nb: Vector3 = dir.call(vn[j][0])
		quad(s, [at.call(poly[i], w0 + bevel), at.call(poly[j], w0 + bevel), at.call(poly[j], w1 - bevel), at.call(poly[i], w1 - bevel)], [na, nb, nb, na], 0.0)
		for e in [[w0 + bevel, w0, -ax], [w1 - bevel, w1, ax]]:
			var ma: Vector3 = (na + e[2]).normalized()
			var mb: Vector3 = (nb + e[2]).normalized()
			quad(s, [at.call(poly[i], e[0]), at.call(poly[j], e[0]), at.call(inner[j], e[1]), at.call(inner[i], e[1])], [ma, mb, mb, ma], 1.0)
	# Küçük profillerde üçgenleme hassasiyeti yetmiyor; pahsız profilin büyütülmüşü üçgenlenir.
	var big := PackedVector2Array()
	for q in poly:
		big.append(q * 1000.0)
	var ids := Geometry2D.triangulate_polygon(big)
	if ids.is_empty():
		push_warning("profil ucgenlenemedi: %s" % m)
	for i in range(0, ids.size(), 3):
		for e in [[w0, -ax], [w1, ax]]:
			tri3(s, [at.call(inner[ids[i]], e[0]), at.call(inner[ids[i + 1]], e[0]), at.call(inner[ids[i + 2]], e[0])], [e[1], e[1], e[1]], 0.0)


func box(m: String, c: Vector3, size: Vector3, r := 0.02, corner := 0.03) -> void:
	var h := size * 0.5
	var f := -c.z
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.6)
	prism(m, soft_poly([Vector2(f - h.z, c.y - h.y), Vector2(f + h.z, c.y - h.y), Vector2(f + h.z, c.y + h.y), Vector2(f - h.z, c.y + h.y)], corner, 3), c.x - h.x, c.x + h.x, r)


func tube(m: String, a: Vector3, b: Vector3, r: float, r2 := -1.0, seg := 14) -> void:
	if r2 < 0.0:
		r2 = r
	var s := st(m)
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	for i in seg:
		var n0 := u * cos(TAU * i / seg) + v * sin(TAU * i / seg)
		var n1 := u * cos(TAU * (i + 1) / seg) + v * sin(TAU * (i + 1) / seg)
		quad(s, [a + n0 * r, a + n1 * r, b + n1 * r2, b + n0 * r2], [n0, n1, n1, n0], 0.15)
		tri3(s, [a, a + n0 * r, a + n1 * r], [-d, -d, -d], 0.3)
		tri3(s, [b, b + n0 * r2, b + n1 * r2], [d, d, d], 0.3)


func pipe(m: String, pts: Array, r: float) -> void:
	for i in pts.size() - 1:
		tube(m, pts[i], pts[i + 1], r, r, 8)


## İçi boş çerçeve (kabin yanı). İç kenarın noktalarını döndürür.
func ring(m: String, poly: PackedVector2Array, inset: float, w0: float, w1: float) -> PackedVector2Array:
	var en := normals2(poly)
	var c := poly.size()
	var inn := PackedVector2Array()
	var s := st(m)
	var at := func(q: Vector2, w: float) -> Vector3: return Vector3(w, q.y, -q.x)
	for i in c:
		var a := en[(i + c - 1) % c]
		var b := en[i]
		inn.append(poly[i] - (a + b) / maxf(1.0 + a.dot(b), 0.4) * inset)
	for i in c:
		var j := (i + 1) % c
		var n := Vector3(0, en[i].y, -en[i].x)
		quad(s, [at.call(poly[i], w0), at.call(poly[j], w0), at.call(poly[j], w1), at.call(poly[i], w1)], [n, n, n, n], 0.35)
		quad(s, [at.call(inn[i], w0), at.call(inn[j], w0), at.call(inn[j], w1), at.call(inn[i], w1)], [-n, -n, -n, -n], 0.2)
		for e in [[w0, Vector3.LEFT], [w1, Vector3.RIGHT]]:
			quad(s, [at.call(poly[i], e[0]), at.call(poly[j], e[0]), at.call(inn[j], e[0]), at.call(inn[i], e[0])], [e[1], e[1], e[1], e[1]], 0.15)
	return inn


func sheet(m: String, pts: Array, n: Vector3) -> void:
	for i in range(1, pts.size() - 1):
		tri3(st(m), [pts[0], pts[i], pts[i + 1]], [n, n, n], 0.0)


func text(parent: Node3D, words: String, size: int, at: Vector3, basis_: Basis, color: Color) -> void:
	var t := Label3D.new()
	t.text = words
	t.font_size = size
	t.pixel_size = 0.004
	t.shaded = true
	t.outline_size = 0
	t.double_sided = false
	t.modulate = color
	t.position = at
	t.basis = basis_
	parent.add_child(t)


# --- parçalar ---

func undercarriage() -> void:
	mud_y = Vector2(0.1, 1.05)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.93
		prism("koyu", soft_poly([Vector2(-1.05, 0.2), Vector2(1.05, 0.2), Vector2(1.12, 0.36), Vector2(0.95, 0.53), Vector2(-0.95, 0.53), Vector2(-1.12, 0.36)], 0.06), x - 0.15, x + 0.15, 0.025)
		for i in 6:
			var z := -0.88 + i * 0.352
			tube("celik", Vector3(x - 0.19, 0.17, z), Vector3(x + 0.19, 0.17, z), 0.115)
		for z: float in [-0.45, 0.45]:
			tube("celik", Vector3(x - 0.17, 0.58, z), Vector3(x + 0.17, 0.58, z), 0.065)
		# ön avare teker, arka dişli
		tube("celik", Vector3(x - 0.13, 0.37, -1.23), Vector3(x + 0.13, 0.37, -1.23), 0.285, 0.285, 28)
		tube("koyu", Vector3(x - 0.2, 0.37, -1.23), Vector3(x + 0.2, 0.37, -1.23), 0.12)
		var gear := PackedVector2Array()
		for i in 44:
			gear.append(Vector2(-1.23, 0.37) + Vector2.from_angle(TAU * i / 44.0) * (0.31 if i % 4 < 2 else 0.255))
		prism("celik", gear, x - 0.05, x + 0.05, 0.01)
		tube("sari", Vector3(x - 0.2, 0.37, 1.23), Vector3(x + 0.2, 0.37, 1.23), 0.17, 0.17, 20)
		var hub := Vector3(x + sx * 0.2, 0.37, 1.23)
		for i in 8:
			var o := Vector3(0, sin(TAU * i / 8), cos(TAU * i / 8)) * 0.125
			tube("celik", hub + o, hub + o + Vector3(sx * 0.02, 0, 0), 0.018, 0.018, 6)
	prism("koyu", soft_poly([Vector2(-0.8, 0.45), Vector2(0.8, 0.45), Vector2(0.55, 0.78), Vector2(-0.55, 0.78)], 0.05), -0.8, 0.8, 0.03)
	tube("celik", Vector3(0, 0.74, 0), Vector3(0, 0.93, 0), 0.62, 0.62, 36)
	flush(self)
	# palet baklası
	mud_y = Vector2(-0.6, 0.9)
	box("celik", Vector3(0, -0.012, 0), Vector3(0.5, 0.03, 0.146), 0.006, 0.01)
	box("celik", Vector3(0, -0.04, 0.05), Vector3(0.49, 0.04, 0.02), 0.004, 0.006)
	for x: float in [-0.09, 0.09]:
		box("koyu", Vector3(x, 0.03, 0), Vector3(0.045, 0.06, 0.15), 0.008, 0.02)
	var link := ArrayMesh.new()
	for k: String in sts:
		sts[k].set_material(mat_of(k))
		sts[k].commit(link)
	sts.clear()
	for sx: float in [-1.0, 1.0]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = link
		mm.instance_count = LINKS
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position.x = sx * 0.93
		add_child(n)
		tracks.append(mm)
	place_track(0)
	place_track(1)


## Palet baklalarını kapalı yol üzerine dizer. roll: gidilen yol.
func place_track(side: int) -> void:
	var r := 0.315
	var half := 1.23
	var straight := half * 2.0
	var arc := PI * r
	var total := 2.0 * (straight + arc)
	for i in LINKS:
		var s := fposmod(i * total / LINKS + roll[side], total)
		var p: Vector2  # (z, y)
		var a: float  # paletin dışına bakan yön
		if s < straight:
			p = Vector2(-half + s, 0.37 - r)
			a = -PI / 2
		elif s < straight + arc:
			a = -PI / 2 + (s - straight) / r
			p = Vector2(half, 0.37) + Vector2(cos(a), sin(a)) * r
		elif s < 2.0 * straight + arc:
			var u := s - straight - arc
			p = Vector2(half - u, 0.37 + r - 0.028 * pow(sin(u / straight * TAU * 1.5), 2.0))
			a = PI / 2
		else:
			a = PI / 2 + (s - 2.0 * straight - arc) / r
			p = Vector2(-half, 0.37) + Vector2(cos(a), sin(a)) * r
		var out := Vector3(0, sin(a), cos(a))
		tracks[side].set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -out, Vector3.RIGHT.cross(-out)), Vector3(0, p.y, p.x)))


func upper() -> void:
	house = Node3D.new()
	add_child(house)
	mud_y = Vector2(0.75, 1.75)
	prism("koyu", soft_poly([Vector2(-1.14, -1.1), Vector2(1.14, -1.1), Vector2(1.14, 0.98), Vector2(-1.14, 0.98)], 0.1), 0.93, 1.06, 0.02, "y")
	# motor kaputu ve arka ağırlık
	prism("sari", soft_poly([Vector2(-1.12, -1.12), Vector2(1.12, -1.12), Vector2(1.12, -0.42), Vector2(-1.12, -0.42)], 0.07), 1.06, 1.83, 0.045, "y")
	var tail := PackedVector2Array([Vector2(1.16, -1.05)])
	for i in 15:
		var a := lerpf(0.0, -PI, i / 14.0)
		tail.append(Vector2(cos(a) * 1.16, -1.22 + sin(a) * 0.45))
	tail.append(Vector2(-1.16, -1.05))
	prism("koyu", tail, 0.97, 1.62, 0.06, "y")
	box("sari", Vector3(0, 1.86, 0.78), Vector3(1.5, 0.07, 0.5), 0.02)
	for sx: float in [-1.0, 1.0]:
		for i in 7:
			box("siyah", Vector3(sx * 1.122, 1.22 + i * 0.075, 0.76), Vector3(0.02, 0.035, 0.46), 0.005, 0.01)
	for i in 5:
		box("siyah", Vector3(-0.35 + i * 0.17, 1.9, 0.78), Vector3(0.09, 0.02, 0.36), 0.004, 0.01)
	# egzoz
	pipe("celik", [Vector3(0.88, 1.8, 0.62), Vector3(0.88, 2.2, 0.62), Vector3(0.88, 2.29, 0.68), Vector3(0.88, 2.33, 0.79)], 0.048)
	tube("koyu", Vector3(0.88, 1.84, 0.62), Vector3(0.88, 2.08, 0.62), 0.08)
	# sağ yan: yakıt deposu, basamak, korkuluk
	prism("sari", soft_poly([Vector2(-0.36, 1.06), Vector2(0.98, 1.06), Vector2(0.98, 1.36), Vector2(0.78, 1.62), Vector2(-0.36, 1.62)], 0.05), 0.74, 1.13, 0.03)
	tube("siyah", Vector3(0.94, 1.6, -0.1), Vector3(0.94, 1.67, -0.1), 0.06)
	box("siyah", Vector3(0.94, 1.63, -0.5), Vector3(0.28, 0.012, 0.4), 0.003, 0.01)
	pipe("siyah", [Vector3(1.09, 1.55, -0.85), Vector3(1.09, 1.98, -0.72), Vector3(1.09, 1.98, 0.3), Vector3(1.09, 1.62, 0.3)], 0.017)
	pipe("siyah", [Vector3(-0.95, 1.8, 1.05), Vector3(-0.95, 2.06, 1.05), Vector3(0.7, 2.06, 1.05), Vector3(0.7, 1.8, 1.05)], 0.017)
	# kolun bağlandığı kulaklar
	for x: float in [ARM_X - 0.23, ARM_X + 0.17]:
		prism("sari", soft_poly([Vector2(0.45, 1.0), Vector2(1.2, 1.0), Vector2(1.12, 1.22), Vector2(1.03, 1.42), Vector2(0.86, 1.42), Vector2(0.6, 1.25)], 0.05), x, x + 0.06, 0.012)
	tube("celik", Vector3(ARM_X - 0.26, 1.3, -0.95), Vector3(ARM_X + 0.26, 1.3, -0.95), 0.055)
	tube("celik", Vector3(ARM_X - 0.3, 1.08, -1.12), Vector3(ARM_X + 0.3, 1.08, -1.12), 0.045)
	cab()
	flush(house)
	text(house, "MEKATRON", 46, Vector3(0, 1.32, 1.68), Basis.IDENTITY, Color(0.9, 0.62, 0.12))
	text(house, "MK-60", 46, Vector3(1.138, 1.3, -0.3), Basis(Vector3.UP, PI / 2), Color(0.08, 0.08, 0.08))


func cab() -> void:
	var x0 := -1.1
	var x1 := -0.06
	var prof := soft_poly([Vector2(-0.68, 1.06), Vector2(0.93, 1.06), Vector2(1.0, 1.55), Vector2(0.74, 2.83), Vector2(-0.68, 2.83)], 0.12, 5)
	var inn := ring("koyu", prof, 0.075, x0, x0 + 0.06)
	ring("koyu", prof, 0.075, x1 - 0.06, x1)
	for x: float in [x0 + 0.03, x1 - 0.03]:
		var pts: Array = []
		for q in inn:
			pts.append(Vector3(x, q.y, -q.x))
		sheet("cam", pts, Vector3(signf(x + 0.58), 0, 0))
		box("koyu", Vector3(x, 1.95, 0.2), Vector3(0.05, 1.7, 0.05), 0.008, 0.01)
		prism("sari", soft_poly([Vector2(-0.63, 1.09), Vector2(0.9, 1.09), Vector2(0.95, 1.5), Vector2(-0.63, 1.5)], 0.05), x - 0.032, x + 0.032, 0.01)
	prism("sari", soft_poly([Vector2(-0.74, 2.8), Vector2(0.82, 2.8), Vector2(0.72, 2.9), Vector2(-0.68, 2.9)], 0.04), x0 - 0.03, x1 + 0.03, 0.03)
	box("koyu", Vector3(-0.58, 1.1, -0.1), Vector3(1.0, 0.07, 1.6))
	box("koyu", Vector3(-0.58, 1.3, 0.66), Vector3(1.0, 0.45, 0.05))
	box("sari", Vector3(-0.58, 1.28, -0.945), Vector3(0.94, 0.36, 0.035), 0.01)
	sheet("cam", [Vector3(x0 + 0.05, 1.52, -0.985), Vector3(x1 - 0.05, 1.52, -0.985), Vector3(x1 - 0.05, 2.76, -0.745), Vector3(x0 + 0.05, 2.76, -0.745)], Vector3(0, 0.2, -1).normalized())
	sheet("cam", [Vector3(x0 + 0.05, 1.52, 0.66), Vector3(x1 - 0.05, 1.52, 0.66), Vector3(x1 - 0.05, 2.76, 0.66), Vector3(x0 + 0.05, 2.76, 0.66)], Vector3(0, 0, 1))
	box("koyu", Vector3(-0.58, 1.5, -0.965), Vector3(0.95, 0.05, 0.05))
	box("koyu", Vector3(-0.58, 2.76, -0.74), Vector3(0.95, 0.06, 0.05))
	pipe("siyah", [Vector3(-0.6, 1.53, -1.0), Vector3(-0.72, 2.2, -0.875)], 0.008)
	# içerisi: koltuk, konsollar, kumanda kolları, pedallar, ekran
	box("deri", Vector3(-0.58, 1.5, 0.22), Vector3(0.5, 0.14, 0.5), 0.05, 0.06)
	box("siyah", Vector3(-0.58, 1.3, 0.22), Vector3(0.36, 0.3, 0.36))
	prism("deri", soft_poly([Vector2(-0.36, 1.55), Vector2(-0.48, 1.57), Vector2(-0.58, 2.2), Vector2(-0.49, 2.22)], 0.04), -0.8, -0.36, 0.03)
	for x: float in [-0.93, -0.23]:
		box("siyah", Vector3(x, 1.62, 0.05), Vector3(0.14, 0.1, 0.5), 0.02)
		tube("krom", Vector3(x, 1.66, -0.14), Vector3(x, 1.8, -0.16), 0.011)
		tube("siyah", Vector3(x, 1.79, -0.16), Vector3(x, 1.91, -0.175), 0.026, 0.02)
	for x: float in [-0.67, -0.49]:
		pipe("siyah", [Vector3(x, 1.13, -0.55), Vector3(x, 1.7, -0.5)], 0.014)
		box("siyah", Vector3(x, 1.15, -0.66), Vector3(0.1, 0.03, 0.2), 0.008)
	box("siyah", Vector3(-0.17, 1.83, -0.62), Vector3(0.05, 0.2, 0.26))
	box("ekran", Vector3(-0.2, 1.83, -0.62), Vector3(0.012, 0.16, 0.21), 0.002, 0.005)
	# tavan farları, tepe lambası, ayna
	for x: float in [-0.95, -0.22]:
		box("siyah", Vector3(x, 2.94, -0.72), Vector3(0.16, 0.1, 0.09))
		box("far", Vector3(x, 2.94, -0.768), Vector3(0.13, 0.07, 0.01), 0.002, 0.01)
	pipe("siyah", [Vector3(-1.1, 2.5, -0.78), Vector3(-1.3, 2.52, -0.86)], 0.012)
	box("siyah", Vector3(-1.34, 2.38, -0.87), Vector3(0.15, 0.28, 0.035))


func arm() -> void:
	mud_y = Vector2(1, 0)
	boom = Node3D.new()
	add_child(boom)
	prism("sari", soft_poly([Vector2(-0.12, -0.08), Vector2(0.08, -0.15), Vector2(1.02, 0.32), Vector2(1.4, 0.33), Vector2(2.6, -0.11), Vector2(2.68, 0.0), Vector2(2.6, 0.12), Vector2(1.42, 0.73), Vector2(0.95, 0.71), Vector2(-0.08, 0.13)], 0.09, 5), -0.15, 0.15, 0.022)
	for x: float in [-0.19, 0.13]:
		prism("sari", soft_poly([Vector2(1.0, 0.36), Vector2(1.34, 0.36), Vector2(1.25, 0.6), Vector2(1.1, 0.6)], 0.05), x, x + 0.06, 0.01)
	prism("sari", soft_poly([Vector2(1.0, 0.68), Vector2(1.35, 0.68), Vector2(1.24, 0.88), Vector2(1.1, 0.88)], 0.05), -0.09, 0.09, 0.01)
	tube("celik", Vector3(-0.24, 0.47, -1.18), Vector3(0.24, 0.47, -1.18), 0.045)
	tube("celik", Vector3(-0.14, 0.8, -1.17), Vector3(0.14, 0.8, -1.17), 0.04)
	tube("celik", Vector3(-0.21, 0, -L1), Vector3(0.21, 0, -L1), 0.055)
	for x: float in [0.04, 0.12]:
		pipe("siyah", [Vector3(x, 0.17, 0.0), Vector3(x, 0.74, -0.9), Vector3(x, 0.76, -1.42), Vector3(x, 0.19, -2.45)], 0.014)
	flush(boom)
	for sx: float in [-1.0, 1.0]:
		text(boom, "MEKATRON", 44, Vector3(sx * 0.156, 0.27, -1.95), Basis(Vector3.UP, sx * PI / 2) * Basis(Vector3.BACK, sx * -0.41), Color(0.08, 0.08, 0.08))
	stick = Node3D.new()
	add_child(stick)
	prism("sari", soft_poly([Vector2(-0.44, 0.1), Vector2(-0.36, 0.25), Vector2(0.12, 0.27), Vector2(1.6, 0.09), Vector2(1.67, 0.0), Vector2(1.6, -0.09), Vector2(0.05, -0.17), Vector2(-0.2, -0.08)], 0.06, 5), -0.125, 0.125, 0.02)
	prism("sari", soft_poly([Vector2(0.02, 0.24), Vector2(0.34, 0.22), Vector2(0.24, 0.38), Vector2(0.12, 0.38)], 0.04), -0.08, 0.08, 0.01)
	for f: Vector2 in [Vector2(0, 0), Vector2(-0.36, 0.17), Vector2(0.18, 0.32), Vector2(1.3, 0), Vector2(L2, 0)]:
		tube("celik", Vector3(-0.17, f.y, -f.x), Vector3(0.17, f.y, -f.x), 0.045)
	flush(stick)
	_bucket()
	# silindirler: [gövde yarıçapı, mil yarıçapı, gövde boyu]; bag: kepçe bağlantı kolları
	mud_y = Vector2(1, 0)
	var defs := {"bomL": [0.075, 0.04, 0.72], "bomR": [0.075, 0.04, 0.72], "sap": [0.075, 0.042, 0.85], "kova": [0.062, 0.035, 0.72], "baga": [], "bagb": []}
	for k: String in defs:
		var a := Node3D.new()
		var b := Node3D.new()
		add_child(a)
		add_child(b)
		var r: Array = defs[k]
		if r:
			tube("koyu", Vector3.ZERO, Vector3(0, 0, -r[2]), r[0], r[0], 18)
			tube("celik", Vector3(0, 0, -r[2] + 0.02), Vector3(0, 0, -r[2] - 0.04), r[0] * 1.12, r[0] * 1.12, 18)
			flush(a)
			tube("krom", Vector3.ZERO, Vector3(0, 0, -r[2] - 0.02), r[1], r[1], 16)
			tube("celik", Vector3(-0.05, 0, 0), Vector3(0.05, 0, 0), r[0])
			flush(b)
		else:
			for x: float in [-0.135, 0.135]:
				box("koyu", Vector3(x, 0, -0.17), Vector3(0.04, 0.09, 0.42), 0.01, 0.04)
			flush(a)
		rods[k] = [a, b]


func _bucket() -> void:
	bucket = Node3D.new()
	add_child(bucket)
	mud_y = Vector2(-0.75, 0.12)
	var shell := [Vector2(-0.13, -0.34), Vector2(-0.12, -0.08), Vector2(-0.02, 0.1), Vector2(0.3, 0.15), Vector2(0.58, 0.07), Vector2(0.76, -0.12), Vector2(0.81, -0.36), Vector2(0.74, -0.64)]
	var bz := Curve2D.new()
	for i in shell.size():
		var a: Vector2 = shell[maxi(i - 1, 0)]
		var b: Vector2 = shell[mini(i + 1, shell.size() - 1)]
		bz.add_point(shell[i], (a - b) / 6.0, (b - a) / 6.0)
	var curve := PackedVector2Array()
	for i in 21:
		curve.append(bz.sample_baked(bz.get_baked_length() * i / 20.0))
	var skin := curve.duplicate()
	for i in 21:
		var k := 20 - i
		var d := (curve[mini(k + 1, 20)] - curve[maxi(k - 1, 0)]).normalized()
		skin.append(curve[k] + Vector2(d.y, -d.x) * 0.04)
	prism("koyu", skin, -0.46, 0.46, 0.008)
	for x: float in [-0.48, 0.44]:
		prism("koyu", curve, x, x + 0.04, 0.008)
	for x: float in [-0.16, 0.1]:
		prism("koyu", soft_poly([Vector2(-0.12, -0.05), Vector2(0.34, 0.12), Vector2(0.2, 0.3), Vector2(0.06, 0.33), Vector2(-0.08, 0.1)], 0.05), x, x + 0.06, 0.01)
	tube("celik", Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0), 0.05)
	tube("celik", Vector3(-0.2, 0.25, -0.12), Vector3(0.2, 0.25, -0.12), 0.04)
	prism("celik", soft_poly([Vector2(0.76, -0.5), Vector2(0.81, -0.5), Vector2(0.76, -0.68), Vector2(0.71, -0.68)], 0.01), -0.49, 0.49, 0.005)
	for i in 5:
		prism("celik", PackedVector2Array([Vector2(0.70, -0.6), Vector2(0.80, -0.6), Vector2(0.745, -0.84), Vector2(0.715, -0.84)]), -0.46 + i * 0.205, -0.36 + i * 0.205, 0.008)
	flush(bucket)
	var sm := SphereMesh.new()
	sm.radial_segments = 20
	sm.rings = 12
	load_dirt = MeshInstance3D.new()
	load_dirt.mesh = sm
	load_dirt.material_override = mat_of("toprak")
	load_dirt.position = Vector3(0, -0.36, -0.34)
	bucket.add_child(load_dirt)


# --- hareket ---

func v3(p: Vector2, x := ARM_X) -> Vector3:
	return Vector3(x, p.y, -p.x)


func aim(k: String, a: Vector2, b: Vector2, x := ARM_X) -> void:
	var ang := (b - a).angle()
	rods[k][0].transform = Transform3D(Basis(Vector3.RIGHT, ang), v3(a, x))
	rods[k][1].transform = Transform3D(Basis(Vector3.RIGHT, ang + PI), v3(b, x))


## pin: kepçe pimi (ileri, yukarı); ang: kepçenin açısı.
func pose(pin: Vector2, ang: float) -> void:
	var d := pin - PIVOT
	var dist := clampf(d.length(), 1.35, (L1 + L2) * 0.985)
	d = d.normalized() * dist
	pin = PIVOT + d
	var a1 := d.angle() + acos(clampf((L1 * L1 + dist * dist - L2 * L2) / (2.0 * L1 * dist), -1.0, 1.0))
	var elbow := PIVOT + Vector2.from_angle(a1) * L1
	var a2 := (pin - elbow).angle()
	boom.transform = Transform3D(Basis(Vector3.RIGHT, a1), v3(PIVOT))
	stick.transform = Transform3D(Basis(Vector3.RIGHT, a2), v3(elbow))
	bucket.transform = Transform3D(Basis(Vector3.RIGHT, ang), v3(pin))
	var on_boom := func(p: Vector2) -> Vector2: return PIVOT + p.rotated(a1)
	var on_stick := func(p: Vector2) -> Vector2: return elbow + p.rotated(a2)
	aim("bomL", Vector2(1.12, 1.08), on_boom.call(Vector2(1.18, 0.47)), ARM_X - 0.235)
	aim("bomR", Vector2(1.12, 1.08), on_boom.call(Vector2(1.18, 0.47)), ARM_X + 0.235)
	aim("sap", on_boom.call(Vector2(1.17, 0.8)), on_stick.call(Vector2(-0.36, 0.17)))
	# kepçe bağlantısı: iki kolun kesiştiği nokta
	var root: Vector2 = on_stick.call(Vector2(1.3, 0))
	var lug := pin + Vector2(0.12, 0.25).rotated(ang)
	var c := lug - root
	var h := sqrt(maxf(0.36 * 0.36 - c.length_squared() * 0.25, 0.0))
	var side := Vector2(-c.y, c.x).normalized()
	if side.dot(Vector2(0, 1).rotated(a2)) < 0.0 and c.length() > 0.12:
		side = -side
	var k := root + c * 0.5 + side * h
	aim("kova", on_stick.call(Vector2(0.18, 0.32)), k)
	aim("baga", root, k)
	aim("bagb", k, lug)


func setup(e: Excavator, k: Node) -> void:
	ex = e
	kit = k
	ex.get_node("Body").hide()
	ex.get_node("Arm").hide()
	ex.get_node("Dirt").hide()
	name = "Gercek"
	ex.add_child(self)
	undercarriage()
	upper()
	arm()
	last = ex.global_transform
	smoke = CPUParticles3D.new()
	smoke.position = Vector3(0.88, 2.36, 0.84)
	smoke.mesh = kit.puffs[0].mesh
	smoke.amount = 22
	smoke.lifetime = 1.6
	smoke.direction = Vector3(0, 1, 0.4)
	smoke.spread = 9.0
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.2
	smoke.gravity = Vector3(0.3, 0.35, 0)
	smoke.scale_amount_min = 0.25
	smoke.scale_amount_max = 0.5
	smoke.scale_amount_curve = kit.puffs[0].scale_amount_curve
	var g := Gradient.new()
	g.set_color(0, Color(0.25, 0.3, 0.4, 0.4))
	g.set_color(1, Color(0.5, 0.6, 0.8, 0.0))
	smoke.color_ramp = g
	smoke.emitting = false
	add_child(smoke)
	spill = kit.clods[0].duplicate()
	spill.amount = 60
	spill.direction = Vector3.DOWN
	spill.initial_velocity_min = 0.2
	spill.initial_velocity_max = 0.9
	spill.lifetime = 0.9
	spill.explosiveness = 0.5
	add_child(spill)
	animate(0.0)


func animate(p: float) -> void:
	var i := 0
	while i < KEYS.size() - 2 and p > KEYS[i + 1][0]:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var t := smoothstep(a[0], b[0], p)
	var spot := ex.to_global(Vector3(0, 0, -3.3))
	var ground := clampf(kit.height(spot.x, spot.z) - ex.global_position.y, -2.2, 0.3)
	var deep := smoothstep(0.08, 0.34, p) * (1.0 - smoothstep(0.56, 0.76, p))
	pose(Vector2(lerpf(a[1], b[1], t), lerpf(a[2], b[2], t) + ground * deep), lerpf(a[3], b[3], t))
	var full := smoothstep(0.42, 0.6, p) * (1.0 - smoothstep(0.87, 0.92, p))
	load_dirt.visible = full > 0.02
	load_dirt.scale = Vector3(0.88, 0.5, 0.74) * maxf(full, 0.02)
	if p > 0.875 and p < 0.95 and not spilled:
		spilled = true
		spill.global_position = bucket.to_global(Vector3(0, -0.5, -0.4))
		spill.restart()
	if p < 0.5:
		spilled = false


func _process(delta: float) -> void:
	if ex == null:
		return
	animate(ex._scoop_elapsed / ex.settings.scoop_time if ex.is_scooping() else 0.0)
	var on := ex.driver != null or ex.is_scooping()
	smoke.emitting = on
	shake += delta
	house.position.y = sin(shake * 70.0) * 0.0018 if on else 0.0


## Paletler fizik adımında döner; ara kareleri motor kendisi yumuşatır.
func _physics_process(_delta: float) -> void:
	if ex == null:
		return
	var now := ex.global_transform
	var fwd := (now.origin - last.origin).dot(-now.basis.z)
	var yaw := wrapf(now.basis.get_euler().y - last.basis.get_euler().y, -PI, PI)
	last = now
	if absf(fwd) + absf(yaw) > 0.00005 and absf(fwd) < 1.0:
		roll[0] += fwd - yaw * 0.93
		roll[1] += fwd + yaw * 0.93
		place_track(0)
		place_track(1)
