extends Node2D
## Projétil reutilizável para ataques do jogador e inimigos/chefes.

@onready var sprite: Sprite2D = $Sprite2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 420.0
var damage: float = 20.0
var sprite_col: int = 0
var sprite_row: int = 0
var tint: Color = Color.WHITE
var lifetime: float = 1.0
var pierce: int = 1
var visual_scale: float = 1.4
var knockback: float = 95.0
var homing: bool = false
var from_player: bool = true
var explode_radius: float = 0.0
var explode_clusters: int = 0
var arena: Node2D

var _hit_ids: Dictionary = {}
var _trail: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	z_index = 14
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tex := SpriteFactory.get_projectile_texture(sprite_col, sprite_row)
	sprite.texture = tex
	sprite.modulate = tint.lerp(Color.WHITE, 0.22)
	var sc_adj := visual_scale * (16.0 / maxf(16.0, float(tex.region.size.x))) * 1.15
	sprite.scale = Vector2(sc_adj, sc_adj)
	rotation = direction.angle()
	_trail.append(global_position)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		_finish()
		return

	if homing and from_player and arena != null:
		var target: Node2D = arena.get_nearest_enemy(global_position, 260.0)
		if target != null and not _hit_ids.has(target.get_instance_id()):
			var desired: Vector2 = (target.global_position - global_position).normalized()
			direction = direction.lerp(desired, delta * 6.5).normalized()

	global_position += direction * speed * delta
	_trail.append(global_position)
	if _trail.size() > 6:
		_trail.remove_at(0)
	queue_redraw()
	if sprite_col == 2: # Shuriken gira
		sprite.rotation += delta * 18.0
	else:
		rotation = direction.angle()

	if arena == null:
		return

	if from_player:
		for enemy in arena.get_enemies_in_radius(global_position, 20.0 * visual_scale):
			var eid: int = enemy.get_instance_id()
			if _hit_ids.has(eid):
				continue
			_hit_ids[eid] = true
			if explode_radius > 0.0:
				_trigger_explosion()
				queue_free()
				return
			enemy.take_damage(damage, direction * knockback, false, tint)
			SkillExecutor.spawn_vfx(arena, enemy.global_position, tint, 18.0, "hit", direction.angle())
			pierce -= 1
			if pierce <= 0:
				queue_free()
				return
	else:
		if is_instance_valid(arena.player):
			if global_position.distance_squared_to(arena.player.global_position) <= 18.0 * 18.0:
				SkillExecutor.spawn_vfx(arena, global_position, tint, 22.0, "hit")
				arena.player.take_damage(damage)
				queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 9.0 * visual_scale, Color(tint.r, tint.g, tint.b, 0.22))
	if _trail.size() >= 2:
		for i in _trail.size() - 1:
			var frac := float(i + 1) / float(_trail.size())
			var p1 := to_local(_trail[i])
			var p2 := to_local(_trail[i + 1])
			draw_line(p1, p2, Color(tint.r, tint.g, tint.b, 0.48 * frac), 3.4 * visual_scale * frac)


func _finish() -> void:
	if explode_radius > 0.0:
		_trigger_explosion()
	queue_free()


func _trigger_explosion() -> void:
	if arena == null:
		return
	get_node("/root/AudioManager").play_sfx("explosion", 0.09, -2.0)
	SkillExecutor.spawn_vfx(arena, global_position, tint, explode_radius, "nova")
	if is_instance_valid(arena.player) and arena.player.has_method("add_screen_shake"):
		arena.player.add_screen_shake(4.5)
	for enemy in arena.get_enemies_in_radius(global_position, explode_radius):
		var push: Vector2 = (enemy.global_position - global_position).normalized() * 200.0
		enemy.take_damage(damage, push, false, tint)
		if enemy.has_method("apply_burn"):
			enemy.apply_burn(damage * 0.25, 3.0)

	if explode_clusters > 0:
		for i in explode_clusters:
			var d := Vector2.RIGHT.rotated(TAU * float(i) / float(explode_clusters))
			var sub := SkillExecutor._spawn_proj(arena, global_position, d, 320.0, damage * 0.55, 0, Color("#FFAB00"), 0.45, 2, 1.15)
			sub._hit_ids = _hit_ids.duplicate()
