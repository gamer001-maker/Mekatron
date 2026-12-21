# Yumuşak zeminde yürüme testi: görünen yüzeyle fark, yamaç çıkma, dik duvar, kurtarma, nişan. "eski": basamaklı zemin.
extends "res://deneme/oyna.gd"
var p: Player; var t: DigTerrain; var g: Node; var bad := 0
func ok(n: String, v: bool, i: Variant = "") -> void:
	print("OK   " if v else "FAIL ", n, "  ", i)
	if not v: bad += 1
func put(x: float, z: float, yaw: float) -> void:
	p.velocity = Vector3.ZERO; p.global_position = Vector3(x, g.zemin.height_at(x, z) + 0.05 if g.zemin else t.ground_height(Vector3(x, 0, z)) + 0.05, z); p.rotation.y = yaw; p.reset_physics_interpolation()
func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame
func pit(cx: int, cy: int, r: int, steps: int) -> void:
	for y in range(cy - r, cy + r + 1): for x in range(cx - r, cx + r + 1):
		for i in steps: t.dig(Vector2i(x, y), null, 6.0)
func _ready() -> void:
	var old := "eski" in OS.get_cmdline_user_args(); seed(9)
	var main: Node = load("res://scenes/world/main.tscn").instantiate(); add_child(main); GameState.day_time = 170.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	g = load("res://deneme/canli.gd").new(); g.eski_zemin = old; add_child(g); var a0 := Time.get_ticks_msec(); await g.build(main, Vector3.ZERO); await g.go(main); print("kurulum ms=", Time.get_ticks_msec() - a0)
	main.get_node("Hud").hide(); p = main.get_node("Player"); t = main.get_node("Terrain"); p.set_process_unhandled_input(false); p.set_process_input(false)
	# kademeli büyük çukur
	for y in range(78, 94): for x in range(42, 58):
		for i in clampi(roundi(8.0 - Vector2(x - 49.5, y - 85.5).length() * 1.05), 0, 8): t.dig(Vector2i(x, y))
	await get_tree().create_timer(2.0).timeout
	# baştan sona yürü: kamera ne kadar zıplıyor, ayak görünen yüzeyde mi
	put(0.0, 46.0, 0.0); await frames(20); Input.action_press("move_forward"); var jerk := 0.0; var gap := 0.0; var far := 0.0; var last := p.global_position.y; var lastd := 0.0; var deep := 0.0
	for i in 60 * 5:
		await get_tree().physics_frame
		var y := p.global_position.y; var d := y - last; jerk = maxf(jerk, absf(d - lastd)); lastd = d; last = y; deep = minf(deep, y)
		var e: float = y - g.height(p.global_position.x, p.global_position.z); gap = maxf(gap, absf(e)); far = p.global_position.z
	Input.action_release("move_forward")
	print("yuruyus: z=%.1f en derin %.2f, yuzeyden en cok fark %.2f, en buyuk sicrama %.3f m/adim" % [far, deep, gap, jerk])
	if not old:
		ok("cukuru bastan sona gecti", far < 26.5, far); ok("ayak gorunen yuzeyde", gap < 0.2, gap); ok("basamak sicramasi yok", jerk < 0.08, jerk)
		var worst := 0.0
		for i in 3000:
			var x := randf_range(-9, 9); var z := randf_range(26, 46); worst = maxf(worst, absf(g.zemin.height_at(x, z) - g.height(x, z)))
		ok("carpisma yuzeyi = gorunen yuzey", worst < 0.12, worst)
		# yerin altına inmez, tek hücrelik çukurlar: 0,75 m'den çıkılır, derinden T gerekir
		var res := PitRescue.new()
		for e: Array in [[3, 3], [4, 3], [8, 3], [24, 3]]:
			var cx: int = 12 + 9 * [3, 4, 8, 24].find(e[0]); var hits := 0; var esc := 0
			pit(cx, 30, 1, e[0]); await get_tree().create_timer(0.8).timeout
			for dir in 8:
				put(cx - 49.5, -19.5, dir * PI / 4); await frames(8); Input.action_press("move_forward"); await frames(100); Input.action_release("move_forward")
				if p.global_position.y > -0.12: esc += 1
				if p.global_position.y < g.zemin.height_at(p.global_position.x, p.global_position.z) - 0.15: hits += 1
			put(cx - 49.5, -19.5, 0); await frames(60); var stuck: bool = main.get_node("PitRescue").is_stuck()
			print("  %.2f m cukur: 8 yonden cikilan %d, yerin altinda %d, sikisti yazisi %s" % [e[0] * 0.25, esc, hits, stuck])
			if e[0] == 3: ok("0,75 m cukurdan yuruyerek cikilir", esc >= 6 and not stuck, esc)
			elif stuck: main.get_node("PitRescue").rescue(); await frames(40); ok("T ile cikinca yuzeyde", p.is_on_floor() and p.global_position.y > -0.3, p.global_position.y)
			if e[0] >= 8: ok("derin cukurdan cikilamaz, T yazisi cikar", esc == 0 and stuck, [esc, stuck])
		res.free()
	# nişan: baktığı hücreyi kazar
	put(0.0, 44.0, 0.0); p.get_node("Head").rotation.x = -0.75; await frames(20); var miss := 0
	for i in 12:
		p.rotation.y = -0.6 + i * 0.1; await frames(3)
		var hit: Dictionary = p._ray(Player.MASK_DIG); var want := Vector2i(floori(hit.position.x + 50), floori(hit.position.z + 50))
		if (p.target - want).length() > 1.5 or not p._has_target: miss += 1
	ok("nisan baktigi yerde", miss == 0, miss)
	var before := GameState.dig_count; Input.action_press("dig"); await frames(180); Input.action_release("dig"); ok("kazma calisiyor", GameState.dig_count >= before + 2, GameState.dig_count - before)
	if g.zemin: print("zemin guncelleme en uzun ms %.1f" % g.zemin.cost)
	put(-3.5, 40.0, -0.7); p.get_node("Head").rotation.x = -0.55; await get_tree().create_timer(0.5).timeout; await snap("kare_" + ("eski" if old else "yeni"))
	print("BITTI hata=", bad); get_tree().quit()
