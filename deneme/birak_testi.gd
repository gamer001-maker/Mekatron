# E ile al, Q ile at: yerde, çukur kenarında, duvara karşı, araba tutarken. Tuş olayı gerçekten gönderilir.
extends "res://deneme/oyna.gd"
var bad := 0; var main: Node; var p: Player; var t: DigTerrain
func ok(n: String, v: bool, i: Variant = "") -> void:
	print("OK   " if v else "FAIL ", n, "  ", i)
	if not v: bad += 1
func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e); await get_tree().physics_frame; await get_tree().process_frame
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func ores() -> Array: return main.find_children("*", "OrePiece", true, false).filter(func(o: Node) -> bool: return not o.is_queued_for_deletion())
func put(x: float, z: float, yaw: float) -> void:
	p.velocity = Vector3.ZERO; p.global_position = Vector3(x, t.ground_height(Vector3(x, 0, z)) + 0.05, z); p.rotation.y = yaw; p.reset_physics_interpolation(); await wait(0.3)
func _ready() -> void:
	main = load("res://scenes/world/main.tscn").instantiate(); add_child(main); GameState.day_time = 130.0; TranslationServer.set_locale("tr")
	var g: Node = load("res://deneme/canli.gd").new(); add_child(g); await g.build(main, Vector3.ZERO); await g.go(main)
	p = main.get_node("Player"); t = main.get_node("Terrain"); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await put(0, 48, 0); var n0 := ores().size()
	await key(KEY_Q); ok("el bosken Q bir sey atmaz", ores().size() == n0 and GameState.hand_ore == 0)
	GameState.hand_ore = 3; await key(KEY_Q); ok("Q bir demir atar", GameState.hand_ore == 2 and ores().size() == n0 + 1, GameState.hand_ore)
	var o: OrePiece = ores()[-1]; var rang := false
	for i in 90: await get_tree().physics_frame; rang = rang or o._drop_sound.playing
	var d := Vector2(o.global_position.x - p.global_position.x, o.global_position.z - p.global_position.z)
	ok("one dustu, yerde duruyor", absf(d.length() - 1.6) < 0.2 and d.y < 0 and absf(o.global_position.y - 0.12) < 0.02, [d, o.global_position.y]); ok("yere degince ses", rang)
	p.get_node("Head").rotation.x = -atan2(1.43, 1.6); await wait(0.3); await snap("birak"); await key(KEY_E); await wait(0.1)
	ok("E ile geri alinir", GameState.hand_ore == 3 and ores().size() == n0, GameState.hand_ore)
	for i in 3: await key(KEY_Q)
	await wait(1.0); ok("ucu de atilir, el bos", GameState.hand_ore == 0 and ores().size() == n0 + 3 and not p._hand_ore.visible)
	var cart: Wheelbarrow = main.find_children("*", "Wheelbarrow", true, false)[0]; cart.global_position = p.global_position + Vector3(0, 0, -1.45); await get_tree().physics_frame; p.hold_cart(cart); await wait(0.2); GameState.hand_ore = 2; await key(KEY_Q); ok("araba tutarken atmaz", GameState.hand_ore == 2 and p.cart == cart, p.cart); p.release_cart()
	# derin cukurun kenarindan iceri
	for y in range(83, 86): for x in range(60, 63):
		for i in 8: t.dig(Vector2i(x, y), null, 6.0)
	await put(11.5, 37.2, 0); await key(KEY_Q); await wait(1.5); o = ores()[-1]; ok("cukurun icine duser", o.global_position.y < -1.8, o.global_position)
	# cukurun dibinden duvara
	await put(11.5, 33.4, 0); await key(KEY_Q); await wait(1.5); o = ores()[-1]; ok("duvarin dibinde kalir", o.global_position.y < -1.8, o.global_position)
	GameState.hand_ore = 1; cart.global_position = Vector3(-20, 0, 45); await put(-20, 47, 0); await key(KEY_Q); await wait(1.2); ok("arabanin icine dusmez", ores()[-1].global_position.z > 45.6, ores()[-1].global_position.z)
	# tezgaha karsi: icinden gecmez
	var stall: Node3D = main.find_children("*", "SellStall", true, false)[0]; var shape: CollisionShape3D = stall.find_children("*", "CollisionShape3D", false, false)[0]; var c := shape.global_position; var out := stall.global_basis.z.normalized()
	for s: float in [1.0, -1.0]:
		GameState.hand_ore = 1; var at := c + out * s * 1.3; await put(at.x, at.z, atan2(out.x * s, out.z * s)); await key(KEY_Q); await wait(1.2); o = ores()[-1]; ok("tezgahin icinden gecmez", (o.global_position - c).dot(out * s) > 0.45, (o.global_position - c).dot(out * s))
	# sinir: citin disina cikmaz
	GameState.hand_ore = 1; await put(74.0, 20.0, -PI / 2); await key(KEY_Q); await wait(1.2); ok("citin disina dusmez", ores()[-1].global_position.x < 74.6, ores()[-1].global_position.x)
	print("BITTI hata=", bad); get_tree().quit()
