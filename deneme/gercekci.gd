# DENEME: ana sahneyi gerçekçi görünüme çevirir. Oyun kurallarına dokunmaz.
extends Node
const T := "res://deneme/tex/"
const SUB := 6
var t: DigTerrain
var fn := FastNoiseLite.new(); var fn2 := FastNoiseLite.new()
var mat := ShaderMaterial.new()
var cards: Array[Mesh] = []
var x0 := 40; var x1 := 60; var z0 := 70; var z1 := 100

func soft(x: float, z: float) -> float:
	var gx := x + 50.0; var gz := z + 50.0
	gx += fn.get_noise_2d(x * 1.3, z * 1.3) * 0.45; gz += fn.get_noise_2d(x * 1.3 + 90.0, z * 1.3) * 0.45
	var c := Vector2i(floori(gx), floori(gz)); var s := 0.0; var ws := 0.0
	for j in range(-2, 3):
		for i in range(-2, 3):
			var dx := c.x + i + 0.5 - gx; var dz := c.y + j + 0.5 - gz
			var w := exp(-(dx * dx + dz * dz) / 0.5)
			s += w * t.depth_of(c + Vector2i(i, j)); ws += w
	return s / ws

func height(x: float, z: float) -> float:
	var d := soft(x, z)
	if d < 0.0005: return 0.0
	var k := minf(d, 1.0)
	var rim := smoothstep(0.0, 0.05, d) * (1.0 - smoothstep(0.08, 0.3, d)) * 0.07
	return -d + rim * (1.0 + fn.get_noise_2d(x * 3.0, z * 3.0)) + k * (fn.get_noise_2d(x * 2.0, z * 2.0) * 0.28 + fn2.get_noise_2d(x, z) * 0.10)

func terrain() -> void:
	for n in ["soil:excavated_soil_wall", "stony:brown_mud_rocks_01", "grass:leafy_grass"]:
		var p: PackedStringArray = n.split(":")
		mat.set_shader_parameter(p[0], load(T + p[1] + "_diff.jpg")); mat.set_shader_parameter(p[0] + "_n", load(T + p[1] + "_nor.jpg"))
	var nt := NoiseTexture2D.new(); nt.seamless = true; nt.noise = FastNoiseLite.new(); nt.noise.frequency = 0.012; await nt.changed
	mat.shader = load("res://deneme/toprak.gdshader"); mat.set_shader_parameter("noise", nt)
	for key: Vector2i in t._chunks:
		var mi: MeshInstance3D = t._chunks[key].get_child(0); mi.material_override = mat
		if key.x * 10 >= x0 and key.x * 10 < x1 and key.y * 10 >= z0: mi.visible = false
	var nx := (x1 - x0) * SUB + 1; var nz := (z1 - z0) * SUB + 1
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var idx := PackedInt32Array(); var hs := PackedFloat32Array()
	for j in nz:
		for i in nx:
			var x := x0 - 50.0 + float(i) / SUB; var z := z0 - 50.0 + float(j) / SUB
			var h := height(x, z); hs.append(h); v.append(Vector3(x, h, z))
	for j in nz:
		for i in nx:
			var l := hs[j * nx + maxi(i - 1, 0)]; var r := hs[j * nx + mini(i + 1, nx - 1)]
			var u := hs[maxi(j - 1, 0) * nx + i]; var d := hs[mini(j + 1, nz - 1) * nx + i]
			nn.append(Vector3(l - r, 2.0 / SUB, u - d).normalized())
			if i < nx - 1 and j < nz - 1:
				var a := j * nx + i; idx.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[0] = v; ar[1] = nn; ar[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var mi2 := MeshInstance3D.new(); mi2.mesh = m; mi2.material_override = mat; add_child(mi2)

func meshes(path: String) -> Dictionary:
	var out := {}; var s: Node = load(path).instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): out[str(m.name)] = m.mesh
	s.free(); return out

