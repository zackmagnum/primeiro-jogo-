extends Node2D
## Drone tático do Cyber Cat que orbita o jogador e dispara lasers automaticamente.

@onready var sprite: Sprite2D = $Sprite2D

var owner_player: Node2D
var arena: Node2D
var damage: float = 14.0
var duration: float = 7.0
var fire_interval: float = 0.42

var _fire_timer: float = 0.2
var _orbit_phase: float = 0.0


func _ready() -> void:
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = SpriteFactory.get_projectile_texture(1, 1)
	sprite.scale = Vector2(1.6, 1.6)
	_orbit_phase = randf() * TAU


func _process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0 or not is_instance_valid(owner_player):
		queue_free()
		return

	_orbit_phase += delta * 2.6
	var target_pos := owner_player.global_position + Vector2(cos(_orbit_phase) * 44.0, sin(_orbit_phase) * 28.0 - 20.0)
	global_position = global_position.lerp(target_pos, delta * 9.0)

	_fire_timer -= delta
	if _fire_timer <= 0.0 and arena != null:
		var enemy: Node2D = arena.get_nearest_enemy(global_position, 320.0)
		if enemy != null:
			_fire_timer = fire_interval
			var dir: Vector2 = (enemy.global_position - global_position).normalized()
			get_node("/root/AudioManager").play_sfx("laser", 0.12, -8.0)
			SkillExecutor._spawn_proj(arena, global_position, dir, 660.0, damage, 5, Color("#00E5FF"), 0.85, 1, 1.15)
