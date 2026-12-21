# Ekran göstergesi: çanta, el arabası, kürek seviyesi, para, tuşlar, ipucu, mesaj ve test sayaçları (F3).
class_name Hud
extends CanvasLayer

const DIMMED: float = 0.45
const SHOVEL_ICON: Texture2D = preload("res://assets/textures/ui/shovel.png")
const EXCAVATOR_ICON: Texture2D = preload("res://assets/textures/ui/excavator.png")

var _shown_money: float = 0.0
var _prompt_key: String = ""
var _driving: bool = false
var _last_hand: int = 0
var _money_tween: Tween
var _message_tween: Tween

@onready var _money: Label = $Root/Money/Row/Amount
@onready var _bag: Control = $Root/Bag
@onready var _cart: Control = $Root/Cart
@onready var _tool: Control = $Root/Tool
@onready var _keys: Control = $Root/Keys
@onready var _day: Label = $Root/Stats/Day
@onready var _workers: Label = $Root/Stats/Workers
@onready var _debt: Label = $Root/Stats/Debt
@onready var _prompt: Label = $Root/Prompt
@onready var _message: Label = $Root/Message
@onready var _help: Label = $Root/Help
@onready var _debug: Label = $Root/Debug
@onready var _rescue: Label = $Root/Rescue
@onready var _found_sound: AudioStreamPlayer = $FoundSound
@onready var _pickup_sound: AudioStreamPlayer = $PickupSound
@onready var _day_end_sound: AudioStreamPlayer = $DayEndSound


func _ready() -> void:
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.hand_changed.connect(_on_hand_changed)
	EventBus.cart_changed.connect(func(_count: int) -> void: _refresh())
	EventBus.prompt_changed.connect(_on_prompt_changed)
	EventBus.message_requested.connect(func(key: String) -> void: _show_message(tr(key)))
	EventBus.ore_sold.connect(_on_ore_sold)
	EventBus.ore_found.connect(_on_ore_found)
	EventBus.day_ended.connect(func(_ended: int, _income: int) -> void: _day_end_sound.play())
	EventBus.wages_charged.connect(_on_wages_charged)
	EventBus.worker_hired.connect(func(_count: int) -> void: _refresh())
	EventBus.debt_changed.connect(func(_amount: int) -> void: _refresh())
	EventBus.item_bought.connect(func(_item: ShopItem) -> void: _refresh())
	EventBus.vehicle_changed.connect(_on_vehicle_changed)
	EventBus.stuck_changed.connect(func(stuck: bool) -> void: _rescue.visible = stuck)
	_rescue.visible = false
	_message.modulate.a = 0.0
	_shown_money = float(GameState.money)
	_last_hand = GameState.hand_ore
	_refresh()


func _process(_delta: float) -> void:
	_day.text = "%s %d  ·  %s" % [tr("UI_DAY"), GameState.day, _clock(GameState.day_time)]
	if _debug.visible:
		_debug.text = tr("DEBUG_STATS").format({
			"time": _clock(GameState.play_time),
			"digs": GameState.dig_count,
			"found": GameState.found_count,
			"sale": _clock(GameState.first_sale_time),
			"fps": int(Engine.get_frames_per_second()),
		})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_language"):
		TranslationServer.set_locale("en" if TranslationServer.get_locale().begins_with("tr") else "tr")
		_refresh()
	elif event.is_action_pressed("toggle_stats"):
		_debug.visible = not _debug.visible


func _clock(seconds: float) -> String:
	if seconds < 0.0:
		return "-"
	return "%d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]


func _refresh() -> void:
	var balance: Stage1Balance = GameState.BALANCE
	_set_shown_money(_shown_money)
	_show_load(_bag, "UI_BAG", GameState.hand_ore, GameState.hand_capacity)
	_show_load(_cart, "UI_CART", GameState.cart_ore, balance.cart_capacity)
	_show_tool()
	_show_keys()
	_prompt.text = tr(_prompt_key) if _prompt_key else ""
	_help.text = tr("UI_HELP_DRIVE" if _driving else "UI_HELP")
	_rescue.text = tr("PROMPT_RESCUE")
	var workers: int = GameState.owned_count(&"worker")
	_workers.visible = workers > 0
	_workers.text = tr("UI_WORKERS").format({"count": workers, "wage": workers * GameState.ECONOMY.worker_wage})
	_debt.visible = GameState.debt > 0
	_debt.text = tr("UI_DEBT").format({"debt": GameState.debt, "count": ceili(GameState.debt / float(GameState.ECONOMY.worker_wage))})


