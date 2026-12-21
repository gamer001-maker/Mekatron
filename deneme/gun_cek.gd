# Günün beş saatini aynı yerden çeker, hız ölçer, gün değişimini dener. "eski": saate bağlı olmayan ışık.
extends "res://deneme/oyna.gd"
func _ready() -> void:
	var old := "eski" in OS.get_cmdline_user_args(); var tag := "eski" if old else "yeni"; seed(5)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); GameState.money = 1000
	var main: Node = load("res://scenes/world/main.tscn").instantiate(); add_child(main); GameState.day_time = 300.0; TranslationServer.set_locale("tr")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g: Node = load("res://deneme/canli.gd").new(); g.eski_gun = old; add_child(g)
	await g.build(main, Vector3.ZERO); await g.go(main)
	main.get_node("Hud").hide(); var shop: Shop = main.get_node("Shop"); var t: DigTerrain = main.get_node("Terrain")
	var p: Player = main.get_node("Player"); p.set_process_unhandled_input(false); p.global_position = Vector3(-30, 0.05, 58)
	for y in range(80, 92):
		for x in range(43, 58):
			for i in clampi(roundi(7.0 - Vector2(x - 50, (y - 86) * 1.2).length() * 1.1), 0, 6): t.dig(Vector2i(x, y))
	for i in 3: shop.buy(load("res://data/shop/worker.tres"))
	shop.buy(load("res://data/shop/excavator.tres")); await get_tree().create_timer(0.3).timeout
	var ex: Excavator = main.get_node("ExcavatorDealer").get_child(0); ex.global_position = Vector3(-6.5, 0, 33.0); ex.rotation.y = deg_to_rad(-120); ex.reset_physics_interpolation()
	var c := Camera3D.new(); c.fov = 72; add_child(c); c.current = true
	for f: Array in [["sabah", 8.0, 0], ["kusluk", 70.0, 0], ["oglen", 300.0, 0], ["ikindi", 500.0, 1], ["aksam", 575.0, 1]]:
		GameState.day_time = f[1]
		c.global_position = Vector3(4.5, 1.9, 45) if f[2] == 0 else Vector3(-4.5, 1.9, 45); c.look_at(Vector3(-5, 1.4, 34) if f[2] == 0 else Vector3(6, 1.4, 34))
		await get_tree().create_timer(1.2).timeout; await snap("gun_%s_%s" % [f[0], tag])
	c.global_position = Vector3(1.5, 1.7, 55.5); c.look_at(Vector3(8, 1.4, 53.5)); GameState.day_time = 585.0
	await get_tree().create_timer(0.8).timeout; await snap("gun_dukkan_" + tag)
	GameState.day_time = 300.0; await olc("gun_" + tag, null)
	var day := GameState.day; GameState.day_time = 598.5; await get_tree().create_timer(2.5).timeout
	print("gun ", day, " -> ", GameState.day, " saat %.1f isik %.2f" % [GameState.day_time, (main.get_node("Sun") as DirectionalLight3D).light_energy])
	await snap("gun_gece_" + tag); get_tree().quit()
