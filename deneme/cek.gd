extends Node
func shot(n: String) -> void:
	for i in 25: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://deneme/cikti/%s.png" % n)
	await olc(n, null)
## 3 saniye boyunca kare sürelerini ölçer; p verilirse oyuncu kendi çevresinde döner.
func olc(n: String, p: Node3D) -> void:
	for i in 10: await get_tree().process_frame
	var xs: Array[float] = []; var a := Time.get_ticks_usec(); var start := a
	while a - start < 3000000:
		if p: p.rotation.y = TAU * (a - start) / 3.0e6; p.reset_physics_interpolation()
		await get_tree().process_frame
		var b := Time.get_ticks_usec(); xs.append((b - a) / 1000.0); a = b
	var total := 0.0
	for x in xs: total += x
	xs.sort()
	print("OLCUM %-10s ortalama %.0f fps  en yavas %%1: %.0f fps  ucgen %.1fM" % [n, 1000.0 * xs.size() / total, 1000.0 / xs[int(xs.size() * 0.99)], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
func _ready() -> void:
	var ar := OS.get_cmdline_user_args(); var agir := "agir" in ar; var real := agir or "gercekci" in ar; var tag := "agir" if agir else ("sonra" if real else "once")
	DirAccess.make_dir_recursive_absolute("res://deneme/cikti")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	seed(3)
	var main: Node = load("res://scenes/world/main.tscn").instantiate(); add_child(main)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; TranslationServer.set_locale("tr"); EventBus.cart_changed.emit(0)
	main.get_node("Hud/Root/Message").hide()
	GameState.day_time = 130.0
	var p: Player = main.get_node("Player"); var t: DigTerrain = main.get_node("Terrain"); var h: Node3D = p.get_node("Head"); p.set_process_unhandled_input(false); p.set_process_input(false); main.get_node("Hud").set_process_unhandled_input(false)
	for y in range(78, 96):
		for x in range(40, 62):
			var d := Vector2(x + 0.5 - 50.5, (y + 0.5 - 87.5) * 1.1).length() + (hash(Vector2i(x, y)) % 100) * 0.008 - 0.4
			var steps := clampi(roundi(10.0 * (1.0 - pow(d / 5.6, 2.0))), 0, 8)
			for i in steps: t.dig(Vector2i(x, y))
	var ex: Node3D = load("res://scenes/machines/excavator.tscn").instantiate(); main.add_child(ex); ex.name = "Excavator"
	ex.global_position = Vector3(-7.6, 0, 36.0); ex.rotation.y = deg_to_rad(-100); ex.reset_physics_interpolation()
	var w: Node3D = load("res://scenes/world/worker.tscn").instantiate(); w.name = "Worker"; w.process_mode = Node.PROCESS_MODE_DISABLED
	w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; main.add_child(w)
	w.global_position = t.cell_top(Vector2i(52, 84)); w.rotation.y = 0.6
	var eye := Vector3(1.6, 0.02, 44.8)
	if real:
		var g: Node = load("res://deneme/gercekci_v1.gd" if agir else "res://deneme/gercekci.gd").new(); add_child(g); await g.build(main, eye)
	await get_tree().create_timer(1.6).timeout
	p.global_position = eye; p.rotation.y = 0.16; h.rotation.x = -0.52; p.reset_physics_interpolation()
	await shot("1_" + tag)
	p.global_position = Vector3(5.2, 0.02, 45.6); p.rotation.y = 0.82; h.rotation.x = -0.2; p.reset_physics_interpolation()
	await shot("2_" + tag)
	await olc("donerek_" + tag, p)
	get_tree().quit()
