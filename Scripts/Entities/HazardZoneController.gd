extends Node2D
## Zonas de efeito no chão: chamas contínuas, vórtice de lâminas, santuário de cura e minas.

var radius: float = 80.0
var damage_per_tick: float = 12.0
var duration: float = 3.0
var kind: String = "fire_pool"
var tint: Color = Color("#FF5722")
var heal_amount: float = 0.0
var follow_target: Node2D = null
var arena: Node2D

var _tick_timer: float = 0.1
var _phase: float = 0.0


func _process(delta: float) -> void:
	duration -= delta
	_phase += delta * 6.0
	if is_instance_valid(follow_target):
		global_position = follow_target.global_position

	queue_redraw()
	if duration <= 0.0:
		queue_free()
		return

	if arena == null:
		return

	if kind == "shock_mine":
		var enemies: Array[Node2D] = arena.get_enemies_in_radius(global_position, radius * 0.75)
		if not enemies.is_empty():
			get_node("/root/AudioManager").play_sfx("explosion", 0.1, -3.0)
			SkillExecutor.spawn_vfx(arena, global_position, tint, radius)
			for e in arena.get_enemies_in_radius(global_position, radius):
				e.take_damage(damage_per_tick, (e.global_position - global_position).normalized() * 190.0, false, tint)
			queue_free()
		return

	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = 0.45
		for e in arena.get_enemies_in_radius(global_position, radius):
			e.take_damage(damage_per_tick, Vector2.ZERO, false, tint)
		if kind == "sanctuary" and is_instance_valid(arena.player):
			if arena.player.global_position.distance_to(global_position) <= radius:
				get_node("/root/RunState").heal(heal_amount)


func _draw() -> void:
	var alpha := clampf(duration / 0.8, 0.22, 1.0)
	var pulse := 1.0 + sin(_phase * 1.3) * 0.04
	if kind == "shock_mine":
		draw_circle(Vector2.ZERO, 16.0, Color(tint.r, tint.g, tint.b, 0.22 * alpha))
		draw_circle(Vector2.ZERO, 9.0, Color(tint.r, tint.g, tint.b, 0.9 * alpha))
		draw_circle(Vector2.ZERO, 4.0, Color(1.0, 1.0, 1.0, 0.95 * alpha))
		draw_arc(Vector2.ZERO, 15.0 + sin(_phase) * 3.0, _phase, _phase + PI * 1.4, 20, Color(0.85, 1.0, 1.0, 0.85 * alpha), 2.4)
		return

	draw_circle(Vector2.ZERO, radius * pulse, Color(tint.r, tint.g, tint.b, 0.16 * alpha))
	draw_circle(Vector2.ZERO, radius * 0.62, Color(tint.r, tint.g, tint.b, 0.10 * alpha))
	draw_arc(Vector2.ZERO, radius * pulse, 0.0, TAU, 40, Color(tint.r, tint.g, tint.b, 0.85 * alpha), 3.0)
	draw_arc(Vector2.ZERO, radius * 0.78, _phase * 0.5, _phase * 0.5 + PI * 1.3, 28, Color(1.0, 1.0, 1.0, 0.45 * alpha), 2.0)

	if kind == "blade_vortex":
		for i in 4:
			var ang := _phase * 1.4 + TAU * float(i) / 4.0
			draw_arc(Vector2.ZERO, radius * 0.86, ang - 0.55, ang + 0.55, 14, Color(1.0, 1.0, 1.0, 0.8 * alpha), 3.2)
			draw_arc(Vector2.ZERO, radius * 0.62, ang - 0.35, ang + 0.35, 10, Color(tint.r, tint.g, tint.b, 0.75 * alpha), 2.5)
	elif kind == "sanctuary":
		for i in 6:
			var ang := (_phase * 0.25) + TAU * float(i) / 6.0
			var next_ang := (_phase * 0.25) + TAU * float((i + 2) % 6) / 6.0
			draw_line(Vector2.RIGHT.rotated(ang) * radius * 0.75, Vector2.RIGHT.rotated(next_ang) * radius * 0.75, Color(1.0, 0.95, 1.0, 0.32 * alpha), 1.6)
	elif kind == "fire_pool":
		for i in 5:
			var ang := _phase * 0.45 + TAU * float(i) / 5.0
			var ember_pos := Vector2.RIGHT.rotated(ang) * (radius * (0.35 + 0.3 * sin(_phase + float(i))))
			draw_circle(ember_pos, 5.5, Color(1.0, 0.85, 0.35, 0.45 * alpha))
