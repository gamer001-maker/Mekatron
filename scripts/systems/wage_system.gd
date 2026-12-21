# Maaş: gün sonunda maaşları işçi işçi öder, önce en eski işçiye. Parası yetmeyen işçi
# alacaklı kalır ve durur; para gelince alacaklı işçiler sırayla ödenir ve işe döner.
class_name WageSystem
extends Node

@export var economy: EconomyBalance


func _ready() -> void:
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.money_changed.connect(_on_money_changed)


func daily_wages() -> int:
	return economy.worker_wage * GameState.owned_count(&"worker")


## İşe alınma sırasına göre işçiler.
func workers() -> Array[Worker]:
	var list: Array[Worker] = []
	for node: Node in get_tree().get_nodes_in_group("workers"):
		list.append(node as Worker)
	return list


func unpaid_workers() -> int:
	var count: int = 0
	for worker: Worker in workers():
		if worker.unpaid > 0:
			count += 1
	return count


func _on_day_ended(day: int, income: int) -> void:
	for worker: Worker in workers():
		worker.unpaid += economy.worker_wage
	_pay_what_we_can()
	EventBus.wages_charged.emit(day, income, daily_wages(), GameState.debt)


func _on_money_changed(amount: int) -> void:
	if GameState.debt > 0 and amount > 0:
		_pay_what_we_can()


## Alacaklı işçileri sırayla öder. Bir işçinin alacağının tamamı ödenemiyorsa ona hiç ödenmez,
## para cepte kalır; para hiç eksiye düşmez.
func _pay_what_we_can() -> void:
	var owed: int = 0
	var spent: int = 0
	for worker: Worker in workers():
		if worker.unpaid <= 0:
			continue
		if GameState.money - spent >= worker.unpaid:
			spent += worker.unpaid
			worker.unpaid = 0
		else:
			owed += worker.unpaid
	GameState.debt = owed
	if spent > 0:
		GameState.money -= spent