## Çanta ve araba kutusu: kaç demir var, kaç para eder.
func _show_load(box: Control, title_key: String, count: int, capacity: int) -> void:
	box.get_node("Row/Text/Title").text = tr(title_key)
	box.get_node("Row/Text/Line/Count").text = "%d / %d" % [count, capacity]
	box.get_node("Row/Text/Line/Value").text = "$%d" % (count * GameState.IRON.price) if count > 0 else ""
	var bar: ProgressBar = box.get_node("Row/Text/Bar")
	bar.max_value = capacity
	bar.value = count


func _show_tool() -> void:
	_tool.get_node("Row/Icon").texture = EXCAVATOR_ICON if _driving else SHOVEL_ICON
	var speed: Label = _tool.get_node("Row/Speed")
	speed.visible = not _driving
	speed.text = UiText.speed(GameState.dig_time)
	var tool_name: Label = _tool.get_node("Row/Name")
	if _driving:
		tool_name.text = tr("ITEM_EXCAVATOR")
	else:
		var level: int = 1 + GameState.owned_count(&"shovel_speed_1") + GameState.owned_count(&"shovel_speed_2")
		tool_name.text = "%s  %s" % [tr("TOOL_SHOVEL"), UiText.level(level)]


func _show_keys() -> void:
	var pushing: bool = _prompt_key == "PROMPT_RELEASE"
	_keys.get_node("Dig").text = tr("UI_KEY_SCOOP" if _driving else "UI_KEY_DIG")
	var use_key: String = "UI_KEY_RELEASE_CART" if pushing else "UI_KEY_USE"
	_keys.get_node("Use").text = tr("UI_KEY_EXIT" if _driving else use_key)
	_keys.get_node("Drop").text = tr("UI_KEY_DROP")
	# O an işe yaramayan tuş soluk durur.
	_dim("Dig", pushing)
	_dim("Drop", _driving or pushing or GameState.hand_ore == 0)


func _dim(key: String, dimmed: bool) -> void:
	_keys.get_node(key).modulate.a = DIMMED if dimmed else 1.0
	_keys.get_node(key + ("Icon" if key == "Dig" else "Cap")).modulate.a = DIMMED if dimmed else 1.0


func _set_shown_money(value: float) -> void:
	_shown_money = value
	_money.text = str(roundi(value))


func _on_money_changed(amount: int) -> void:
	if _money_tween:
		_money_tween.kill()
	_money_tween = create_tween()
	_money_tween.tween_method(_set_shown_money, _shown_money, float(amount), 0.5)


func _on_prompt_changed(key: String) -> void:
	_prompt_key = key
	_refresh()


## Eldeki demir arttıysa yerden alınmıştır.
func _on_hand_changed(count: int) -> void:
	if count > _last_hand:
		_pickup_sound.play()
	_last_hand = count
	_refresh()


func _on_ore_found(_position: Vector3) -> void:
	# Toplu kazmada ses üst üste binmesin: çalarken yeniden başlatılmaz.
	if not _found_sound.playing:
		_found_sound.play()
	_show_message(tr("MSG_FOUND"))


func _on_ore_sold(_count: int, income: int) -> void:
	_show_message("+$%d" % income)


func _on_vehicle_changed(driving: bool) -> void:
	_driving = driving
	_refresh()


func _on_wages_charged(day: int, income: int, wages: int, _debt_left: int) -> void:
	_show_message(tr("MSG_DAY_END").format({"day": day, "income": income, "wages": wages}), 3.0)


func _show_message(text: String, duration: float = 1.2) -> void:
	_message.text = text
	if _message_tween:
		_message_tween.kill()
	_message.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(duration)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.5)