func scatter(mesh: Mesh, xs: Array[Transform3D], shadow := true, lod := 1.0) -> void:
	if xs.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = xs.size()
	for i in xs.size(): mm.set_instance_transform(i, xs[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm
	n.lod_bias = lod
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func tuft(blades: int, tall: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blades:
		var a := randf() * TAU; var dir := Vector3(cos(a), 0, sin(a)); var side := Vector3(-dir.z, 0, dir.x)
		var root := Vector3(randf_range(-0.13, 0.13), 0, randf_range(-0.13, 0.13)); var ht := tall * randf_range(0.55, 1.1)
		var bend := randf_range(0.15, 0.6) * ht; var wd := randf_range(0.004, 0.008); var tint := randf_range(0.75, 1.2)
		var dry := randf() < 0.12
		var pts: Array = []
		for q in 4:
			var f := q / 3.0; var c := root + Vector3.UP * ht * f * (1.0 - 0.2 * f) + dir * bend * f * f
			var ww := side * wd * (1.0 - f * f) ; var col := (Color(0.33, 0.29, 0.13) if dry else Color(0.13, 0.22, 0.045)) * tint * lerpf(0.45, 1.25, f); col.a = 1.0
			pts.append([c - ww, c + ww, col, (Vector3.UP + dir * 0.5 * f).normalized()])
		for q in 3:
			var l: Array = pts[q]; var u: Array = pts[q + 1]
			for v: Array in [[l[0], l], [l[1], l], [u[0], u], [l[1], l], [u[1], u], [u[0], u]]:
				st.set_color(v[1][2]); st.set_normal(v[1][3]); st.add_vertex(v[0])
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.75
	m.backlight_enabled = true; m.backlight = Color(0.12, 0.16, 0.03)
	st.set_material(m); return st.commit()

func plants(eye: Vector3) -> void:
	var near: Array[Mesh] = []; var far: Array[Mesh] = []; var b := {}
	for i in 5: near.append(tuft(16, 0.2)); far.append(tuft(8, 0.24))
	for i in 34000:
		var r := 38.0 * pow(randf(), 0.85); var a := randf() * TAU
		var x := eye.x + cos(a) * r; var z := eye.z + sin(a) * r
		if z < 49.9 and soft(x, z) > 0.01 + randf() * 0.05: continue
		if fn.get_noise_2d(x * 0.5, z * 0.5) < randf_range(-0.6, -0.25): continue
		var k: Mesh = near.pick_random() if r < 12.0 else far.pick_random()
		var key := [k, floori(x / 8.0), floori(z / 8.0)]
		if not b.has(key): b[key] = [] as Array[Transform3D]
		var sc := randf_range(0.6, 1.15) * (1.0 + 0.9 * fn.get_noise_2d(x * 0.4 + 50.0, z * 0.4)) * (1.0 if r < 12.0 else 1.5)
		b[key].append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * sc), Vector3(x, height(x, z) - 0.01, z)))
	for key: Array in b: scatter(key[0], b[key], key[0] in near)

func stones() -> void:
	var rm := meshes("res://deneme/model/namaqualand_stones_01/namaqualand_stones_01.gltf")
	for m: Mesh in rm.values():
		var box := m.get_aabb(); var size := box.get_longest_axis_size(); var xs: Array[Transform3D] = []
		for i in 9000:
			if xs.size() > 130: break
			var x := randf_range(-14, 14); var z := randf_range(24, 49)
			var d := soft(x, z)
			if d < 0.02 or (d < 0.25 and randf() < 0.6): continue
			var s := (0.03 + 0.30 * pow(randf(), 7.0)) / size
			var bs := Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)).scaled(Vector3.ONE * s)
			xs.append(Transform3D(bs, Vector3(x, height(x, z), z) - bs * box.get_center()))
		scatter(m, xs, true, 0.04)

func tex(m: StandardMaterial3D, name: String, scale: float, tint: Color, metal := 0.0) -> StandardMaterial3D:
	var o: StandardMaterial3D = m.duplicate()
	o.albedo_texture = load(T + name + "_diff.jpg"); o.albedo_color = tint
	o.normal_enabled = true; o.normal_texture = load(T + name.replace("paint", "rusty_metal_02") + "_nor.jpg")
	o.roughness_texture = load(T + name.replace("paint", "rusty_metal_02") + "_arm.jpg"); o.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	o.roughness = 1.0; o.metallic = metal; o.uv1_triplanar = true; o.uv1_scale = Vector3.ONE * scale
	return o

func ore(m: StandardMaterial3D) -> StandardMaterial3D:
	var o := tex(m, "excavated_soil_wall", 2.0, m.albedo_color.lerp(Color(0.36, 0.34, 0.33), 0.75 if m.albedo_color.h > 0.4 else 0.35), 0.45); o.albedo_texture = null; o.roughness = 0.75; o.normal_scale = 1.8
	return o

