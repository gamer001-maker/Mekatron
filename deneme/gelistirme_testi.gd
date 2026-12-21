# Çanta ve işçi geliştirmesi, maaşı ödenmeyen işçinin demiri, kayıt. "hiz N": N. seviyede kazanç ölçer.
extends Node
var bad := 0; var main: Node; var shop: Shop; var crew: WorkerCrew; var t: DigTerrain
func ok(n: String, v: bool, i: Variant = "") -> void:
	print("OK   " if v else "FAIL ", n, "  ", i)
	if not v: bad += 1
func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame
func buy(id: String) -> bool: return shop.buy(load("res://data/shop/%s.tres" % id))
func names() -> Array: return shop.offered_items().map(func(i: ShopItem) -> String: return String(i.id))
func begin(path := "") -> void:
	if path == "": main = load("res://deneme/kayitsiz.gd").sahne()
	else: main = load("res://scenes/world/main.tscn").instantiate(); main.get_node("SaveSystem").path = path
	add_child(main); shop = main.get_node("Shop"); crew = main.get_node("WorkerCrew"); t = main.get_node("Terrain"); await frames(10)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var k := a.find("hiz")
	if k >= 0: await speed(int(a[k + 1])); return
	await begin(); GameState.money = 1000
	print(names()); ok("isci yokken gelistirme gorunmez", not names().any(func(n: String) -> bool: return n.begins_with("worker_training")))
	ok("canta 3 -> 5 -> 8", GameState.hand_capacity == 3 and buy("bag_1") and GameState.hand_capacity == 5 and "bag_2" in names() and buy("bag_2") and GameState.hand_capacity == 8 and GameState.money == 945)
	GameState.hand_ore = 8; ok("cantaya 8 demir sigar", GameState.hand_ore == 8 and GameState.is_hand_full() and main.get_node("Hud")._bag.get_node("Row/Text/Line/Count").text == "8 / 8"); GameState.hand_ore = 0
	for i in 2: buy("worker")
	print(names()); ok("isci alininca gelistirme gelir", "worker_training_1" in names() and shop.level_of(load("res://data/shop/worker_training_1.tres")) == 1)
	ok("baslangicta 1 demir tasir", GameState.worker_capacity == 1 and is_equal_approx(GameState.worker_dig_time, 1.7))
	# maas gunu, para yok, birinin cantasinda demir var
	var ws := crew.workers(); await frames(60 * 6); ws[0].carried = 2; ws[1].carried = 0; ws[1].state = Worker.State.SEARCH
	GameState.worker_capacity = 5; GameState.money = 0; GameState.depot_ore = 0; GameState.hand_ore = 0
	EventBus.day_ended.emit(1, 0); ok("maas odenemedi", GameState.debt == 10 and ws[0].unpaid == 5)
	var digs := GameState.dig_count; var s := 0
	while GameState.depot_ore < 2 and s < 60: s += 1; await frames(60)
	ok("cantadaki demir depoya geldi", GameState.depot_ore >= 2 and ws[0].carried == 0, "%d sn" % s)
	ok("maassiz isciler kazmadi", GameState.dig_count == digs)
	await frames(60 * 5); ok("deponun yaninda bekliyor", ws[0].global_position.distance_to(crew.waiting_point(ws[0])) < 0.2 and ws[0].get_node("Alert").visible, ws[0].global_position)
	var at := ws[0].global_position; await frames(120); ok("beklerken kipirdamaz", at.distance_to(ws[0].global_position) < 0.01)
	# geç toplanan demir de depoya gider
	ws[0].carried = 1; var before := GameState.depot_ore; await frames(60 * 4); ok("sonradan gelen demir de depoya gider", GameState.depot_ore == before + 1)
	GameState.depot_ore = 10; GameState.sell_depot_all(); await frames(3); ok("satinca borc odendi", GameState.debt == 0 and ws[0].unpaid == 0)
	digs = GameState.dig_count; await frames(60 * 40); ok("isciler ise dondu", GameState.dig_count > digs, GameState.dig_count - digs)
	GameState.worker_capacity = 1; GameState.money = 500
	ok("gelistirme 1 -> 2 -> 3 -> 5", buy("worker_training_1") and GameState.worker_capacity == 2 and buy("worker_training_2") and buy("worker_training_3") and GameState.worker_capacity == 5 and is_equal_approx(GameState.worker_dig_time, 1.05) and GameState.money == 310, GameState.money)
	ok("son seviye satista degil", names().has("worker_training_3") and not shop.can_buy(load("res://data/shop/worker_training_3.tres")) and shop.level_of(load("res://data/shop/worker_training_3.tres")) == 4)
	main.queue_free(); await frames(3)
	# kayit: ayri dosyaya yaz, sifirla, geri yukle
	var path := "user://gelistirme_testi.json"
	for e in ["", ".bak", ".old", ".tmp"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	GameState.load_state({}); await begin(path); GameState.money = 1000; buy("bag_1"); buy("bag_2"); buy("worker"); buy("worker_training_1"); GameState.hand_ore = 7
	var pl: Player = main.get_node("Player"); pl._drop_ore(); await frames(90); var pieces := main.get_node("OreFinder").get_children().size()
	ok("kaydedildi", main.get_node("SaveSystem").save_game() and pieces == 1, pieces); main.queue_free(); await frames(3); GameState.load_state({}); ok("sifirlandi", GameState.hand_capacity == 3)
	await begin(path); ok("kayittan geldi", GameState.hand_capacity == 8 and GameState.hand_ore == 6 and GameState.worker_capacity == 2 and is_equal_approx(GameState.worker_dig_time, 1.45) and crew.workers().size() == 1 and main.get_node("OreFinder").get_children().size() == 1, [GameState.hand_ore, GameState.worker_capacity])
	main.free()
	for e in ["", ".bak", ".old", ".tmp"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	print("BITTI hata=", bad); get_tree().quit()
func speed(level: int) -> void:
	await begin(); GameState.money = 5000; seed(5)
	(main.get_node("Player") as Player).global_position = Vector3(-30, 0, 58)
	for y in range(84, 88): for x in range(48, 52): t.dig(Vector2i(x, y))
	for i in 3: buy("worker")
	for i in level - 1: buy("worker_training_%d" % (i + 1))
	await frames(60 * 60 * 10); var got := GameState.depot_ore
	print("seviye %d: 3 isci 10 dakikada %d demir, isci basina dakikada %.2f" % [level, got, got / 30.0]); get_tree().quit()
