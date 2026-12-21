# Eski ve yeni ekskavatörü aynı açılardan çeker. "eski" verilirse eski model.
extends "res://deneme/oyna.gd"


func _ready() -> void:
	var old := "eski" in OS.get_cmdline_user_args()
	var tag := "eski" if old else "yeni"
	seed(5)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main: Node = load("res://scenes/world/main.tscn").instantiate()
	add_child(main)
	GameState.day_time = 130.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g: Node = load("res://deneme/canli.gd").new()
	g.eski_kazici = old
	add_child(g)
	await g.build(main, Vector3.ZERO)
	g.go(main)
	main.get_node("Hud").hide()
	var p: Player = main.get_node("Player")
	p.set_process_unhandled_input(false)
	p.global_position = Vector3(20, 0.02, 45)
	var t: DigTerrain = main.get_node("Terrain")
	var ex: Excavator = main.get_node("ExcavatorDealer").deliver()
	ex.global_position = Vector3(0, 0, 38)
	ex.rotation.y = 0.0
	ex.reset_physics_interpolation()
	for y in range(81, 88):
		for x in range(46, 54):
			for i in clampi(roundi(4.0 - Vector2(x - 49.6, (y - 84.2) * 1.1).length() * 1.1), 0, 4):
				t.dig(Vector2i(x, y))
	var c := Camera3D.new()
	c.fov = 50
	add_child(c)
	c.current = true
	await get_tree().create_timer(1.2).timeout
	var views := [["a", Vector3(5.2, 2.3, 32.6), Vector3(0, 1.1, 36.7), 0.0], ["b", Vector3(-4.6, 1.75, 34.2), Vector3(0.1, 1.15, 37.0), 0.42], ["c", Vector3(4.6, 2.6, 42.2), Vector3(0, 1.2, 37.2), 0.8]]
	for f: Array in views:
		c.global_position = f[1]
		c.look_at(f[2])
		if f[3] > 0.0:
			ex.start_scoop()
			await get_tree().create_timer(6.0 * f[3]).timeout
			ex.set_physics_process(false)
		for i in 4:
			await get_tree().process_frame
		await snap("kazici_%s_%s" % [f[0], tag])
		ex.set_physics_process(true)
		ex._scoop_elapsed = -1.0
	c.current = false
	ex.interact(p)
	await get_tree().create_timer(0.4).timeout
	await snap("kazici_d_" + tag)
	await olc("kazici_" + tag, null)
	get_tree().quit()