func props(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh.get_surface_count() == 0: continue
		var m: StandardMaterial3D = mi.get_active_material(0) as StandardMaterial3D
		if m == null or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: continue
		var c := m.albedo_color; var p := str(mi.get_path())
		if "Highlight" in p or "Trees" in p or "Worker" in p or "Deneme" in p or "Surroundings" in p: continue
		if "Shovel" in p:
			mi.material_override = tex(m, "rusty_metal_02", 2.2, Color(0.62, 0.62, 0.64), 0.75) if ("Blade" in p or "Tip" in p) else tex(m, "brown_planks_03", 1.4, Color(1.0, 0.72, 0.46))
		elif "xcavator" in p: mi.material_override = tex(m, "paint", 0.45, c.lightened(0.08), 0.1)
		elif c.h > 0.02 and c.h < 0.14 and c.s < 0.62: mi.material_override = tex(m, "brown_planks_03", 0.5, Color(1.0, 0.8, 0.58))
		elif "Ore" in p or "Rock" in p: mi.material_override = ore(m)
		else: mi.material_override = tex(m, "paint", 0.7, c, 0.1)

func trees(main: Node) -> void:
	var fm := meshes("res://deneme/model/fir_sapling_medium/fir_sapling_medium.gltf"); var ks := fm.keys(); var b := {}
	for tr: Node3D in main.get_node("Trees").get_children():
		for c in tr.get_children(): if c is MeshInstance3D: c.visible = false
		var k: String = ks.pick_random(); var s: float = randf_range(5.5, 8.5) / (fm[k] as Mesh).get_aabb().size.y
		if not b.has(k): b[k] = [] as Array[Transform3D]
		b[k].append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * s), tr.global_position))
	for k: String in b:
		var mesh: Mesh = fm[k]
		for i in mesh.get_surface_count():
			var tm: BaseMaterial3D = mesh.surface_get_material(i)
			if "twig" in tm.resource_name.to_lower(): tm.albedo_color = Color(0.75, 1.0, 0.55)
		var card := await bake(mesh); cards.append(card)
		for xf: Transform3D in b[k]:
			var near := MeshInstance3D.new(); near.mesh = mesh; near.transform = xf; near.lod_bias = 0.5
			near.visibility_range_end = 14.0; near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(near)
			var far := MeshInstance3D.new(); far.mesh = card; far.transform = xf
			far.visibility_range_begin = 14.0; add_child(far)

## Ağacın resmini bir kez çeker; uzaktaki ağaçlar bu resimle çizilir.
func bake(mesh: Mesh) -> Mesh:
	var box := mesh.get_aabb(); var wd := maxf(box.size.x, box.size.z) * 1.04; var ht := box.size.y * 1.02
	var vp := SubViewport.new(); vp.own_world_3d = true; vp.transparent_bg = true; vp.size = Vector2i(int(1024 * wd / ht), 1024)
	vp.msaa_3d = Viewport.MSAA_4X; vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var mi := MeshInstance3D.new(); mi.mesh = mesh; vp.add_child(mi)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = ht; cam.far = 50.0
	cam.position = Vector3(0, box.position.y + ht * 0.5, 20); vp.add_child(cam); add_child(vp); cam.current = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image(); vp.queue_free()
	img.convert(Image.FORMAT_RGBA8); img.fix_alpha_edges(); img.generate_mipmaps()
	var m := ShaderMaterial.new(); m.shader = load("res://deneme/uzak_agac.gdshader"); m.set_shader_parameter("tex", ImageTexture.create_from_image(img))
	var q := QuadMesh.new(); q.size = Vector2(wd, ht); q.center_offset = Vector3(0, box.position.y + ht * 0.5, 0); q.material = m
	return q

func light(main: Node) -> void:
	var e := Environment.new(); var sky := Sky.new(); var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://deneme/sky.hdr"); sky.sky_material = pm
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.background_energy_multiplier = 0.85
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.66
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 0.95
	e.ssao_enabled = true; e.ssao_radius = 1.4; e.ssao_intensity = 3.0; e.ssil_enabled = false
	e.sdfgi_enabled = false; e.sdfgi_use_occlusion = true; e.sdfgi_min_cell_size = 0.15; e.sdfgi_energy = 0.9
	e.glow_enabled = true; e.glow_intensity = 0.4; e.glow_bloom = 0.03
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = 0.0018; e.volumetric_fog_albedo = Color(0.93, 0.9, 0.84); e.volumetric_fog_length = 90.0
	e.adjustment_enabled = true; e.adjustment_contrast = 1.08; e.adjustment_saturation = 0.9
	main.get_node("WorldEnvironment").environment = e
	var sun: DirectionalLight3D = main.get_node("Sun"); sun.light_energy = 1.9; sun.light_color = Color(1.0, 0.91, 0.76); sun.light_angular_distance = 0.6
	sun.directional_shadow_max_distance = 40.0; sun.shadow_blur = 1.2

func build(main: Node, eye: Vector3) -> void:
	name = "Deneme"; t = main.get_node("Terrain"); seed(7)
	fn.frequency = 0.35; fn.fractal_octaves = 3; fn2.frequency = 1.6; fn2.fractal_octaves = 3
	await terrain()
	for m in main.get_node("Surroundings").get_children(): if m is MeshInstance3D: m.material_override = mat
	light(main); await trees(main); plants(eye); stones(); props(main)
