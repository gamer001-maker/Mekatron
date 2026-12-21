# Mağazadan ekskavatör alıp biner, sürer, döner, kazar ve iner.
extends "res://deneme/oyna.gd"
func _ready() -> void:
	GameState.money = 500
	var main: Node = load("res://scenes/world/main.tscn").instantiate(); add_child(main)
	var g: Node = load("res://deneme/canli.gd").new(); add_child(g); await g.build(main, Vector3.ZERO); g.go(main)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; var p: Player = main.get_node("Player"); var shop: Shop = main.get_node("Shop")
	for it in shop.items: if it.id == &"excavator": shop.buy(it)
	await get_tree().create_timer(0.5).timeout
	var ex: Excavator = main.get_node("ExcavatorDealer").get_child(0); var m: Node = ex.get_node("Gercek"); print("para=", GameState.money, " yeni model=", m != null)
	ex.interact(p); var a := ex.global_position; var r0: Array = m.roll.duplicate()
	Input.action_press("move_forward"); await get_tree().create_timer(3.5).timeout; Input.action_release("move_forward"); await get_tree().create_timer(1.0).timeout
	print("yol=%.2f palet sol=%.2f sag=%.2f" % [a.distance_to(ex.global_position), m.roll[0] - r0[0], m.roll[1] - r0[1]]); r0 = m.roll.duplicate()
	Input.action_press("move_left"); await get_tree().create_timer(0.7).timeout; Input.action_release("move_left"); await get_tree().create_timer(0.3).timeout
	print("sola donus: palet sol=%.2f sag=%.2f" % [m.roll[0] - r0[0], m.roll[1] - r0[1]])
	var d := GameState.dig_count; Input.action_press("dig"); await get_tree().create_timer(3.5).timeout; await snap("surus_kazi"); Input.action_release("dig"); await get_tree().create_timer(3.0).timeout
	print("kazilan hucre=", GameState.dig_count - d); ex.exit(); await get_tree().create_timer(0.3).timeout; print("indi=", ex.driver == null and p.visible); get_tree().quit()
