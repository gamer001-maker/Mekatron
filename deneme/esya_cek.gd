# Dükkân, pano, depo, araba ve eldeki küreği çeker; araba ile satışı ve depoyu dener. "eski": eski modeller.
extends "res://deneme/oyna.gd"
func _ready() -> void:
	var old := "eski" in OS.get_cmdline_user_args(); var tag := "eski" if old else "yeni"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main: Node = load("res://scenes/world/main.tscn").instantiate(); add_child(main); GameState.day_time = 130.0; TranslationServer.set_locale("tr")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g: Node = load("res://deneme/canli.gd").new(); g.eski_esya = old; add_child(g)
	await g.build(main, Vector3.ZERO); await g.go(main)
	main.get_node("Hud").hide()
	var p: Player = main.get_node("Player"); p.set_process_unhandled_input(false); p.global_position = Vector3(-30, 0.05, 58)
	GameState.depot_ore = 45; GameState.cart_ore = 7
	var c := Camera3D.new(); c.fov = 50; add_child(c); c.current = true
	await get_tree().create_timer(1.0).timeout
	for f: Array in [["tezgah", Vector3(2.6, 1.9, 54.6), Vector3(7.6, 1.45, 52.7)], ["pano", Vector3(6.1, 1.65, 57.7), Vector3(9, 1.45, 57.15)], ["depo", Vector3(6.4, 1.9, 60.0), Vector3(9, 0.5, 61.5)], ["araba", Vector3(-0.1, 1.15, 54.7), Vector3(-1.6, 0.4, 53.0)]]:
		c.global_position = f[1]; c.look_at(f[2]); await get_tree().create_timer(0.3).timeout; await snap("esya_%s_%s" % [f[0], tag])
	(p.get_node("Head/Camera") as Camera3D).current = true
	p.global_position = Vector3(1, 0.05, 55.5); p.rotation.y = -0.8; p.get_node("Head").rotation.x = -0.25; p.reset_physics_interpolation()
	await get_tree().create_timer(0.5).timeout; await snap("esya_elde_" + tag); await olc("esya_" + tag, null)
	# arabayı tut, satış alanına it
	var cart: Wheelbarrow = main.get_node("Wheelbarrow"); var money := GameState.money
	p.global_position = Vector3(0.5, 0.05, 52.8); p.rotation.y = -PI / 2; p.reset_physics_interpolation(); cart.global_position = Vector3(1.9, 0, 52.8); cart.rotation.y = -PI / 2; cart.reset_physics_interpolation()
	await get_tree().create_timer(0.2).timeout; p.hold_cart(cart); Input.action_press("move_forward")
	await get_tree().create_timer(0.35).timeout; await snap("esya_iterken_" + tag); await get_tree().create_timer(1.0).timeout; Input.action_release("move_forward")
	print("araba x=%.1f para %d -> %d arabada=%d" % [cart.global_position.x, money, GameState.money, GameState.cart_ore])
	money = GameState.money; main.get_node("Depot").interact(p); print("depo satis: %d -> %d depoda=%d" % [money, GameState.money, GameState.depot_ore])
	get_tree().quit()
