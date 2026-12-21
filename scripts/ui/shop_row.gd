# Mağaza panelinde bir ürün satırı: ad, açıklama, fiyat ve satın al düğmesi.
class_name ShopRow
extends PanelContainer

signal buy_pressed

@onready var _name: Label = $Margin/Row/Text/Name
@onready var _description: Label = $Margin/Row/Text/Description
@onready var _buy: Button = $Margin/Row/Buy


func _ready() -> void:
	_buy.pressed.connect(func() -> void: buy_pressed.emit())


func show_item(item: ShopItem, affordable: bool) -> void:
	_name.text = tr(item.name_key)
	_description.text = tr(item.description_key)
	if item.is_sold_out():
		_buy.text = tr("SHOP_OWNED")
		_buy.disabled = true
	else:
		_buy.text = "%s  $%d" % [tr("UI_BUY"), item.current_price()]
		# Para yetmese de basılabilir: panel "yetmiyor" sesini çalar.
		_buy.disabled = false
	modulate.a = 1.0 if affordable or item.is_sold_out() else 0.55
