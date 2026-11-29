extends Node2D
## Efeitos visuais estilo anime com múltiplos modos (explosão, nova, corte, impacto e raio).
## Materiais aditivos e rampas de gradiente são cacheados em GameData para máxima performance.

var color: Color = Color("#FFD740")
var max_radius: float = 64.0
var style: String = "burst"
var angle: float = 0.0
var end_offset: Vector2 = Vector2(120, 0)
var skip_particles: bool = false

var _progress: float = 0.0
var _speed: float = 3.4
var _bolt_points: PackedVector2Array = PackedVector2Array()
var _rays: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	z_index = 22
	var gd := get_node_or_null("/root/GameData")
	if gd != null and gd.has_method("get_additive_material"):
		material = gd.get_additive_material()
	else:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

	match style:
		"hit":
			_speed = 5.5
		"slash":
			_speed = 4.6
		"nova":
			_speed = 2.4
		"lightning":
			_speed = 4.2
			_build_lightning_points()
		"line_slash":
			_speed = 3.6
		"sky_beam":
			_speed = 3.0
		_:
			_speed = 3.3

	if style == "nova":
		for i in 8:
			_rays.append((TAU * float(i) / 8.0) + randf_range(-0.18, 0.18))

	if not skip_particles:
		_spawn_particles()


func _spawn_particles() -> void:
	if style == "line_slash" or style == "lightning":
		var line_p := CPUParticles2D.new()
		line_p.emitting = true
		line_p.one_shot = true
		line_p.explosiveness = 0.92
		line_p.amount = 14
		line_p.lifetime = 0.28
		line_p.position = end_offset * 0.5
		line_p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		line_p.emission_rect_extents = Vector2(maxf(8.0, end_offset.length() * 0.45), 6.0)
		line_p.rotation = end_offset.angle()
		line_p.spread = 180.0
		line_p.initial_velocity_min = 35.0
		line_p.initial_velocity_max = 110.0
		line_p.scale_amount_min = 2.5
		line_p.scale_amount_max = 5.0
		line_p.color_ramp = _make_fade_ramp(color)
		add_child(line_p)
		return

	var particles := CPUParticles2D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 0.92
	if style == "hit":
		particles.amount = 7
		particles.lifetime = 0.22
		particles.initial_velocity_min = 70.0
		particles.initial_velocity_max = 155.0
		particles.scale_amount_min = 2.2
		particles.scale_amount_max = 4.2
	elif style == "slash":
		particles.amount = 12
		particles.lifetime = 0.26
		particles.direction = Vector2.RIGHT.rotated(angle)
		particles.spread = 58.0
		particles.initial_velocity_min = 95.0
		particles.initial_velocity_max = 220.0
		particles.scale_amount_min = 2.5
		particles.scale_amount_max = 5.2
	elif style == "nova":
		particles.amount = 24
		particles.lifetime = 0.44
		particles.spread = 180.0
		particles.initial_velocity_min = 95.0
		particles.initial_velocity_max = 260.0
		particles.scale_amount_min = 3.5
		particles.scale_amount_max = 7.0
	else:
		particles.amount = 16
		particles.lifetime = 0.34
		particles.spread = 180.0
		particles.initial_velocity_min = 75.0
		particles.initial_velocity_max = 200.0
		particles.scale_amount_min = 2.8
		particles.scale_amount_max = 5.8

	particles.color_ramp = _make_fade_ramp(color)
	add_child(particles)


func _make_fade_ramp(base_col: Color) -> Gradient:
	var gd := get_node_or_null("/root/GameData")
	if gd != null and gd.has_method("get_vfx_fade_ramp"):
		return gd.get_vfx_fade_ramp(base_col)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(base_col.r, base_col.g, base_col.b, 0.92),
		Color(base_col.r, base_col.g, base_col.b, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.28, 1.0])
	return grad


func _build_lightning_points() -> void:
	_bolt_points.clear()
	_bolt_points.append(Vector2.ZERO)
	var steps := 7
	var perp := Vector2(-end_offset.y, end_offset.x).normalized()
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var jitter := randf_range(-16.0, 16.0)
		_bolt_points.append(end_offset * t + perp * jitter)
	_bolt_points.append(end_offset)


func _process(delta: float) -> void:
	_progress += delta * _speed
	queue_redraw()
	if _progress >= 1.0:
		queue_free()


