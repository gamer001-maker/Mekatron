# Ana menünün arka planı: gökyüzü, çimen ve toprağın kesiti. Basamaklı bir çukur,
# toprağın içinde demirler ve çukurun kenarında bir ekskavatör çizer.
extends Control

const CELL: float = 60.0
## Zemin çizgisi ekranın bu oranında.
const HORIZON: float = 0.56
## Çukurun sütun sütun derinliği (hücre), sağdan sola doğru başlar.
const PIT: Array[int] = [0, 0, 1, 2, 3, 3, 4, 4, 3, 2, 1, 0, 0, 0, 0]


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var ground: float = roundf(size.y * HORIZON)
	draw_rect(Rect2(0, 0, size.x, ground), Palette.SKY_BLUE)
	draw_circle(Vector2(size.x * 0.86, ground * 0.28), 52.0, Palette.CREAM)
	_draw_hill(size.x * 0.25, ground, 620.0, 150.0, 0.12)
	_draw_hill(size.x * 0.72, ground, 760.0, 210.0, 0.2)
	# Çukurun arka duvarı; üstüne kazılmamış hücreler çizilir.
	draw_rect(Rect2(0, ground, size.x, size.y - ground), Palette.SOIL_DEEP.darkened(0.45))
	var columns: int = ceili(size.x / CELL)
	var rows: int = ceili((size.y - ground) / CELL)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for x: int in columns:
		var right_edge: float = size.x - x * CELL
		var depth: int = PIT[x] if x < PIT.size() else 0
		for y: int in rows:
			# Rastgele sayılar çukurda da çekilir ki desen pencere boyuna göre değişmesin.
			var shade: float = rng.randf() * 0.07
			var has_ore: bool = rng.randf() < (0.05 if y < 3 else 0.13)
			var tilt: float = rng.randf() * TAU
			if y < depth:
				continue
			var cell: Rect2 = Rect2(right_edge - CELL, ground + y * CELL, CELL + 0.5, CELL + 0.5)
			draw_rect(cell, (Palette.SOIL_TOP if y < 3 else Palette.SOIL_DEEP).darkened(shade))
			if y == 0:
				draw_rect(Rect2(cell.position, Vector2(cell.size.x, 14.0)), Palette.GRASS)
			if has_ore:
				_draw_ore(cell.get_center(), tilt)
	_draw_excavator(Vector2(size.x - 12.3 * CELL, ground))


func _draw_hill(x: float, ground: float, width: float, height: float, dark: float) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x - width * 0.5, ground), Vector2(x - width * 0.18, ground - height * 0.8),
		Vector2(x + width * 0.05, ground - height), Vector2(x + width * 0.5, ground)]), Palette.GRASS.darkened(dark))


func _draw_ore(at: Vector2, tilt: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 6:
		points.append(at + Vector2.from_angle(tilt + i * TAU / 6.0) * (17.0 if i % 2 == 0 else 13.0))
	draw_colored_polygon(points, Palette.IRON_ORE)
	draw_colored_polygon(PackedVector2Array([points[0], points[1], points[2], at]), Palette.IRON_ORE.lightened(0.22))


## at: paletlerin zemine bastığı yerin ortası. Kol sağa, çukura uzanır.
func _draw_excavator(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-85, -34), Vector2(170, 34)), Palette.DARK)
	for i: int in 4:
		draw_circle(at + Vector2(-60 + i * 40, -17), 11.0, Palette.STONE.darkened(0.3))
	draw_rect(Rect2(at + Vector2(-92, -92), Vector2(165, 54)), Palette.MACHINE_YELLOW)
	draw_rect(Rect2(at + Vector2(-92, -92), Vector2(36, 54)), Palette.MACHINE_YELLOW.darkened(0.2))
	draw_rect(Rect2(at + Vector2(-8, -162), Vector2(74, 72)), Palette.MACHINE_YELLOW)
	draw_rect(Rect2(at + Vector2(4, -152), Vector2(52, 44)), Palette.DARK)
	var joints: PackedVector2Array = PackedVector2Array([at + Vector2(68, -78), at + Vector2(165, -190), at + Vector2(265, -70)])
	draw_polyline(joints, Palette.MACHINE_YELLOW.darkened(0.08), 24.0)
	draw_circle(joints[1], 16.0, Palette.DARK)
	var tip: Vector2 = joints[2]
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-26, -14), tip + Vector2(26, -14), tip + Vector2(20, 44),
		tip + Vector2(-44, 48), tip + Vector2(-34, 22)]), Palette.IRON_ORE.darkened(0.25))
