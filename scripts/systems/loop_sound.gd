# Sürekli çalan ses (motor, palet, el arabası): seviyesi yumuşakça açılıp kısılır,
# sıfıra inince durur. Tam seviye, sahnede verilen volume_db değeridir.
class_name LoopSound
extends AudioStreamPlayer3D

## Seviyenin saniyede en fazla değişimi.
@export var fade_speed: float = 2.5

var _level: float = 0.0
var _full_volume: float


func _ready() -> void:
	_full_volume = volume_linear


## Her fizik karesinde çağrılır. target: 0 sessiz, 1 tam ses.
func follow(target: float, delta: float) -> void:
	_level = move_toward(_level, clampf(target, 0.0, 1.0), fade_speed * delta)
	if _level <= 0.0:
		if playing:
			stop()
		return
	volume_linear = _level * _full_volume
	if not playing:
		play()