func _draw() -> void:
	var alpha := clampf(1.0 - _progress, 0.0, 1.0)
	var core_alpha := clampf(1.0 - (_progress * 2.2), 0.0, 1.0)

	match style:
		"hit":
			var s := lerpf(6.0, maxf(18.0, max_radius), ease(_progress, 0.3))
			draw_circle(Vector2.ZERO, s * 0.28, Color(1.0, 1.0, 1.0, 0.9 * core_alpha))
			draw_line(Vector2(-s, 0), Vector2(s, 0), Color(color.r, color.g, color.b, 0.95 * alpha), 2.4 * alpha)
			draw_line(Vector2(0, -s * 0.7), Vector2(0, s * 0.7), Color(1.0, 1.0, 1.0, 0.85 * alpha), 2.0 * alpha)
			draw_arc(Vector2.ZERO, s * 0.75, 0.0, TAU, 18, Color(color.r, color.g, color.b, 0.75 * alpha), 2.0 * alpha)
		"slash":
			var r := lerpf(max_radius * 0.55, max_radius * 1.12, ease(_progress, 0.35))
			var arc_span := 1.55
			draw_arc(Vector2.ZERO, r, angle - arc_span, angle + arc_span, 24, Color(color.r, color.g, color.b, 0.9 * alpha), 7.5 * alpha)
			draw_arc(Vector2.ZERO, r * 0.92, angle - arc_span * 0.8, angle + arc_span * 0.8, 22, Color(1.0, 1.0, 1.0, 0.95 * core_alpha), 3.4 * alpha)
			draw_arc(Vector2.ZERO, r * 1.1, angle - arc_span * 0.65, angle + arc_span * 0.65, 18, Color(color.r, color.g, color.b, 0.45 * alpha), 2.2 * alpha)
		"line_slash":
			draw_line(Vector2.ZERO, end_offset, Color(color.r, color.g, color.b, 0.85 * alpha), max_radius * 0.35 * alpha)
			draw_line(Vector2.ZERO, end_offset, Color(1.0, 1.0, 1.0, 0.95 * alpha), maxf(2.0, max_radius * 0.14 * alpha))
			draw_circle(Vector2.ZERO, 16.0 * alpha, Color(color.r, color.g, color.b, 0.6 * alpha))
			draw_circle(end_offset, 24.0 * alpha, Color(1.0, 1.0, 1.0, 0.75 * alpha))
		"lightning":
			if _bolt_points.size() >= 2:
				for i in _bolt_points.size() - 1:
					draw_line(_bolt_points[i], _bolt_points[i + 1], Color(color.r, color.g, color.b, 0.9 * alpha), 5.0 * alpha)
					draw_line(_bolt_points[i], _bolt_points[i + 1], Color(1.0, 1.0, 1.0, 0.98 * alpha), 2.0 * alpha)
			draw_arc(end_offset, lerpf(6.0, 32.0, _progress), 0.0, TAU, 16, Color(color.r, color.g, color.b, 0.85 * alpha), 2.5 * alpha)
		"sky_beam":
			var w := lerpf(max_radius * 0.75, 4.0, _progress)
			var beam_h := 240.0 * clampf(1.2 - _progress * 0.5, 0.3, 1.0)
			draw_line(Vector2(0, -beam_h), Vector2.ZERO, Color(color.r, color.g, color.b, 0.7 * alpha), w)
			draw_line(Vector2(0, -beam_h), Vector2.ZERO, Color(1.0, 1.0, 1.0, 0.9 * core_alpha), maxf(2.0, w * 0.38))
			var ring_r := lerpf(8.0, max_radius, ease(_progress, 0.35))
			draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 24, Color(color.r, color.g, color.b, 0.9 * alpha), 3.5 * alpha)
		"nova":
			var r := lerpf(10.0, max_radius, ease(_progress, 0.3))
			draw_circle(Vector2.ZERO, r * 0.65, Color(color.r, color.g, color.b, 0.24 * alpha))
			draw_circle(Vector2.ZERO, r * 0.32, Color(1.0, 1.0, 1.0, 0.5 * core_alpha))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(color.r, color.g, color.b, 0.95 * alpha), 5.0 * alpha)
			draw_arc(Vector2.ZERO, r * 0.72, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.85 * alpha), 2.5 * alpha)
			for ray_ang in _rays:
				var p1 := Vector2.RIGHT.rotated(ray_ang) * (r * 0.25)
				var p2 := Vector2.RIGHT.rotated(ray_ang) * (r * 1.15)
				draw_line(p1, p2, Color(1.0, 1.0, 1.0, 0.65 * core_alpha), 2.2 * alpha)
		_:
			var r := lerpf(8.0, max_radius, ease(_progress, 0.35))
			draw_circle(Vector2.ZERO, r * 0.7, Color(color.r, color.g, color.b, 0.26 * alpha))
			draw_circle(Vector2.ZERO, r * 0.3, Color(1.0, 1.0, 1.0, 0.55 * core_alpha))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.95 * alpha), 4.0 * alpha)
			draw_arc(Vector2.ZERO, r * 0.58, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.75 * core_alpha), 2.0 * alpha)
