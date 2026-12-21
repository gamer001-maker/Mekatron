# Sesler doğru anda çalıyor mu, toplu kazmada ses patlıyor mu (0 dB) diye ölçer.
extends "res://deneme/oyna.gd"
var seen: Dictionary = {}
func watch(root: Node, sec: float) -> float:
	var peak := -200.0; var end := Time.get_ticks_msec() + int(sec * 1000)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		peak = maxf(peak, maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0)))
		for n in root.find_children("*", "", true, false):
			if (n is AudioStreamPlayer or n is AudioStreamPlayer3D) and n.playing:
				var k: String = String(n.name) + ":" + String(n.stream.resource_path.get_file()); seen[k] = int(seen.get(k, 0)) + 1
	return peak
func report(n: String, peak: float) -> void:
	print("%s tepe=%.1f dB  %s" % [n, peak, ", ".join(seen.keys())]); seen.clear()
func _ready() -> void:
	GameState.money = 2000; var main: Node = load("res://scenes/world/main.tscn").instantiate(); add_child(main); GameState.day_time = 130.0
	var g: Node = load("res://deneme/canli.gd").new(); add_child(g); await g.build(main, Vector3.ZERO); await g.go(main)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p: Player = main.get_node("Player"); var t: DigTerrain = main.get_node("Terrain"); p.set_process_unhandled_input(false)
	p.global_position = Vector3(0, 0.05, 48); p.rotation.y = 0; p.get_node("Head").rotation.x = -0.7; await get_tree().create_timer(0.5).timeout; seen.clear()
	Input.action_press("move_forward"); report("cimende yurume", await watch(main, 2.0)); Input.action_release("move_forward")
	Input.action_press("dig"); report("kurek", await watch(main, 3.0)); Input.action_release("dig")
	for y in range(80, 92): for x in range(44, 56): t.dig(Vector2i(x, y)); t.dig(Vector2i(x, y))
	await get_tree().create_timer(2.0).timeout; p.global_position = Vector3(0, 0.0, 40.5); await get_tree().create_timer(0.5).timeout; seen.clear()
	Input.action_press("move_forward"); report("toprakta yurume", await watch(main, 1.5)); Input.action_release("move_forward")
	var shop: Shop = main.get_node("Shop")
	for i in 5: shop.buy(load("res://data/shop/worker.tres"))
	shop.buy(load("res://data/shop/excavator.tres")); await get_tree().create_timer(0.5).timeout
	report("5 isci", await watch(main, 14.0))
	var ex: Excavator = main.get_node("ExcavatorDealer").get_child(0); ex.global_position = Vector3(-7.6, 0, 37.0); ex.rotation.y = deg_to_rad(-100); ex.reset_physics_interpolation()
	ex.interact(p); await get_tree().create_timer(0.5).timeout; seen.clear(); report("motor", await watch(main, 1.5))
	Input.action_press("move_forward"); report("surus", await watch(main, 2.0)); Input.action_release("move_forward")
	for i in 4: ex.start_scoop(); report("kepce+isci", await watch(main, 2.5))
	print("BITTI"); get_tree().quit()
