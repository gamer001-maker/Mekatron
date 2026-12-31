# Ana menü: devam, yeni oyun, ayarlar, dil ve çıkış. Oyunun açılış sahnesidir.
class_name MainMenu
extends Control

@export_file("*.tscn") var game_scene: String

@onready var _continue: Button = $Column/Continue
@onready var _summary: Label = $Column/Summary
@onready var _new_game: Button = $Column/NewGame
@onready var _settings: Button = $Column/Settings
@onready var _language: Button = $Column/Language
@onready var _settings_panel: SettingsPanel = $SettingsPanel
@onready var _quit: Button = $Column/Quit
@onready var _confirm: Control = $Confirm
@onready var _confirm_yes: Button = $Confirm/Window/Margin/Body/Buttons/Yes
@onready var _confirm_no: Button = $Confirm/Window/Margin/Body/Buttons/No


func _ready() -> void:
	Settings.ensure_loaded()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_continue.pressed.connect(_start_game)
	_new_game.pressed.connect(_on_new_game)
	_language.pressed.connect(_switch_language)
	_settings.pressed.connect(_settings_panel.open)
	_settings_panel.closed.connect(func() -> void:
		_refresh()
		_settings.grab_focus())
	_quit.pressed.connect(func() -> void: get_tree().quit())
	_confirm_yes.pressed.connect(_start_new_game)
	_confirm_no.pressed.connect(_close_confirm)
	_confirm.hide()
	var saved: bool = SaveSystem.has_save()
	_continue.visible = saved
	_summary.visible = saved
	_refresh()
	(_continue if saved else _new_game).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _confirm.visible and event.is_action_pressed("release_mouse"):
		get_viewport().set_input_as_handled()
		_close_confirm()


## Düğme yazıları kendiliğinden çevrilir; içinde sayı olan özet burada yazılır.
func _refresh() -> void:
	var game: Dictionary = SaveSystem.peek()
	_summary.text = tr("MENU_SAVE_SUMMARY").format({
		"day": int(game.get("day", 1)), "money": int(game.get("money", 0)),
		"workers": int((game.get("owned", {}) as Dictionary).get("worker", 0)),
	})


func _switch_language() -> void:
	Settings.toggle_language()
	_refresh()


## Kayıt varsa önce sorar: yeni oyun eskisinin yerine geçer.
func _on_new_game() -> void:
	if SaveSystem.has_save():
		_confirm.show()
		_confirm_no.grab_focus()
	else:
		_start_game()


func _close_confirm() -> void:
	_confirm.hide()
	_new_game.grab_focus()


func _start_new_game() -> void:
	SaveSystem.discard_save()
	_start_game()


func _start_game() -> void:
	get_tree().change_scene_to_file(game_scene)
