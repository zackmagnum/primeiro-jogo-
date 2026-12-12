extends Node3D
## Drone tático 3D de Kakazi que orbita o jogador e dispara lasers automaticamente.

var owner_player: Node3D
var arena: Node3D
var damage: float = 14.0
var duration: float = 7.0
var fire_interval: float = 0.42

var _fire_timer: float = 0.2
var _orbit_phase: float = 0.0
var _mesh: MeshInstance3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	_mesh.mesh = ModelFactory.get_static("item:drone")
	add_child(_mesh)
	var trail := Fx.emitter(Color("#00E5FF"), 8, 0.4, Vector3(0.1, 0.05, 0.1), Vector3(0, -0.6, 0), 0.16)
	add_child(trail)
	_orbit_phase = randf() * TAU


func _process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0 or not is_instance_valid(owner_player):
		SkillExecutor.spawn_vfx(arena, GameConst.flat(global_position), Color("#00E5FF"), 0.6, "burst")
		queue_free()
		return

	_orbit_phase += delta * 2.6
	var target_pos := owner_player.global_position + Vector3(cos(_orbit_phase) * 1.4, 2.1 + sin(_orbit_phase * 2.0) * 0.15, sin(_orbit_phase) * 1.4)
	global_position = global_position.lerp(target_pos, minf(1.0, delta * 8.0))
	_mesh.rotation.y += delta * 3.0

	_fire_timer -= delta
	if _fire_timer <= 0.0 and arena != null:
		var ground := GameConst.flat(global_position)
		var enemy: Node3D = arena.get_nearest_enemy(ground, 8.5)
		if enemy != null:
			_fire_timer = fire_interval
			var dir := GameConst.flat(enemy.global_position - ground).normalized()
			AudioManager.play_sfx("laser", 0.12, -9.0)
			SkillExecutor.spawn_proj(arena, ground, dir, 680.0, damage, 5, Color("#00E5FF"), 0.85, 1, 1.2)
