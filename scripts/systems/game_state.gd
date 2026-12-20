# Kalıcı oyun durumu (autoload: GameState): para, eldeki ve arabadaki demir.
# Test için kazma ve bulma sayaçlarını da tutar.
extends Node

const BALANCE: Stage1Balance = preload("res://data/stage1_balance.tres")
const IRON: OreDefinition = preload("res://data/ore_iron.tres")

var money: int = 0:
	set(value):
		money = value
		EventBus.money_changed.emit(money)
var hand_ore: int = 0:
	set(value):
		hand_ore = clampi(value, 0, BALANCE.hand_capacity)
		EventBus.hand_changed.emit(hand_ore)
var cart_ore: int = 0:
	set(value):
		cart_ore = clampi(value, 0, BALANCE.cart_capacity)
		EventBus.cart_changed.emit(cart_ore)

var play_time: float = 0.0
var dig_count: int = 0
var found_count: int = 0
var first_sale_time: float = -1.0


func _ready() -> void:
	EventBus.cell_dug.connect(func(_c: Vector2i, _d: float, _t: Vector3) -> void: dig_count += 1)
	EventBus.ore_found.connect(func(_p: Vector3) -> void: found_count += 1)


func _process(delta: float) -> void:
	play_time += delta


func is_hand_full() -> bool:
	return hand_ore >= BALANCE.hand_capacity


func is_cart_full() -> bool:
	return cart_ore >= BALANCE.cart_capacity


func sell_hand_one() -> void:
	if hand_ore > 0:
		hand_ore -= 1
		_sell(1)


func sell_cart_all() -> void:
	if cart_ore > 0:
		var count: int = cart_ore
		cart_ore = 0
		_sell(count)


func _sell(count: int) -> void:
	var income: int = count * IRON.price
	money += income
	if first_sale_time < 0.0:
		first_sale_time = play_time
	EventBus.ore_sold.emit(count, income)
