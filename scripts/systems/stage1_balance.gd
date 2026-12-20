# 1. aşamanın (Kürekçi) denge sayıları. Değerler data/stage1_balance.tres içindedir.
class_name Stage1Balance
extends Resource

@export_group("Arazi")
@export var grid_size: int = 100
@export var cell_size: float = 1.0
@export var dig_step: float = 0.25
@export var max_depth: float = 2.0

@export_group("Kürek")
@export var dig_time: float = 0.8
## Darbenin kaçıncı saniyesinde toprak kazılır (animasyonun vuruş anı).
@export var dig_impact_time: float = 0.35
@export var reach: float = 3.2

@export_group("Taşıma")
@export var hand_capacity: int = 3
@export var cart_capacity: int = 10
@export var cart_speed_factor: float = 0.6

@export_group("Oyuncu")
@export var walk_speed: float = 4.5
@export var jump_velocity: float = 4.2
@export var step_height: float = 0.3

@export_group("Çukur kurtarma")
## Oyuncunun zıplayarak çıkabildiği en yüksek duvar (metre). Daha yüksekse çukurda kalmış sayılır.
@export var rescue_climb: float = 0.5
## Kenara çıkmak için T tuşunun basılı tutulacağı süre (saniye).
@export var rescue_hold_time: float = 1.0
