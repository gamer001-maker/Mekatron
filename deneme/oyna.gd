# Gerçekçi denemeyi oynanabilir açar. "test" verilirse kendi kendine kazar ve ölçer.
extends "res://deneme/cek.gd"
func _ready() -> void:
	var test := "test" in OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/world/main.tscn").instantiate(); var kayit: SaveSystem = main.get_node("SaveSystem"); kayit.path = "user://deneme_kaydi.json"
	# Denemenin kaydı ayrı dosyada durur, asıl oyunun kaydına dokunmaz. Kayıt yoksa 500 $ ile başlar.
	var yeni := test or not SaveSystem.has_save(kayit.path)
	if test: kayit.free()
	add_child(main)
	if yeni: GameState.money = 500; GameState.day_time = 130.0
	EventBus.money_changed.emit(GameState.money); TranslationServer.set_locale("tr")
	var g: Node = load("res://deneme/canli.gd").new(); g.set("eski_zemin", "eskizemin" in OS.get_cmdline_user_args()); add_child(g); await g.build(main, Vector3.ZERO); g.go(main)
	if not test: return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p: Player = main.get_node("Player"); var t: DigTerrain = main.get_node("Terrain"); p.set_process_unhandled_input(false)
	p.global_position = Vector3(1.6, 0.02, 44.8); p.rotation.y = 0.16; p.get_node("Head").rotation.x = -0.6; p.reset_physics_interpolation()
	await olc("kazisiz", null)
	var before: float = GameState.dig_count; Input.action_press("dig"); await get_tree().create_timer(2.5).timeout; Input.action_release("dig")
	print("oyuncu darbe: ", GameState.dig_count - before)
	var shop: Shop = main.get_node("Shop")
	for i in 5: shop.buy(load("res://data/shop/worker.tres"))
	shop.buy(load("res://data/shop/excavator.tres")); await get_tree().create_timer(0.5).timeout
	var ex: Excavator = main.get_node("ExcavatorDealer").get_child(0); ex.global_position = Vector3(-7.6, 0, 37.0); ex.rotation.y = deg_to_rad(-100); ex.reset_physics_interpolation()
	digging(t, p, ex); await olc("yogun_kazi", null); await olc("yogun_kazi2", null)
	await snap("oyun_1")
	p.global_position = t.cell_top(Vector2i(50, 87)) + Vector3.UP * 0.05; p.rotation.y = 0.9; p.get_node("Head").rotation.x = -0.15; p.reset_physics_interpolation()
	await get_tree().create_timer(0.6).timeout; await snap("oyun_2")
	print("isci=", get_tree().get_nodes_in_group("workers").size(), " darbe=", GameState.dig_count); get_tree().quit()
func digging(t: DigTerrain, p: Player, ex: Excavator) -> void:
	for k in 420:
		var a := randf() * TAU; var r := 4.6 * sqrt(randf()); var c := Vector2i(50 + roundi(cos(a) * r), 87 + roundi(sin(a) * r * 0.9))
		if t.depth_of(c) < 2.1 * (1.0 - pow(r / 5.2, 2.0)): t.dig(c, p)
		if k % 60 == 0: ex.start_scoop()
		if k % 3 == 0: await get_tree().create_timer(0.04).timeout
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://deneme/cikti/%s.png" % n)
