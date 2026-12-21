# Mağaza paneli: solda ürünler, sağda işletmenin durumu. E ya da Esc ile kapanır.
class_name ShopPanel
extends Control

@export var row_scene: PackedScene

var _shop: Shop

@onready var _list: VBoxContainer = $Window/Body/Columns/List
@onready var _title: Label = $Window/Body/Header/Title
@onready var _money: Label = $Window/Body/Header/Money
@onready var _close: Button = $Window/Body/Header/Close
@onready var _hint: Label = $Window/Body/Hint
@onready var _info: VBoxContainer = $Window/Body/Columns/Side/Info
@onready var _buy_sound: AudioStreamPlayer = $BuySound
@onready var _denied_sound: AudioStreamPlayer = $DeniedSound


func _ready() -> void:
	hide()
	_close.pressed.connect(close)
	EventBus.shop_requested.connect(open)
	EventBus.money_changed.connect(func(_amount: int) -> void: if visible: _fill())


func open() -> void:
	_shop = get_tree().get_first_node_in_group("shop") as Shop
	GameState.ui_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_fill()


func close() -> void:
	hide()
	GameState.ui_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("interact") or event.is_action_pressed("release_mouse")):
		get_viewport().set_input_as_handled()
		close()


func _fill() -> void:
	_title.text = tr("SHOP_TITLE")
	_hint.text = tr("SHOP_HINT")
	_money.text = "$%d" % GameState.money
	_fill_info()
	for child: Node in _list.get_children():
		child.queue_free()
	for item: ShopItem in _shop.offered_items():
		var row: ShopRow = row_scene.instantiate() as ShopRow
		_list.add_child(row)
		row.show_item(item, _shop.can_buy(item), _shop.level_of(item))
		row.buy_pressed.connect(_on_buy.bind(item))


func _fill_info() -> void:
	var workers: int = GameState.owned_count(&"worker")
	_info.get_node("SideTitle").text = tr("SHOP_SIDE_TITLE")
	_info.get_node("WorkersName").text = tr("SHOP_SIDE_WORKERS")
	_info.get_node("Workers").text = "x%d" % workers
	_info.get_node("WagesName").text = tr("SHOP_SIDE_WAGES")
	_info.get_node("Wages").text = "$%d" % (workers * GameState.ECONOMY.worker_wage)
	_info.get_node("DepotName").text = tr("SHOP_SIDE_DEPOT")
	_info.get_node("Depot").text = str(GameState.depot_ore)
	_info.get_node("ExcavatorName").text = tr("ITEM_EXCAVATOR")
	_info.get_node("Excavator").text = tr("SHOP_HAVE" if GameState.owned_count(&"excavator") > 0 else "SHOP_NONE")


func _on_buy(item: ShopItem) -> void:
	if _shop.buy(item):
		_buy_sound.play()
		_fill()
	else:
		_denied_sound.play()
