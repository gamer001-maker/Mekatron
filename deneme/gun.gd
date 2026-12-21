# DENEME: ışığı, gökyüzünü ve pusu oyunun saatine bağlar. Günün uzunluğu ve güneşin yolu oyunda olduğu gibi kalır.
# G'ye basılı tutunca zaman hızlı akar (yalnız denemede).
extends Node

## [günün oranı, güneş rengi, güneş gücü, gök rengi, bulut rengi, ufuk rengi, ufuk gücü, ortam ışığı, pus]
const KEYS := [
	[0.0, Color(1.0, 0.8, 0.63), 1.35, Color(0.84, 0.92, 0.98), Color(1.0, 0.92, 0.87), Color(1.0, 0.74, 0.5), 0.55, 0.6, 0.009],
	[0.09, Color(1.0, 0.87, 0.72), 1.65, Color(0.94, 0.96, 1.0), Color(1.0, 0.96, 0.92), Color(1.0, 0.84, 0.64), 0.3, 0.62, 0.0055],
	[0.25, Color(1.0, 0.92, 0.79), 1.9, Color(1, 1, 1), Color(1, 1, 1), Color(1.0, 0.92, 0.8), 0.05, 0.66, 0.0022],
	[0.5, Color(1.0, 0.95, 0.87), 2.05, Color(1, 1, 1), Color(1.02, 1.02, 1.02), Color(1.0, 0.95, 0.85), 0.0, 0.7, 0.0015],
	[0.74, Color(1.0, 0.91, 0.75), 1.95, Color(1, 1, 1), Color(1.02, 0.99, 0.95), Color(1.0, 0.86, 0.65), 0.08, 0.66, 0.002],
	[0.89, Color(1.0, 0.8, 0.58), 1.8, Color(0.86, 0.93, 0.98), Color(1.04, 0.9, 0.78), Color(1.0, 0.7, 0.4), 0.38, 0.58, 0.003],
	[1.0, Color(1.0, 0.66, 0.42), 1.35, Color(0.6, 0.72, 0.84), Color(0.98, 0.78, 0.66), Color(1.0, 0.54, 0.25), 0.62, 0.48, 0.004]]
## Güneşin sabah ve akşam ufuktan yüksekliği (derece). Yalnız görüntüyü etkiler.
const LOW_SUN := 9.0
## Gün değişirken güneş batıdan doğuya atlar; bu kadar saniyelik karanlık atlamayı gizler.
const NIGHT := 7.0
const FAST := 45.0

var env: Environment
var sun: DirectionalLight3D
var sky: ShaderMaterial
var length := 600.0
var lamp: OmniLight3D
## 0: gündüz, 1: lamba yakılacak kadar loş
var dusk := 0.0
var _wait := 0.0


func setup(main: Node) -> void:
	env = main.get_node("WorldEnvironment").environment
	sun = main.get_node("Sun")
	length = main.get_node("DayCycle").economy.day_length
	sky = ShaderMaterial.new()
	sky.shader = load("res://deneme/gok.gdshader")
	sky.set_shader_parameter("pano", load("res://deneme/sky.hdr"))
	env.sky.sky_material = sky
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.volumetric_fog_sky_affect = 0.15
	env.fog_enabled = true
	env.fog_density = 0.0016
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.0
	lamp = OmniLight3D.new()
	lamp.position = Vector3(0, 2.2, 0.1)
	lamp.light_color = Color(1.0, 0.72, 0.4)
	lamp.omni_range = 6.0
	main.get_node("SellStall").add_child(lamp)
	process_priority = 50
	apply(0.0, true)


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_G) and not GameState.ui_open:
		GameState.day_time += delta * (FAST - 1.0)
	apply(delta, false)


func apply(delta: float, now: bool) -> void:
	var time: float = GameState.day_time
	var p := clampf(time / length, 0.0, 1.0)
	var i := 0
	while i < KEYS.size() - 2 and p > KEYS[i + 1][0]:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var u := smoothstep(a[0], b[0], p)
	# Oyunun ilk sabahı karanlıkla başlamaz.
	var dawn := 1.0 if GameState.day <= 1 else smoothstep(0.0, NIGHT, time)
	var light := minf(dawn, smoothstep(0.0, NIGHT, length - time))
	dusk = maxf(1.0 - light, maxf(smoothstep(0.86, 0.97, p), 1.0 - smoothstep(0.02, 0.07, p)))
	sun.rotation_degrees.x = -lerpf(LOW_SUN, 60.0, sin(p * PI))
	sun.light_color = a[1].lerp(b[1], u)
	sun.light_energy = lerpf(a[2], b[2], u) * light
	sun.light_angular_distance = 0.6
	env.ambient_light_energy = lerpf(a[7], b[7], u) * lerpf(0.65, 1.0, light)
	env.volumetric_fog_density = lerpf(a[8], b[8], u)
	env.volumetric_fog_albedo = Color(0.93, 0.9, 0.84).lerp(a[5].lerp(b[5], u), 0.35 * lerpf(a[6], b[6], u))
	env.fog_light_color = Color(0.66, 0.74, 0.84).lerp(a[5].lerp(b[5], u), 0.42 * lerpf(a[6], b[6], u))
	env.fog_light_energy = lerpf(0.12, lerpf(0.9, 0.6, smoothstep(0.7, 1.0, p)), light)
	lamp.light_energy = 2.2 * dusk
	for ex: Node in get_tree().get_nodes_in_group("excavators"):
		_headlights(ex as Node3D)
	# Gökyüzü değişince yansımalar da yeniden hesaplanır; her karede yapılmaz.
	_wait -= delta
	if _wait > 0.0 and not now:
		return
	_wait = 0.1
	sky.set_shader_parameter("sun_dir", sun.global_basis.z.normalized())
	sky.set_shader_parameter("sun_color", _v(sun.light_color))
	sky.set_shader_parameter("tint", _v(a[3].lerp(b[3], u)))
	sky.set_shader_parameter("cloud_tint", _v(a[4].lerp(b[4], u)))
	sky.set_shader_parameter("glow_color", _v(a[5].lerp(b[5], u)))
	sky.set_shader_parameter("glow", lerpf(a[6], b[6], u))
	sky.set_shader_parameter("dim", lerpf(0.2, 1.0, light))


func _headlights(ex: Node3D) -> void:
	if not ex.has_meta("farlar"):
		var made: Array[SpotLight3D] = []
		for x: float in [-0.55, 0.55]:
			var s := SpotLight3D.new()
			s.position = Vector3(x, 2.55, -1.0)
			s.rotation_degrees.x = -24.0
			s.spot_range = 16.0
			s.spot_angle = 34.0
			s.light_color = Color(1.0, 0.9, 0.72)
			ex.add_child(s)
			made.append(s)
		ex.set_meta("farlar", made)
	for s: SpotLight3D in ex.get_meta("farlar"):
		s.light_energy = 5.0 * dusk
		s.visible = dusk > 0.01


func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
