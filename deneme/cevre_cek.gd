# Çevreyi dört yönden ve kapıdan çeker, oyuncu bakışından hız ölçer. "eski": çevresiz hali.
extends "res://deneme/oyna.gd"
func _ready() -> void:
	var old := "eski" in OS.get_cmdline_user_args(); var tag := "eski" if old else "yeni"; seed(5)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main: Node = load("res://scenes/world/main.tscn").instantiate(); add_child(main); GameState.day_time = 170.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g: Node = load("res://deneme/canli.gd").new(); g.eski_cevre = old; add_child(g); var a0 := Time.get_ticks_msec()
	await g.build(main, Vector3.ZERO); await g.go(main); print("kurulum ms=", Time.get_ticks_msec() - a0)
	main.get_node("Hud").hide(); var p: Player = main.get_node("Player"); p.set_process_unhandled_input(false); p.global_position = Vector3(-30, 0.05, 58)
	var c := Camera3D.new(); c.fov = 72; add_child(c); c.current = true
	for f: Array in [["kuzey", Vector3(0, 1.7, 56), Vector3(0, 1.9, 30), 170.0], ["yol", Vector3(1.0, 1.9, 48.5), Vector3(4.6, 1.3, 58), 170.0], ["kapi", Vector3(4.2, 1.7, 65), Vector3(0.6, 1.3, 75), 300.0], ["kus", Vector3(-10, 16, 40), Vector3(10, 0, 72), 300.0], ["cit", Vector3(60, 1.7, 40), Vector3(76, 1.0, 34), 300.0], ["aksam", Vector3(-12, 1.7, 56), Vector3(14, 2.6, 40), 560.0]]:
		GameState.day_time = f[3]; c.global_position = f[1]; c.look_at(f[2]); await get_tree().create_timer(0.7).timeout; await snap("cevre_%s_%s" % [f[0], tag])
	(p.get_node("Head/Camera") as Camera3D).current = true; GameState.day_time = 300.0; p.global_position = Vector3(0, 0.05, 56); p.reset_physics_interpolation()
	await olc("cevre_" + tag, p); get_tree().quit()
