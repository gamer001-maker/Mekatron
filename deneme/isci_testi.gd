extends Node
var main: Node; var t: DigTerrain; var crew: WorkerCrew; var shop: Shop; var fails := 0
func ok(n: String, v: bool, info: Variant = "") -> void:
	print("OK   " if v else "FAIL ", n, "  ", info)
	if not v: fails += 1
func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame
func reachable_exit(w: Worker) -> bool:
	if not t.grid.has_cell(w.current_cell()): return true
	var seen := {w.current_cell(): true}; var q: Array[Vector2i] = [w.current_cell()]; var h := 0
	while h < q.size():
		var c: Vector2i = q[h]; h += 1
		if crew.is_exit(c): return true
		for s: Vector2i in Worker.SIDES:
			var n := c + s
			if t.grid.has_cell(n) and not seen.has(n) and t.is_step(c, n): seen[n] = true; q.append(n)
	return false
func _ready() -> void:
	main = load("res://deneme/kayitsiz.gd").sahne(); add_child(main)
	t = main.get_node("Terrain"); crew = main.get_node("WorkerCrew"); shop = main.get_node("Shop")
	var p: Player = main.get_node("Player"); p.global_position = Vector3(-30, 0, 58)
	await frames(20)
	var worker_item: ShopItem = load("res://data/shop/worker.tres")
	# oyuncu once 30,60 civarinda kucuk bir cukur kazmis
	for y in range(59, 62): for x in range(29, 32): t.dig(Vector2i(x, y)); t.dig(Vector2i(x, y))
	var player_dug := {}
	for y in t.grid.size: for x in t.grid.size: if t.depth_of(Vector2i(x, y)) > 0: player_dug[Vector2i(x, y)] = true
	GameState.money = 100
	ok("isci 1 $20", shop.buy(worker_item) and GameState.money == 80)
	ok("isci 2 $25", shop.buy(worker_item) and GameState.money == 55)
	ok("isci 3 $30", shop.buy(worker_item) and GameState.money == 25)
	ok("3 isci sahnede", crew.workers().size() == 3)
	ok("calisma alani oyuncunun cukuru", (crew.work_anchor - Vector2i(30, 60)).length() <= 1.5, crew.work_anchor)
	GameState.money = 0
	var t0 := GameState.depot_ore; var minutes := 8.0; var stops := 0; var trapped := 0
	for i in int(minutes * 60):
		await frames(60)
		for w in crew.workers():
			if w.state == Worker.State.STOPPED: stops += 1
	var got := GameState.depot_ore - t0; var held := 0
	for w in crew.workers(): held += w.carried; if not reachable_exit(w): trapped += 1
	var rate := (got + held) / minutes / 3.0
	print("isci basina dakikada demir (depoya gelen + elde): %.2f  depoya gelen %d" % [rate, got])
	ok("isciler depoya demir getirdi", got > 10, got)
	ok("uzak alanda gelismemis isci hizi 0,7-3 arasi", rate > 0.7 and rate < 3.0, rate)
	ok("hic isci sikismadi", trapped == 0 and stops == 0, [trapped, stops])
	var deepest := 0.0; var dug := 0
	for y in t.grid.size: for x in t.grid.size:
		var d := t.depth_of(Vector2i(x, y)); deepest = maxf(deepest, d); if d > 0: dug += 1
	ok("2 m'yi asmadi", deepest <= 2.0, deepest); print("kazilan hucre ", dug, " en derin ", deepest)
	var lo := Vector2i(999, 999); var hi := Vector2i(-1, -1); var edge_dug := 0; var far := 0
	for y in t.grid.size: for x in t.grid.size:
		var c := Vector2i(x, y)
		if t.depth_of(c) > 0 and not player_dug.has(c):
			lo = Vector2i(mini(lo.x, x), mini(lo.y, y)); hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
			if y >= 96: edge_dug += 1
			if (c - crew.work_anchor).length() > 9.5: far += 1
	print("iscilerin kazdigi alan ", lo, " - ", hi)
	ok("dukkan kenarina kazmadi", edge_dug == 0, edge_dug)
	ok("cogu kazi calisma alaninda", far * 5 <= dug, [far, dug])
	ok("genis cukur (hendek degil)", hi.x - lo.x >= 6 and hi.y - lo.y >= 6, [lo, hi])
	var ws := crew.workers(); var cells := {}
	for w in ws: cells[w.target] = true
	ok("ayni hucreyi iki isci kazmiyor", cells.size() == ws.size() or ws.any(func(w: Worker) -> bool: return w.target.x < 0))
	# oyuncu yaninda kazmama
	var pc := Vector2i(54, 97); p.global_position = t.cell_top(pc) + Vector3.UP * 0.05
	var before := {}; for dx in range(-1, 2): for dy in range(-1, 2): before[pc + Vector2i(dx, dy)] = t.depth_of(pc + Vector2i(dx, dy))
	await frames(60 * 30)
	var touched := false; for c in before: if t.depth_of(c) != before[c] and c != pc: touched = true
	ok("oyuncunun yanindaki hucreleri kazmadi", not touched)
	p.global_position = Vector3(-30, 0, 58)
	# maas
	var digs0 := GameState.dig_count; var msg := []
	EventBus.wages_charged.connect(func(d: int, i: int, w: int, debt: int) -> void: msg.append([w, debt]))
	GameState.money = 8; GameState.day_time = GameState.ECONOMY.day_length - 0.02; await frames(5)
	var ws3 := crew.workers()
	ok("8$ ile 1 isci odendi, 2'si alacakli", msg.size() == 1 and msg[0][0] == 15 and GameState.debt == 10 and GameState.money == 3 and ws3[0].unpaid == 0 and ws3[1].unpaid == 5 and ws3[2].unpaid == 5, [msg, GameState.debt, GameState.money])
	var hud_debt: Label = main.get_node("Hud/Root/Stats/Debt")
	ok("yazi: 2 isci duruyor", hud_debt.visible and hud_debt.text.contains("2 "), hud_debt.text)
	await frames(60 * 45)
	ok("alacaklilarin cantasi bos", ws3[1].carried == 0 and ws3[2].carried == 0)
	ok("odenen isaretsiz, alacaklilar isaretli", not ws3[0].get_node("Alert").visible and ws3[1].get_node("Alert").visible and ws3[2].get_node("Alert").visible)
	var d1 := GameState.dig_count; var t1 := ws3[1].global_position; var walked := 0.0; var last := ws3[0].global_position
	for i in 15 * 6:
		await frames(10); walked += ws3[0].global_position.distance_to(last); last = ws3[0].global_position
	ok("odenen isci calismaya devam etti (kazdi ya da yurudu)", GameState.dig_count > d1 or walked > 3.0, [GameState.dig_count - d1, walked])
	ok("alacakli isci yerinden kipirdamadi", ws3[1].global_position.distance_to(t1) < 0.01 and ws3[2].unpaid == 5)
	GameState.money = 4; await frames(3)
	ok("4$ alacaga yetmez, para cepte kalir", GameState.debt == 10 and GameState.money == 4)
	GameState.depot_ore = 20; GameState.sell_depot_all(); await frames(3)
	ok("satistan iki alacak odendi", GameState.debt == 0 and GameState.money == 14 and not hud_debt.visible, [GameState.debt, GameState.money])
	digs0 = GameState.dig_count
	await frames(60 * 8)
	ok("hepsi isaretsiz", ws3.all(func(w: Worker) -> bool: return not w.get_node("Alert").visible))
	ok("isciler yeniden calisiyor", GameState.dig_count > digs0)
	# kazici basina koruma
	var f: OreFinder = main.get_node("OreFinder"); f.set_misses(p, 19); f.set_misses(ws[0], 3)
	ok("sayaclar ayri", f.misses_of(p) == 19 and f.misses_of(ws[0]) == 3)
	print("BITTI hata=", fails); get_tree().quit()
