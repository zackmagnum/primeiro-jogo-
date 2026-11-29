extends Node2D
## Drone tático de Kakazi que orbita o jogador e dispara lasers automaticamente.

@onready var sprite: Sprite2D = $Sprite2D

var owner_player: Node2D
var arena: Node2D
var damage: float = 14.0
var duration: float = 7.0
var fire_interval: float = 0.42

var _fire_timer: float = 0.2
var _orbit_phase: float = 0.0
var _pulse: float = 0.0


func _ready() -> void:
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tex := SpriteFactory.get_projectile_texture(1, 1)
	sprite.texture = tex
	var sc := 1.75 * (16.0 / maxf(16.0, float(tex.region.size.x))) * 1.15
	sprite.scale = Vector2(sc, sc)
	_orbit_phase = randf() * TAU


func _process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0 or not is_instance_valid(owner_player):
		queue_free()
		return

	_pulse += delta * 7.0
	_orbit_phase += delta * 2.8
	var target_pos := owner_player.global_position + Vector2(cos(_orbit_phase) * 46.0, sin(_orbit_phase) * 30.0 - 22.0)
	global_position = global_position.lerp(target_pos, delta * 9.5)
	queue_redraw()

	_fire_timer -= delta
	if _fire_timer <= 0.0 and arena != null:
		var enemy: Node2D = arena.get_nearest_enemy(global_position, 340.0)
		if enemy != null:
			_fire_timer = fire_interval
			var dir: Vector2 = (enemy.global_position - global_position).normalized()
			get_node("/root/AudioManager").play_sfx("laser", 0.12, -8.0)
			SkillExecutor.spawn_vfx(arena, global_position + dir * 10.0, Color("#00E5FF"), 18.0, "hit", dir.angle())
			SkillExecutor._spawn_proj(arena, global_position, dir, 680.0, damage, 5, Color("#00E5FF"), 0.85, 1, 1.2)


func _draw() -> void:
	var r := 12.0 + sin(_pulse) * 2.0
	draw_circle(Vector2.ZERO, r, Color(0.0, 0.9, 1.0, 0.16))
	draw_arc(Vector2.ZERO, r, _orbit_phase, _orbit_phase + PI * 1.4, 16, Color(0.5, 0.98, 1.0, 0.72), 2.0)
