extends Control
## Paisagem dos menus. A geometria só é redesenhada quando o tamanho muda.

var showcase := false
var sky := GradientTexture2D.new()
var water := GradientTexture2D.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sky.gradient = Gradient.new()
	sky.gradient.colors = PackedColorArray([Color("#080F27"), Color("#283D79"), Color("#6E78C4"), Color("#F29FA9")])
	sky.gradient.offsets = PackedFloat32Array([0, 0.48, 0.8, 1])
	sky.fill_to = Vector2.DOWN
	water.fill_to = Vector2.DOWN
	water.gradient = Gradient.new()
	water.gradient.colors = PackedColorArray([Color("#505991"), Color("#101D40"), Color("#080F21")])
	water.gradient.offsets = PackedFloat32Array([0, 0.38, 1])
	resized.connect(queue_redraw)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	var tall := size.y > size.x
	var horizon := size.y * (0.49 if tall else 0.67)
	var unit := minf(size.x, size.y)
	var moon := Vector2(size.x * (0.5 if tall else 0.72), horizon - unit * 0.31)
	var radius := unit * 0.185
	draw_texture_rect(sky, Rect2(0, 0, size.x, horizon), false)
	for i in range(100):
		var pos := Vector2(rng.randf() * size.x, rng.randf() * horizon * 0.9)
		draw_circle(pos, rng.randf_range(0.6, 1.8), Color(0.8, 0.92, 1.0, rng.randf_range(0.18, 0.86)))
	for i in range(8, 0, -1):
		draw_circle(moon, radius * (1.0 + i * 0.17), Color("#9FCAFF0C"))
	draw_circle(moon, radius, Color("#D9ECFF"), true, -1, true)
	draw_arc(moon, radius * 1.10, 0, TAU, 100, Color("#F0E8FFC0"), 1.3, true)
	for i in range(20):
		var start := Vector2(rng.randf() * size.x, rng.randf_range(moon.y, horizon))
		var length := rng.randf_range(0.1, 0.6) * unit
		draw_colored_polygon([start, start + Vector2(length * 0.7, -rng.randf_range(3, 12)),
			start + Vector2(length, 0)], Color("#FCEBFF55"))
	for j in range(3):
		var points := PackedVector2Array([Vector2(0, horizon)])
		var col: Color = [Color("#605D9B"), Color("#393D73"), Color("#1D2952")][j]
		for i in range(41):
			var x := i * size.x / 40
			var depth := minf(1, absf(x - moon.x) / unit * 2.2)
			var h := (0.24 - j * 0.07) * unit * (0.23 + depth) * (0.85 + 0.2 * sin(i * 0.75 + 2 * j) + rng.randf_range(-0.13, 0.13))
			points.append(Vector2(x, horizon - h))
		points.append(Vector2(size.x, horizon))
		draw_colored_polygon(points, col)
	draw_texture_rect(water, Rect2(0, horizon, size.x, size.y - horizon), false)
	for i in range(80):
		var y := horizon + rng.randf() * unit * 0.21
		var x := rng.randfn(moon.x, unit * 0.09)
		draw_line(Vector2(x - 14, y), Vector2(x + rng.randf_range(5, 80), y), Color("#FFDADE42"), rng.randf_range(1, 4))
	# Portões no limite da margem, com lanternas acesas.
	for side in [-1, 1]:
		var p := Vector2(moon.x + side * unit * 0.40, horizon + unit * 0.025)
		draw_set_transform(p, 0, Vector2.ONE * unit / 750)
		_gate()
	draw_set_transform(Vector2.ZERO)
	if not showcase:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#060F25CB"))


func _gate() -> void:
	var ink := Color("#111B3E")
	for side in [-1, 1]:
		draw_line(Vector2(56 * side, 0), Vector2(50 * side, -163), ink, 14)
		draw_rect(Rect2(56 * side - 12, -18, 24, 19), ink)
		draw_line(Vector2(74 * side, -153), Vector2(74 * side, -112), ink, 2)
		draw_circle(Vector2(74 * side, -111), 17, Color("#FF775329"))
		draw_rect(Rect2(74 * side - 6, -120, 12, 19), Color("#FF9673"))
		draw_rect(Rect2(74 * side - 3, -119, 6, 17), Color("#FFE3A0"))
	draw_line(Vector2(-68, -130), Vector2(68, -130), ink, 10)
	draw_rect(Rect2(-10, -163, 20, 36), ink)
	draw_colored_polygon([Vector2(-105,-182), Vector2(-50,-172), Vector2(50,-172), Vector2(105,-182),
		Vector2(91,-162), Vector2(47,-155), Vector2(-47,-155), Vector2(-91,-162)], ink)
	draw_polyline([Vector2(-105,-182), Vector2(-50,-172), Vector2(50,-172), Vector2(105,-182)], Color("#9BA2E7"), 2)
