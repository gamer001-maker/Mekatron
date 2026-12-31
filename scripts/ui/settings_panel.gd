# Ayarlar paneli: ana menüde ve duraklatma menüsünde açılır. Değişiklik hemen uygulanır,
# panel kapanınca dosyaya yazılır.
class_name SettingsPanel
extends Control

signal closed

const LANGUAGES: Array[String] = ["tr", "en"]

@onready var _language: OptionButton = $Window/Margin/Body/Grid/Language
@onready var _master: HSlider = $Window/Margin/Body/Grid/Master
@onready var _ambience: HSlider = $Window/Margin/Body/Grid/Ambience
@onready var _mouse: HSlider = $Window/Margin/Body/Grid/Mouse
@onready var _fullscreen: CheckButton = $Window/Margin/Body/Grid/Fullscreen
@onready var _vsync: CheckButton = $Window/Margin/Body/Grid/Vsync
@onready var _antialias: OptionButton = $Window/Margin/Body/Grid/Antialias
@onready var _back: Button = $Window/Margin/Body/Back


func _ready() -> void:
	hide()
	_language.add_item("Türkçe")
	_language.add_item("English")
	for key: String in ["SETTINGS_AA_OFF", "SETTINGS_AA_2X", "SETTINGS_AA_4X"]:
		_antialias.add_item(key)
	_language.item_selected.connect(func(index: int) -> void: Settings.set_language(LANGUAGES[index]))
	_master.value_changed.connect(func(value: float) -> void: _apply(func() -> void: Settings.master_volume = value))
	_ambience.value_changed.connect(func(value: float) -> void: _apply(func() -> void: Settings.ambience_volume = value))
	_mouse.value_changed.connect(func(value: float) -> void: _apply(func() -> void: Settings.mouse_sensitivity = value))
	_fullscreen.toggled.connect(func(on: bool) -> void: _apply(func() -> void: Settings.fullscreen = on))
	_vsync.toggled.connect(func(on: bool) -> void: _apply(func() -> void: Settings.vsync = on))
	_antialias.item_selected.connect(func(index: int) -> void: _apply(func() -> void: Settings.antialias = index))
	_back.pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("release_mouse"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	Settings.ensure_loaded()
	_language.select(maxi(LANGUAGES.find(TranslationServer.get_locale().left(2)), 0))
	_master.set_value_no_signal(Settings.master_volume)
	_ambience.set_value_no_signal(Settings.ambience_volume)
	_mouse.set_value_no_signal(Settings.mouse_sensitivity)
	_fullscreen.set_pressed_no_signal(Settings.fullscreen)
	_vsync.set_pressed_no_signal(Settings.vsync)
	_antialias.select(Settings.antialias)
	show()
	_back.grab_focus()


func close() -> void:
	Settings.save()
	hide()
	closed.emit()


## change: ayarı değiştiren küçük fonksiyon. Ardından ayarlar hemen uygulanır.
func _apply(change: Callable) -> void:
	change.call()
	Settings.apply()
