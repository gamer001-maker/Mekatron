# DENEME: gerçekçi görünümün oynanabilir hali. Çukur ekran kartında, derinlik haritasından yumuşatılır;
# bir darbede yalnız haritadaki sayı değişir. Kazma kuralları ve çarpışma aynı kalır.
extends "res://deneme/gercekci.gd"
const N := 100
const FINE := 5
var shown := PackedFloat32Array(); var goal := PackedFloat32Array()
var moving := {}; var dimg: Image; var dtex: ImageTexture; var bimg: Image; var btex: ImageTexture
var live: ShaderMaterial; var fine: ArrayMesh; var active := {}
var player: Player; var cam: Camera3D; var kick := 0.0; var puffs: Array[CPUParticles3D] = []; var clods: Array[CPUParticles3D] = []; var pi := 0
var ore_mats := {}; var eski_kazici := false; var eski_isci := false; var eski_esya := false; var eski_gun := false; var eski_cevre := false; var eski_zemin := false; var zemin: Node3D; var gun: Node; var _bm: ImageTexture

func btex_mip() -> ImageTexture:
	if _bm == null:
		var im: Image = bimg.duplicate(); im.generate_mipmaps(); _bm = ImageTexture.create_from_image(im)
	return _bm

func share(m: ShaderMaterial) -> ShaderMaterial:
	m.set_shader_parameter("depth_map", dtex); m.set_shader_parameter("bump_map", btex); return m

func terrain() -> void:
	shown.resize(N * N); goal.resize(N * N)
	for y in N: for x in N: goal[y * N + x] = t.depth_of(Vector2i(x, y))
	shown = goal.duplicate()
	dimg = Image.create_from_data(N, N, false, Image.FORMAT_RF, shown.to_byte_array()); dtex = ImageTexture.create_from_image(dimg)
	bimg = Image.create(256, 256, false, Image.FORMAT_RGBA8); var layers: Array[Image] = []
	for i in 4:
		var f := FastNoiseLite.new(); f.seed = i + 3; f.fractal_octaves = 3; f.frequency = [0.028, 0.028, 0.03, 0.11][i]; layers.append(f.get_seamless_image(256, 256))
	for y in 256: for x in 256: bimg.set_pixel(x, y, Color(layers[0].get_pixel(x, y).r, layers[1].get_pixel(x, y).r, layers[2].get_pixel(x, y).r, layers[3].get_pixel(x, y).r))
	btex = ImageTexture.create_from_image(bimg)
	for n in ["soil:excavated_soil_wall", "stony:brown_mud_rocks_01", "grass:leafy_grass"]:
		var p: PackedStringArray = n.split(":")
		mat.set_shader_parameter(p[0], load(T + p[1] + "_diff.jpg")); mat.set_shader_parameter(p[0] + "_n", load(T + p[1] + "_nor.jpg"))
	mat.shader = load("res://deneme/toprak_canli.gdshader"); mat.set_shader_parameter("noise", btex); share(mat)
	live = mat.duplicate(); live.set_shader_parameter("live", true)
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var idx := PackedInt32Array(); var w := 10 * FINE + 1
	for j in w: for i in w: v.append(Vector3(float(i) / FINE, 0, float(j) / FINE)); nn.append(Vector3.UP)
	for j in w - 1: for i in w - 1:
		var a := j * w + i; idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[0] = v; ar[1] = nn; ar[Mesh.ARRAY_INDEX] = idx
	fine = ArrayMesh.new(); fine.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); fine.custom_aabb = AABB(Vector3(0, -7, 0), Vector3(10, 8, 10))
	for key: Vector2i in t._chunks: (t._chunks[key].get_child(0) as MeshInstance3D).material_override = mat
	for y in N: for x in N: if goal[y * N + x] > 0.0: wake(Vector2i(x, y))
	EventBus.cell_dug.connect(on_dug)

func wake(c: Vector2i) -> void:
	for dy in [-3, 3]: for dx in [-3, 3]:
		var key := Vector2i(c.x + dx, c.y + dy) / 10
		if active.has(key) or not t._chunks.has(key): continue
		active[key] = true; (t._chunks[key].get_child(0) as MeshInstance3D).visible = false
		var mi := MeshInstance3D.new(); mi.mesh = fine; mi.material_override = live
		mi.position = Vector3(key.x * 10 - 50, 0, key.y * 10 - 50); add_child(mi)

func on_dug(c: Vector2i, d: float, top: Vector3, who: Node) -> void:
	var i := c.y * N + c.x; goal[i] = d; moving[i] = true; wake(c)
	if cam and cam.global_position.distance_to(top) < 28.0:
		pi = (pi + 1) % puffs.size(); var at := Vector3(top.x, height(top.x, top.z) + 0.15, top.z)
		for e: CPUParticles3D in [puffs[pi], clods[pi]]: e.global_position = at; e.restart()
	if who == player: kick = 1.0

