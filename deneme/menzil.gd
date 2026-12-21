extends Node
func _ready() -> void:
	var main: Node = load("res://scenes/world/main.tscn").instantiate(); add_child(main)
	var p: Player = main.get_node("Player"); var t: DigTerrain = main.get_node("Terrain"); p.set_process_unhandled_input(false)
	for i in 90: await get_tree().physics_frame
	for want: float in [2.5, 5.5, 7.5, 8.5]:
		p.global_position = Vector3(0.5, 0.02, 41.0); p.rotation.y = 0.0; p.get_node("Head").rotation.x = -atan2(1.55, want); p.reset_physics_interpolation()
		var c := t.cell_at(Vector3(0.5, 0, 41.0 - want)); var d0 := t.depth_of(c)
		for i in 20: await get_tree().physics_frame
		Input.action_press("dig")
		for i in 40: await get_tree().physics_frame
		Input.action_release("dig")
		for i in 50: await get_tree().physics_frame
		print("%.1f m: hedef=%s beklenen=%s  %s" % [want, p.target, c, "kazildi" if t.depth_of(c) > d0 else "yetismedi"])
	get_tree().quit()
