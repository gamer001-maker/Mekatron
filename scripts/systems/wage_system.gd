# Maaş: gün sonunda işçi başına maaşı keser. Para yetmezse kalanı borç yazar;
# borç, gelen paradan kendiliğinden ödenir. Borç varken işçiler çalışmaz.
class_name WageSystem
extends Node

@export var economy: EconomyBalance


func _ready() -> void:
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.money_changed.connect(_on_money_changed)


func daily_wages() -> int:
	return economy.worker_wage * GameState.owned_count(&"worker")


func _on_day_ended(day: int, income: int) -> void:
	var wages: int = daily_wages()
	var paid: int = mini(wages, GameState.money)
	GameState.debt += wages - paid
	GameState.money -= paid
	EventBus.wages_charged.emit(day, income, wages, GameState.debt)


func _on_money_changed(amount: int) -> void:
	if GameState.debt > 0 and amount > 0:
		var payment: int = mini(GameState.debt, amount)
		GameState.debt -= payment
		GameState.money -= payment
