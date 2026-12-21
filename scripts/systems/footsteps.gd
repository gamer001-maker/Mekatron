# Ayak sesleri: yürünen mesafeyi biriktirir, her adımda çimen ya da toprak sesi çalar.
# Oyuncu ve işçi aynı düğümü kullanır.
class_name Footsteps
extends AudioStreamPlayer3D

@export var grass: AudioStream
@export var dirt: AudioStream
## İki adım arası mesafe (metre).
@export var stride: float = 1.9

var _travelled: float = 0.0


## Yerde yürünen mesafeyi ekler; adım dolunca ses çalar. depth: basılan hücrenin derinliği.
func walk(distance: float, depth: float) -> void:
	if distance < 0.001:
		# Durunca yarım adım kalsın: yeniden yürüyünce ilk adım gecikmez.
		_travelled = stride * 0.5
		return
	_travelled += distance
	if _travelled >= stride:
		step(depth)


## Tek adım sesi. Hiç kazılmamış yer çimendir.
func step(depth: float) -> void:
	_travelled = 0.0
	var surface: AudioStream = dirt if depth > 0.0 else grass
	if stream != surface:
		stream = surface
	play()
