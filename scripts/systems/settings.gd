# Oyuncu ayarları (dil, ses, fare, görüntü). Oyun kaydından ayrı, user://settings.cfg dosyasında durur.
# Autoload değildir: değerler sınıfın kendisinde tutulur, ilk kullanımda dosyadan okunur.
class_name Settings
extends RefCounted

const PATH: String = "user://settings.cfg"
const AMBIENCE_BUS: StringName = &"Ambience"
## Fare hassasiyeti 1 iken bir piksel hareketin döndürdüğü açı (radyan).
const MOUSE_BASE: float = 0.0022
const ANTIALIAS_MODES: Array[Viewport.MSAA] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]

static var language: String = ""
static var master_volume: float = 1.0
static var ambience_volume: float = 1.0
static var mouse_sensitivity: float = 1.0
static var fullscreen: bool = false
static var vsync: bool = true
## ANTIALIAS_MODES içindeki sıra.
static var antialias: int = 1
static var _loaded: bool = false


## Ayarları bir kez okur ve uygular. Oyunun açıldığı her sahne çağırır, ikinci çağrı bir şey yapmaz.
static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) == OK:
		language = file.get_value("game", "language", language)
		master_volume = file.get_value("audio", "master", master_volume)
		ambience_volume = file.get_value("audio", "ambience", ambience_volume)
		mouse_sensitivity = file.get_value("input", "mouse_sensitivity", mouse_sensitivity)
		fullscreen = file.get_value("display", "fullscreen", fullscreen)
		vsync = file.get_value("display", "vsync", vsync)
		antialias = clampi(file.get_value("display", "antialias", antialias), 0, ANTIALIAS_MODES.size() - 1)
	apply()


static func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("game", "language", language)
	file.set_value("audio", "master", master_volume)
	file.set_value("audio", "ambience", ambience_volume)
	file.set_value("input", "mouse_sensitivity", mouse_sensitivity)
	file.set_value("display", "fullscreen", fullscreen)
	file.set_value("display", "vsync", vsync)
	file.set_value("display", "antialias", antialias)
	file.save(PATH)


## Fare hareketini açıya çevirir (oyuncu ve ekskavatör kullanır).
static func mouse_turn(pixels: float) -> float:
	return pixels * MOUSE_BASE * mouse_sensitivity


static func set_language(value: String) -> void:
	language = value
	save()
	apply()


static func toggle_language() -> void:
	set_language("en" if TranslationServer.get_locale().begins_with("tr") else "tr")


static func apply() -> void:
	# Dil hiç seçilmediyse Godot bilgisayarın diline göre seçer.
	if language != "":
		TranslationServer.set_locale(language)
	_set_bus_volume(&"Master", master_volume)
	_set_bus_volume(AMBIENCE_BUS, ambience_volume)
	if DisplayServer.get_name() == "headless":
		return
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != fullscreen:
		DisplayServer.window_set_mode(mode)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree:
		tree.root.msaa_3d = ANTIALIAS_MODES[antialias]


static func _set_bus_volume(bus: StringName, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, volume <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))
