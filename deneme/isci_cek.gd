# Eski ve yeni işçileri aynı duruşta çeker, sonra gerçek işçilerle hız ölçer. "eski" verilirse eski model.
extends "res://deneme/oyna.gd"


func _ready() -> void:
	var old := "eski" in OS.get_cmdline_user_args()
	var tag := "eski" if old else "yeni"
	seed(5)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameState.money = 1000
	var main: Node = load("res://scenes/world/main.tscn").instantiate()
	add_child(main)
	GameState.day_time = 130.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g: Node = load("res://deneme/canli.gd").new()
	g.eski_isci = old
	add_child(g)
	await g.build(main, Vector3.ZERO)
	g.go(main)
	main.get_node("Hud").hide()
	var p: Player = main.get_node("Player")
	p.set_process_unhandled_input(false)
	p.global_position = Vector3(3, 0.02, 43)
	var t: DigTerrain = main.get_node("Terrain")
	for y in range(82, 88):
		for x in range(46, 54):
			for i in clampi(roundi(4.6 - Vector2(x - 49.8, (y - 84.6) * 1.2).length() * 1.2), 0, 4):
				t.dig(Vector2i(x, y))
	var c := Camera3D.new()
	c.fov = 45
	add_child(c)
	c.current = true
	var crew: WorkerCrew = main.get_node("WorkerCrew")
	var all: Array[Worker] = []
	# [yer, yön, durum, kazma anı, yürüyüş anı, taşıdığı]
	var cast := [[Vector3(-0.4, 0, 36.6), 2.5, Worker.State.DIG, 0.47, 0.0, 0], [Vector3(1.4, 0, 37.0), -2.4, Worker.State.WALK, 0.0, 0.05, 2], [Vector3(-2.3, 0, 37.4), 2.9, Worker.State.STOPPED, 0.0, 0.0, 0]]
	for a: Array in cast:
		var k: Worker = load("res://scenes/world/worker.tscn").instantiate()
		k.economy = crew.economy
		k.crew = crew
		main.add_child(k)
		k.set_physics_process(false)
		k.global_position = Vector3(a[0].x, t.ground_height(a[0]), a[0].z)
		k.rotation.y = a[1]
		k.reset_physics_interpolation()
		k.state = a[2]
		k._timer = a[3] * k.economy.worker_dig_time
		k.carried = a[5]
		k.get_node("Body/Load").visible = a[5] > 0
		all.append(k)
	await get_tree().create_timer(1.3).timeout
	if not old:
		var m: Node = all[1].get_node("Gercek")
		m.set_process(false)
		m.phase = 0.05
		m.speed = 1.0
		for i in 30:
			m.animate_worker(all[1].global_position, 0.05)
	for f: Array in [["a", Vector3(-0.4, 1.55, 42.6), Vector3(-0.45, 0.72, 37)], ["b", Vector3(-1.75, 1.6, 39.5), Vector3(-2.2, 1.3, 37.4)], ["c", Vector3(1.6, 1.3, 40.1), Vector3(0.6, 0.75, 36.8)]]:
		c.global_position = f[1]
		c.look_at(f[2])
		await get_tree().create_timer(0.4).timeout
		await snap("isci_%s_%s" % [f[0], tag])
	for k in all:
		k.queue_free()
	var shop: Shop = main.get_node("Shop")
	var a0 := Time.get_ticks_usec()
	shop.buy(load("res://data/shop/worker.tres"))
	await get_tree().process_frame
	print("ilk isci alma suresi ms=", (Time.get_ticks_usec() - a0) / 1000.0)
	for i in 9:
		shop.buy(load("res://data/shop/worker.tres"))
	await get_tree().create_timer(9.0).timeout
	c.global_position = Vector3(3, 2.6, 45)
	c.look_at(Vector3(0, 0, 37))
	await olc("isci10_" + tag, null)
	await snap("isci_d_" + tag)
	print("isci=", get_tree().get_nodes_in_group("workers").size(), " kazi=", GameState.dig_count, " depo=", GameState.depot_ore)
	get_tree().quit()
