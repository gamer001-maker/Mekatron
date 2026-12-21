# Kayıtla açılış: dolu bir oyunu kaydeder, gerçekçi sahneyi o kayıtla yeniden kurar ve her şey yerinde mi bakar.
extends Node
var bad := 0; const PATH := "user://kayit_cek.json"
func ok(n: String, v: bool, i: Variant = "") -> void:
	print("OK   " if v else "FAIL ", n, "  ", i)
	if not v: bad += 1
func clean() -> void:
	for e in ["", ".bak", ".old", ".tmp"]: if FileAccess.file_exists(PATH + e): DirAccess.remove_absolute(PATH + e)
func open() -> Node:
	var m: Node = load("res://scenes/world/main.tscn").instantiate(); m.get_node("SaveSystem").path = PATH; add_child(m); return m
func _ready() -> void:
	clean(); var m := open(); GameState.money = 1000; GameState.day_time = 170.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; var t: DigTerrain = m.get_node("Terrain"); var s: Shop = m.get_node("Shop")
	for y in range(82, 90): for x in range(44, 52):
		for i in 4: t.dig(Vector2i(x, y))
	for id in ["worker", "worker", "excavator", "bag_1"]: s.buy(load("res://data/shop/%s.tres" % id))
	GameState.depot_ore = 14; (m.get_node("Player") as Player).global_position = Vector3(-2.0, 0.05, 43.0)
	for i in 30: await get_tree().physics_frame
	m.get_node("SaveSystem").save_game(); m.free(); await get_tree().process_frame
	m = open(); var g: Node = load("res://deneme/canli.gd").new(); add_child(g); await g.build(m, Vector3.ZERO); await g.go(m); await get_tree().create_timer(1.0).timeout
	var p: Player = m.get_node("Player"); t = m.get_node("Terrain")
	ok("cukur yuklendi, zemin ayni", t.depth_of(Vector2i(48, 86)) == 1.0 and absf(g.zemin.height_at(-1.5, 36.5) - g.height(-1.5, 36.5)) < 0.12 and g.zemin.height_at(-1.5, 36.5) < -0.7, g.zemin.height_at(-1.5, 36.5))
	var ws: Array = m.get_node("WorkerCrew").workers(); ok("2 isci yeni modelle", ws.size() == 2 and ws.all(func(w: Worker) -> bool: return hidden(w)))
	var ex: Array = get_tree().get_nodes_in_group("excavators"); ok("ekskavator yeni modelle", ex.size() == 1 and hidden(ex[0])); ok("canta ve depo", GameState.hand_capacity == 5 and GameState.depot_ore >= 14)
	p.rotation.y = 0.0; p.get_node("Head").rotation.x = -0.35; await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://deneme/cikti/kayitli.png")
	g.free(); m.free(); clean(); print("BITTI hata=", bad); get_tree().quit()
## Eski gövdenin görünür bir parçası kalmadıysa yeni model giydirilmiştir.
func hidden(n: Node) -> bool:
	for v: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if v.is_visible_in_tree() and v.owner == n: return false
	return true