func bump(x: float, z: float, period: float) -> Color:
	var u := x / period * 256.0 - 0.5; var v := z / period * 256.0 - 0.5; var i := floori(u); var j := floori(v); var fu := u - i; var fv := v - j
	return bimg.get_pixel(i & 255, j & 255).lerp(bimg.get_pixel((i + 1) & 255, j & 255), fu).lerp(bimg.get_pixel(i & 255, (j + 1) & 255).lerp(bimg.get_pixel((i + 1) & 255, (j + 1) & 255), fu), fv)

func height(x: float, z: float) -> float:
	var b := bump(x, z, 16.0); var gx := x + 50.0 + (b.r - 0.5) * 0.6; var gz := z + 50.0 + (b.g - 0.5) * 0.6
	var cx := floori(gx); var cz := floori(gz); var s := 0.0; var ws := 0.0
	for j in range(cz - 2, cz + 3):
		for i in range(cx - 2, cx + 3):
			var dx := i + 0.5 - gx; var dz := j + 0.5 - gz; var w := exp(-(dx * dx + dz * dz) * 2.0); ws += w
			if i >= 0 and j >= 0 and i < N and j < N: s += w * shown[j * N + i]
	var d := s / ws
	if d < 0.0005: return 0.0
	var n := bump(x, z, 11.0)
	return -d + minf(d, 1.0) * ((n.b - 0.5) * 0.34 + (n.a - 0.5) * 0.12)

func plants(_eye: Vector3) -> void:
	var m := share(ShaderMaterial.new()); m.shader = load("res://deneme/ot.gdshader")
	var sets: Array = []
	for far in [false, true]:
		for v in 3:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = tuft(8 if far else 15, 0.33 if far else 0.21); mm.mesh.surface_set_material(0, m); mm.instance_count = 420 if far else 830
			for i in mm.instance_count: mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.65, 1.15)), Vector3(randf() * 8.0, 0, randf() * 8.0)))
			mm.custom_aabb = AABB(Vector3(0, -7, 0), Vector3(8, 8, 8)); sets.append(mm)
	for ty in range(-9, 9): for tx in range(-9, 9):
		for far in 2:
			var n := MultiMeshInstance3D.new(); n.multimesh = sets[far * 3 + randi() % 3]; n.position = Vector3(tx * 8, 0, ty * 8)
			n.visibility_range_end = 40.0 if far else 15.0
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)

func stones() -> void:
	var m := share(ShaderMaterial.new()); m.shader = load("res://deneme/tas.gdshader"); m.set_shader_parameter("tex", load(T + "brown_mud_rocks_01_diff.jpg"))
	var sets: Array = []
	for v in 4:
		var src := SphereMesh.new(); src.radial_segments = 9; src.rings = 5; src.radius = 0.5; src.height = 1.0
		var f := FastNoiseLite.new(); f.seed = v; f.frequency = 1.1; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
		for p in src.get_faces(): st.add_vertex(p * Vector3(1.0, 0.68, 0.85) * (1.0 + f.get_noise_3dv(p * 2.0) * 0.9))
		st.generate_normals(); st.set_material(m)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = st.commit(); mm.instance_count = 120
		for i in 120: mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(randf() * 0.5, randf() * TAU, randf() * 0.5)).scaled(Vector3.ONE * (0.05 + 0.32 * pow(randf(), 5.0))), Vector3(randf() * 10, 0, randf() * 10)))
		mm.custom_aabb = AABB(Vector3(0, -7, 0), Vector3(10, 8, 10)); sets.append(mm)
	for y in 10: for x in 10:
		for k in 2:
			var n := MultiMeshInstance3D.new(); n.multimesh = sets[(x + y * 3 + k * 2 + randi() % 2) % 4]; n.position = Vector3(x * 10 - 50, 0, y * 10 - 50); n.visibility_range_end = 45.0; add_child(n)

func dress(n: Node) -> void:
	if n is OrePiece:
		for c in n.get_children():
			if c is MeshInstance3D:
				var src: StandardMaterial3D = c.get_active_material(0)
				if not ore_mats.has(src): ore_mats[src] = ore(src)
				c.material_override = ore_mats[src]
			if c is MeshInstance3D or c is CollisionShape3D: c.set_meta("y0", c.position.y)
		n.add_to_group("deneme_demir")
	elif n is Worker:
		if not eski_isci: load("res://deneme/isci.gd").new().setup_worker(n, self)
	elif n is Excavator:
		if eski_kazici: props(n)
		else: load("res://deneme/kazici.gd").new().setup(n, self)

