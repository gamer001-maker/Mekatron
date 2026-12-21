# Tuşlar ve mağaza gerçek oyunda çalışıyor mu: sol tık ve F kazar, sağ tık kazmaz, mağaza açılır, kapatma düğmesi kapatır, çanta ve para doğru yazar.
extends Node
var bad := 0
func ok(n: String, v: bool, i: Variant = "") -> void:
	print("OK   " if v else "FAIL ", n, "  ", i)
	if not v: bad += 1
func click(b: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = down; Input.parse_input_event(e)
func _ready() -> void:
	TranslationServer.set_locale("tr"); GameState.money = 0
	var main: Node = load("res://deneme/kayitsiz.gd").sahne(); add_child(main)
	var hud: Hud = main.get_node("Hud"); var p: Player = main.get_node("Player"); var panel: ShopPanel = hud.get_node("Root/ShopPanel")
	for i in 20: await get_tree().physics_frame
	p.global_position = Vector3(0, 0.05, 44); p.rotation.y = 0; p.get_node("Head").rotation.x = -0.8
	for i in 20: await get_tree().physics_frame
	for b: MouseButton in [MOUSE_BUTTON_LEFT]:
		var n0 := GameState.dig_count; click(b, true)
		for i in 4: await get_tree().process_frame
		Input.action_press("dig") if not Input.is_action_pressed("dig") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and InputMap.event_is_action(_ev(b), "dig") else null
		for i in 130: await get_tree().physics_frame
		click(b, false); Input.action_release("dig"); await get_tree().process_frame
		ok("%s tik kazar" % ("sol" if b == 1 else "sag"), GameState.dig_count >= n0 + 2 and InputMap.event_is_action(_ev(b), "dig"), GameState.dig_count - n0)
	ok("sag tik kazmaz", not InputMap.event_is_action(_ev(MOUSE_BUTTON_RIGHT), "dig"))
	var f := InputEventKey.new(); f.physical_keycode = KEY_F; f.pressed = true; var n1 := GameState.dig_count; Input.parse_input_event(f)
	for i in 130: await get_tree().physics_frame
	f = f.duplicate(); f.pressed = false; Input.parse_input_event(f); await get_tree().process_frame; await get_tree().process_frame
	ok("F basili tutunca kazar, birakinca durur", GameState.dig_count >= n1 + 2 and not Input.is_action_pressed("dig"), GameState.dig_count - n1)
	GameState.hand_ore = 2; ok("canta yazisi", hud._bag.get_node("Row/Text/Line/Count").text == "2 / 3")
	ok("Q ipucu parlak", hud._keys.get_node("Drop").modulate.a == 1.0); GameState.hand_ore = 0; ok("el bosken Q soluk", hud._keys.get_node("Drop").modulate.a < 1.0)
	EventBus.shop_requested.emit(); ok("magaza acildi", panel.visible and GameState.ui_open)
	var r: ShopRow = shovel(panel); r._buy.pressed.emit(); ok("para yokken alinmaz", GameState.owned_count(&"shovel_speed_1") == 0 and panel._denied_sound.playing)
	GameState.money = 40; await get_tree().process_frame; r = shovel(panel); r._buy.pressed.emit(); await get_tree().process_frame
	ok("kurek Sv.2", GameState.money == 30 and shovel(panel)._level.text == "Sv.2" and hud._tool.get_node("Row/Name").text.ends_with("Sv.2"), hud._tool.get_node("Row/Speed").text)
	shovel(panel)._buy.pressed.emit(); await get_tree().process_frame; ok("kurek Sv.3, satis bitti", GameState.money == 5 and shovel(panel)._buy.disabled and shovel(panel)._level.text == "Sv.3")
	panel._close.pressed.emit(); ok("X kapatir", not panel.visible and not GameState.ui_open)
	for i in 60: await get_tree().process_frame
	ok("para yazisi", hud._money.text == "5", hud._money.text); print("BITTI hata=", bad); get_tree().quit()
func _ev(b: MouseButton) -> InputEvent:
	var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = true; return e
func shovel(panel: ShopPanel) -> ShopRow:
	for r: ShopRow in panel._list.get_children():
		if r._name.text == "Kürek" and not r.is_queued_for_deletion(): return r
	return null
