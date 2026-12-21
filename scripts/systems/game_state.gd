# Kalıcı oyun durumu (autoload: GameState): para, demir, gün, depo ve satın alınanlar.
# Test için kazma ve bulma sayaçlarını da tutar.
extends Node

const BALANCE: Stage1Balance = preload("res://data/stage1_balance.tres")
const ECONOMY: EconomyBalance = preload("res://data/economy_balance.tres")
const IRON: OreDefinition = preload("res://data/ore_iron.tres")

var money: int = 0:
	set(value):
		money = value
		EventBus.money_changed.emit(money)
var hand_ore: int = 0:
	set(value):
		hand_ore = clampi(value, 0, hand_capacity)
		EventBus.hand_changed.emit(hand_ore)
var cart_ore: int = 0:
	set(value):
		cart_ore = clampi(value, 0, BALANCE.cart_capacity)
		EventBus.cart_changed.emit(cart_ore)
var depot_ore: int = 0:
	set(value):
		depot_ore = maxi(value, 0)
		EventBus.depot_changed.emit(depot_ore)

## Ödenemeyen maaşların toplamı (işçilerin alacakları). Alacaklı işçi çalışmaz.
var debt: int = 0:
	set(value):
		debt = maxi(value, 0)
		EventBus.debt_changed.emit(debt)

## Kaçıncı gün (1'den başlar) ve günün kaçıncı saniyesi.
var day: int = 1
var day_time: float = 0.0
var day_income: int = 0
## Satın alınan ürünler: ürün kimliği -> adet.
var owned: Dictionary[StringName, int] = {}
## Kürek darbe süresi; yükseltmelerle kısalır.
var dig_time: float = BALANCE.dig_time
## Oyuncunun çantasının aldığı demir; yükseltmelerle artar.
var hand_capacity: int = BALANCE.hand_capacity:
	set(value):
		hand_capacity = value
		EventBus.hand_changed.emit(hand_ore)
## İşçilerin taşıdığı demir ve darbe süresi; işçi geliştirmesi bütün işçilere uygulanır.
var worker_capacity: int = ECONOMY.worker_hand_capacity
var worker_dig_time: float = ECONOMY.worker_dig_time
## Bir arayüz paneli açıkken oyuncu yürümez ve kazmaz.
var ui_open: bool = false

var play_time: float = 0.0
var dig_count: int = 0
var found_count: int = 0
var first_sale_time: float = -1.0


func _ready() -> void:
	EventBus.cell_dug.connect(func(_c: Vector2i, _d: float, _t: Vector3, _n: Node) -> void: dig_count += 1)
	EventBus.ore_found.connect(func(_p: Vector3) -> void: found_count += 1)


func _process(delta: float) -> void:
	play_time += delta


func save_state() -> Dictionary:
	return {
		"money": money, "hand_ore": hand_ore, "cart_ore": cart_ore, "depot_ore": depot_ore,
		"debt": debt, "day": day, "day_time": day_time, "day_income": day_income,
		"owned": owned, "dig_time": dig_time, "hand_capacity": hand_capacity,
		"worker_capacity": worker_capacity, "worker_dig_time": worker_dig_time,
		"play_time": play_time, "dig_count": dig_count, "found_count": found_count,
		"first_sale_time": first_sale_time,
	}


## Kayıtta olmayan her değer başlangıç değerini alır; boş sözlük yeni oyun demektir.
func load_state(data: Dictionary) -> void:
	owned.clear()
	var saved_owned: Dictionary = data.get("owned", {})
	for id: String in saved_owned:
		owned[StringName(id)] = int(saved_owned[id])
	dig_time = data.get("dig_time", BALANCE.dig_time)
	hand_capacity = int(data.get("hand_capacity", BALANCE.hand_capacity))
	worker_capacity = int(data.get("worker_capacity", ECONOMY.worker_hand_capacity))
	worker_dig_time = data.get("worker_dig_time", ECONOMY.worker_dig_time)
	day = int(data.get("day", 1))
	day_time = data.get("day_time", 0.0)
	day_income = int(data.get("day_income", 0))
	play_time = data.get("play_time", 0.0)
	dig_count = int(data.get("dig_count", 0))
	found_count = int(data.get("found_count", 0))
	first_sale_time = data.get("first_sale_time", -1.0)
	ui_open = false
	debt = int(data.get("debt", 0))
	hand_ore = int(data.get("hand_ore", 0))
	cart_ore = int(data.get("cart_ore", 0))
	depot_ore = int(data.get("depot_ore", 0))
	money = int(data.get("money", 0))


func is_hand_full() -> bool:
	return hand_ore >= hand_capacity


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


func sell_depot_all() -> void:
	if depot_ore > 0:
		var count: int = depot_ore
		depot_ore = 0
		_sell(count)


func owned_count(id: StringName) -> int:
	return owned.get(id, 0)


## Para yetiyorsa düşer ve true döner.
func try_spend(amount: int) -> bool:
	if amount > money:
		return false
	money -= amount
	return true


func _sell(count: int) -> void:
	var income: int = count * IRON.price
	money += income
	day_income += income
	if first_sale_time < 0.0:
		first_sale_time = play_time
	EventBus.ore_sold.emit(count, income)
