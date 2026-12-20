# Nişangahla bakılan hücrenin çerçevesi. Daha derine inilemiyorsa kırmızı olur.
class_name CellHighlight
extends Node3D

@export var material: StandardMaterial3D


func show_cell(top: Vector3, diggable: bool) -> void:
	show()
	global_position = top + Vector3.UP * 0.015
	global_rotation = Vector3.ZERO
	material.albedo_color = Palette.CREAM if diggable else Palette.RUST_RED
