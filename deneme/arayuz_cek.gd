# Arayüzü oyunu açmadan, durağan bir resmin üstünde çeker. Fareye ve klavyeye dokunmaz.
extends Node
func shot(n: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://deneme/cikti/%s.png" % n)
func _ready() -> void:
	TranslationServer.set_locale("tr"); GameState.set_process(false); Engine.time_scale = 1.0
	var layer := CanvasLayer.new(); layer.layer = -1; add_child(layer); var back := TextureRect.new(); back.texture = ImageTexture.create_from_image(Image.load_from_file("res://deneme/cikti/arka.png")); back.set_anchors_preset(Control.PRESET_FULL_RECT); back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; layer.add_child(back)
	var shop := Shop.new()
	for f in ["shovel_speed_1", "shovel_speed_2", "bag_1", "bag_2", "worker", "worker_training_1", "worker_training_2", "worker_training_3", "excavator"]: shop.items.append(load("res://data/shop/%s.tres" % f))
	add_child(shop); GameState.money = 0
	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate(); add_child(hud); await shot("ui_bos")
	GameState.money = 52; GameState.hand_ore = 2; GameState.cart_ore = 7; GameState.depot_ore = 18; EventBus.prompt_changed.emit("PROMPT_TAKE"); await get_tree().create_timer(0.8).timeout; await shot("ui_ekran")
	EventBus.prompt_changed.emit(""); var panel: ShopPanel = hud.get_node("Root/ShopPanel"); panel.open(); await shot("ui_magaza")
	var rows := panel._list.get_children(); print("satir=", rows.size())
	for r: ShopRow in rows: print(r._name.text, " | ", r._level.text, " | ", r._effect.text, " | ", r._buy.text)
	rows[0]._buy.pressed.emit(); await get_tree().process_frame; panel._list.get_child(0)._buy.pressed.emit(); await get_tree().process_frame
	GameState.money = 500
	for i in 3: panel._on_buy(shop.items[4])
	panel._on_buy(shop.items[8]); await get_tree().process_frame; print("sonra para=", GameState.money, " darbe=", GameState.dig_time)
	for r: ShopRow in panel._list.get_children(): print(r._name.text, " | ", r._level.text, " | ", r._effect.text, " | ", r._buy.text)
	TranslationServer.set_locale("en"); panel._fill(); await shot("ui_magaza2")
	panel.hide(); EventBus.vehicle_changed.emit(true); await get_tree().create_timer(0.8).timeout; await shot("ui_surus"); print("BITTI"); get_tree().quit()
