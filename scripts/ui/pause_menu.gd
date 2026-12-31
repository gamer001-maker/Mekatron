# Duraklatma menüsü: Esc ile açılır, oyunu durdurur. Ana menüye dönerken ve çıkarken kaydeder.
class_name PauseMenu
extends Control

@export_file("*.tscn") var menu_scene: String

@onready var _resume: Button = $Window/Margin/Body/Resume
@onready var _settings: Button = $Window/Margin/Body/Settings
@onready var _settings_panel: SettingsPanel = $SettingsPanel
@onready var _main_menu: Button = $Window/Margin/Body/MainMenu
@onready var _quit: Button = $Window/Margin/Body/Quit


func _ready() -> void:
	hide()
	_resume.pressed.connect(close)
	_main_menu.pressed.connect(_go_to_main_menu)
	_quit.pressed.connect(_quit_game)
	_settings.pressed.connect(_open_settings)
	_settings_panel.closed.connect(func() -> void:
		$Window.show()
		_settings.grab_focus())


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("release_mouse"):
		return
	if _settings_panel.visible:
		return
	if visible:
		get_viewport().set_input_as_handled()
		close()
	elif not GameState.ui_open:
		# Mağaza gibi bir panel açıksa Esc önce onu kapatır.
		get_viewport().set_input_as_handled()
		open()


func open() -> void:
	GameState.ui_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_resume.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false
	GameState.ui_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_settings() -> void:
	$Window.hide()
	_settings_panel.open()


func _go_to_main_menu() -> void:
	EventBus.save_requested.emit()
	get_tree().paused = false
	get_tree().change_scene_to_file(menu_scene)


func _quit_game() -> void:
	EventBus.save_requested.emit()
	get_tree().quit()
