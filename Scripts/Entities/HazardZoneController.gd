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
	var alpha := clampf(duration / 0.8, 0.2, 1.0)
	if kind == "shock_mine":
		draw_circle(Vector2.ZERO, 10.0, Color(tint.r, tint.g, tint.b, 0.85 * alpha))
		draw_arc(Vector2.ZERO, 14.0 + sin(_phase) * 2.5, 0.0, TAU, 20, Color(1, 1, 1, 0.7 * alpha), 2.0)
		return

	draw_circle(Vector2.ZERO, radius, Color(tint.r, tint.g, tint.b, 0.18 * alpha))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(tint.r, tint.g, tint.b, 0.75 * alpha), 2.5)
	if kind == "blade_vortex":
		for i in 4:
			var ang := _phase + TAU * float(i) / 4.0
			draw_line(Vector2.ZERO, Vector2.RIGHT.rotated(ang) * radius, Color(1, 1, 1, 0.5 * alpha), 2.0)
