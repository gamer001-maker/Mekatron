# Ekran göstergesi: para, eldeki/arabadaki demir, nişangah, ipucu, mesaj ve test sayaçları (F3).
class_name Hud
extends CanvasLayer

## İpucu metinlerindeki {repair_cost} gibi sayılar buradan gelir.
const EXCAVATOR: ExcavatorBalance = preload("res://data/excavator_balance.tres")

var _shown_money: float = 0.0
var _prompt_key: String = ""
var _driving: bool = false
var _last_hand: int = 0
var _money_tween: Tween
var _message_tween: Tween

@onready var _money: Label = $Root/Stats/Money
@onready var _hand: Label = $Root/Stats/Hand
@onready var _cart: Label = $Root/Stats/Cart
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
		Settings.toggle_language()
		_refresh()
	elif event.is_action_pressed("toggle_stats"):
		_debug.visible = not _debug.visible


func _clock(seconds: float) -> String:
	if seconds < 0.0:
		return "-"
	return "%d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]


func _refresh() -> void:
	var balance: Stage1Balance = GameState.BALANCE
	_money.text = "$%d" % roundi(_shown_money)
	_hand.text = "%s: %d / %d" % [tr("UI_HAND"), GameState.hand_ore, balance.hand_capacity]
	_cart.text = "%s: %d / %d" % [tr("UI_CART"), GameState.cart_ore, balance.cart_capacity]
	_prompt.text = tr(_prompt_key).format({"repair_cost": EXCAVATOR.repair_cost}) if _prompt_key else ""
	_help.text = tr("UI_HELP_DRIVE" if _driving else "UI_HELP")
	_rescue.text = tr("PROMPT_RESCUE")
	var workers: int = GameState.owned_count(&"worker")
	_workers.visible = workers > 0
	_workers.text = tr("UI_WORKERS").format({"count": workers, "wage": workers * GameState.ECONOMY.worker_wage})
	_debt.visible = GameState.debt > 0
	_debt.text = tr("UI_DEBT").format({"debt": GameState.debt, "count": ceili(GameState.debt / float(GameState.ECONOMY.worker_wage))})


func _set_shown_money(value: float) -> void:
	_shown_money = value
	_money.text = "$%d" % roundi(value)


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
