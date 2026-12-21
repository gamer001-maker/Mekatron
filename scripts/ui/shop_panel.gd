# Mağaza paneli: ürünleri listeler, fiyatı yetmeyeni soluk gösterir. E ya da Esc ile kapanır.
class_name ShopPanel
extends Control

@export var row_scene: PackedScene

var _shop: Shop

@onready var _list: VBoxContainer = $Window/Margin/Body/List
@onready var _title: Label = $Window/Margin/Body/Title
@onready var _hint: Label = $Window/Margin/Body/Hint
@onready var _buy_sound: AudioStreamPlayer = $BuySound
@onready var _denied_sound: AudioStreamPlayer = $DeniedSound


func _ready() -> void:
	hide()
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
	for child: Node in _list.get_children():
		child.queue_free()
	for item: ShopItem in _shop.visible_items():
		var row: ShopRow = row_scene.instantiate() as ShopRow
		_list.add_child(row)
		row.show_item(item, _shop.can_buy(item))
		row.buy_pressed.connect(_on_buy.bind(item))


func _on_buy(item: ShopItem) -> void:
	if _shop.buy(item):
		_buy_sound.play()
		_fill()
	else:
		_denied_sound.play()