func go(main: Node) -> void:
	player = main.get_node("Player"); cam = player.get_node("Head/Camera"); process_priority = 100
	player.get_node("Dirt").hide()
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0.55)); g.set_color(1, Color(1, 1, 1, 0)); var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	var sm := StandardMaterial3D.new(); sm.albedo_texture = gt; sm.albedo_color = Color(0.5, 0.36, 0.24); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.vertex_color_use_as_albedo = true; sm.proximity_fade_enabled = true; sm.proximity_fade_distance = 0.3
	var q := QuadMesh.new(); q.size = Vector2.ONE * 0.7; q.material = sm
	var cm := StandardMaterial3D.new(); cm.albedo_color = Color(0.16, 0.09, 0.05); cm.roughness = 1.0; var bm := SphereMesh.new(); bm.radius = 0.014; bm.height = 0.022; bm.radial_segments = 5; bm.rings = 3; bm.material = cm
	var curve := Curve.new(); curve.add_point(Vector2(0, 0.4)); curve.add_point(Vector2(1, 1.6)); curve.max_value = 2.0
	var fade := Gradient.new(); fade.set_color(0, Color(1, 1, 1, 0.55)); fade.set_color(1, Color(1, 1, 1, 0))
	for i in 10:
		for dust in [true, false]:
			var e := CPUParticles3D.new(); e.one_shot = true; e.explosiveness = 0.95; e.emitting = false; e.direction = Vector3.UP; e.local_coords = false
			e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; e.emission_sphere_radius = 0.3; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if dust: e.mesh = q; e.amount = 9; e.lifetime = 1.5; e.spread = 70.0; e.initial_velocity_min = 0.3; e.initial_velocity_max = 0.9; e.gravity = Vector3(0.15, 0.1, 0); e.scale_amount_curve = curve; e.color_ramp = fade; puffs.append(e)
			else: e.mesh = bm; e.amount = 38; e.lifetime = 0.75; e.spread = 42.0; e.initial_velocity_min = 1.6; e.initial_velocity_max = 3.4; e.gravity = Vector3(0, -9.8, 0); e.scale_amount_min = 0.4; e.scale_amount_max = 1.7; clods.append(e)
			add_child(e)
	get_tree().node_added.connect(func(n: Node) -> void: if n is OrePiece or n is Excavator or n is Worker: dress.call_deferred(n))
	for n in main.find_children("*", "OrePiece", true, false): dress(n)
	if not eski_isci:
		for i in 2:
			var tmp: Worker = load("res://scenes/world/worker.tscn").instantiate(); tmp.process_mode = Node.PROCESS_MODE_DISABLED; add_child(tmp)
			await get_tree().process_frame
			tmp.free()
		set_meta("isci_no", 0)
	# Kayıttan gelen işçi ve ekskavatörler sahne kurulurken eklenmiştir.
	for kind in ["Worker", "Excavator"]:
		for n in main.find_children("*", kind, true, false): dress(n)
	if not eski_zemin: zemin = load("res://deneme/zemin.gd").new(); add_child(zemin); zemin.setup_ground(main, self)
	if not eski_cevre: var cv: Node3D = load("res://deneme/cevre.gd").new(); add_child(cv); cv.setup_land(main, self)
	if not eski_gun: gun = load("res://deneme/gun.gd").new(); add_child(gun); gun.setup(main)
	if not eski_esya:
		var e: Node3D = load("res://deneme/esya.gd").new(); add_child(e); e.setup_props(main, self)
	var hm: StandardMaterial3D = player.get_node("CellHighlight").material; hm.no_depth_test = true

func lift(at: Vector3) -> float:
	return height(at.x, at.z) - t.ground_height(at)

func _process(delta: float) -> void:
	if not moving.is_empty():
		for i: int in moving.keys():
			shown[i] = move_toward(shown[i], goal[i], delta * 1.8)
			if is_equal_approx(shown[i], goal[i]): shown[i] = goal[i]; moving.erase(i)
		dimg.set_data(N, N, false, Image.FORMAT_RF, shown.to_byte_array()); dtex.update(dimg)
	if player == null: return
	if player.visible:
		var head: Node3D = player.get_node("Head"); var near := clampf(1.0 - (player.global_position.y - t.ground_height(player.global_position)) / 0.5, 0.0, 1.0)
		if zemin == null: head.global_position.y += lift(head.global_position) * near
		var h: Node3D = player.get_node("CellHighlight")
		if h.visible and zemin == null: h.global_position.y = height(h.global_position.x, h.global_position.z) + 0.04
	kick = move_toward(kick, 0.0, delta * 5.0); cam.position = Vector3(0, -0.035, 0) * kick * kick; cam.rotation.z = sin(kick * 9.0) * 0.008 * kick
	if eski_isci:
		for w in get_tree().get_nodes_in_group("workers"): (w.get_node("Body") as Node3D).position.y += lift(w.global_position)
	var k := Engine.get_process_frames() % 6; var c := 0
	for o in get_tree().get_nodes_in_group("deneme_demir"):
		c += 1
		if c % 6 != k: continue
		var up := lift(o.global_position)
		for m in o.get_children(): if m.has_meta("y0"): m.position.y = m.get_meta("y0") + up
