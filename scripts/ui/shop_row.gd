# Mağaza panelinde bir ürün satırı: simge, ad, seviye, "şimdi > sonra" değeri ve fiyat düğmesi.
class_name ShopRow
extends PanelContainer

signal buy_pressed

const TOO_EXPENSIVE: Color = Color(0.62, 0.45, 0.42)

@onready var _icon: TextureRect = $Row/Badge/Icon
@onready var _name: Label = $Row/Text/Name
@onready var _description: Label = $Row/Text/Description
@onready var _level: Label = $Row/Level
@onready var _effect: Label = $Row/Effect
@onready var _buy: Button = $Row/Buy


func _ready() -> void:
	_buy.pressed.connect(func() -> void: buy_pressed.emit())


## level: serinin seviyesi (kürek gibi). 0 ise ürün seviyeli değildir, adedi yazılır.
func show_item(item: ShopItem, affordable: bool, level: int) -> void:
	var count: int = GameState.owned_count(item.id)
	var sold_out: bool = item.is_sold_out()
	_icon.texture = item.icon
	_name.text = tr(item.line_key if item.line_key else item.name_key)
	_description.text = tr(item.description_key)
	if level > 0:
		_level.text = UiText.level(level)
	else:
		_level.text = "%d / %d" % [count, item.max_count] if item.max_count > 0 else str(count)
	var now: String = str(count)
	var after: String = str(count + 1)
	if item.dig_time > 0.0:
		now = UiText.speed(GameState.dig_time)
		after = UiText.speed(item.dig_time)
	elif item.hand_capacity > 0:
		now = str(GameState.hand_capacity)
		after = str(item.hand_capacity)
	elif item.worker_capacity > 0:
		now = str(GameState.worker_capacity)
		after = str(item.worker_capacity)
	_effect.text = now if sold_out else "%s  >  %s" % [now, after]
	_buy.text = tr("SHOP_OWNED") if sold_out else "$%d" % item.current_price()
	# Para yetmese de basılabilir: panel "yetmiyor" sesini çalar.
	_buy.disabled = sold_out
	_buy.self_modulate = Color.WHITE if affordable or sold_out else TOO_EXPENSIVE
