# Kayıt: oyunun durumunu JSON dosyasına yazar ve açılışta geri yükler.
# "saved" grubundaki her düğüm kendi durumunu save_state() ile verir, load_state() ile alır.
class_name SaveSystem
extends Node

const GROUP: StringName = &"saved"
const DEFAULT_PATH: String = "user://save.json"
## Kaydın biçimi değişirse artırılır. Yeni eklenen alanlar için gerekmez, onlar varsayılan değeri alır.
const VERSION: int = 1

@export var path: String = DEFAULT_PATH
## Kendiliğinden kayıt aralığı (saniye). Satın alınca, gün bitince ve oyun kapanınca da kaydedilir.
@export var autosave_interval: float = 60.0

var _data: Dictionary = {}
var _enabled: bool = true
var _loaded: bool = false
var _timer: float = 0.0


## Devam edilebilecek bir kayıt var mı.
static func has_save(at: String = DEFAULT_PATH) -> bool:
	return is_enabled() and (FileAccess.file_exists(at) or FileAccess.file_exists(at + ".bak"))


## Testler gerçek kaydı bozmasın diye kayıt kapatılabilir: godot --path . -- --no-save
static func is_enabled() -> bool:
	return not OS.get_cmdline_user_args().has("--no-save")


## Kayıttaki ortak değerler (gün, para...), oyunu yüklemeden. Okunamıyorsa boş sözlük.
static func peek(at: String = DEFAULT_PATH) -> Dictionary:
	for file: String in [at, at + ".bak"]:
		var data: Dictionary = _parse(file)
		if not data.is_empty():
			return data["game"]
	return {}


## Yeni oyuna yer açar. Eski kayıt save.json.old olarak saklanır.
static func discard_save(at: String = DEFAULT_PATH) -> void:
	if not is_enabled():
		return
	if FileAccess.file_exists(at):
		_move(at, at + ".old")
	if FileAccess.file_exists(at + ".bak"):
		DirAccess.remove_absolute(at + ".bak")


static func pack_vector(value: Vector3) -> Array:
	return [value.x, value.y, value.z]


static func unpack_vector(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])


func _ready() -> void:
	# Oyun menüsüz açılırsa (testte) ayarlar burada yüklenir.
	Settings.ensure_loaded()
	_enabled = is_enabled()
	if _enabled:
		_data = _read()
	# Para gibi değerler, onları açılışta okuyan düğümlerden (arayüz, depo) önce yüklenir.
	GameState.load_state(_data.get("game", {}))
	EventBus.save_requested.connect(save_game)
	EventBus.day_ended.connect(func(_day: int, _income: int) -> void: save_game.call_deferred())
	EventBus.item_bought.connect(func(_item: ShopItem) -> void: save_game.call_deferred())
	# Arazi, işçiler ve oyuncu ancak sahne hazır olunca yerlerine konabilir.
	get_parent().ready.connect(_load_world, CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= autosave_interval:
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func save_game() -> bool:
	_timer = 0.0
	if not _enabled or not _loaded:
		return false
	var nodes: Dictionary = {}
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		nodes[str(node.name)] = node.call("save_state")
	var ok: bool = _write({"version": VERSION, "game": GameState.save_state(), "nodes": nodes})
	if not ok:
		EventBus.message_requested.emit("MSG_SAVE_FAILED")
	return ok


func _load_world() -> void:
	var nodes: Dictionary = _data.get("nodes", {})
	# Grup sahne sırasındadır: önce arazi, sonra işçiler ve makineler, en son oyuncu.
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if nodes.has(str(node.name)):
			node.call("load_state", nodes[str(node.name)])
	_loaded = true
	if not _data.is_empty():
		EventBus.message_requested.emit("MSG_LOADED")
	_data = {}


## Kaydı okur. Bozuksa bir önceki kayda döner; o da yoksa boş sözlük verir (yeni oyun).
func _read() -> Dictionary:
	for file: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(file):
			continue
		var data: Dictionary = _parse(file)
		if not data.is_empty():
			if int(data.get("version", 0)) <= VERSION:
				return data
			# Daha yeni bir sürümün kaydı: üstüne yazıp bozmamak için kayıt kapatılır.
			push_warning("Kayıt daha yeni bir sürümden: %s" % file)
			_enabled = false
			return {}
		push_warning("Kayıt okunamadı: %s" % file)
		_move(file, file + ".broken")
	return {}


## Dosya yoksa, bozuksa ya da bir kayıt değilse boş sözlük döner.
static func _parse(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	return data if data.get("game") is Dictionary else {}


## Önce geçici dosyaya yazar: yazarken elektrik kesilse bile eski kayıt sağlam kalır.
func _write(data: Dictionary) -> bool:
	var temp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var written: bool = file.store_string(JSON.stringify(data))
	file.close()
	if not written:
		return false
	if FileAccess.file_exists(path) and not _move(path, path + ".bak"):
		return false
	return _move(temp, path)


static func _move(from: String, to: String) -> bool:
	if FileAccess.file_exists(to):
		DirAccess.remove_absolute(to)
	return DirAccess.rename_absolute(from, to) == OK
