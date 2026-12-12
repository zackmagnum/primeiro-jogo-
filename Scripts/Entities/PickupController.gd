extends Node3D
## Cristais de XP, Moedas Anime e Onigiri de Cura (3D), atraídos para o jogador.

var kind: String = "xp"
var value: int = 10
var arena: Node3D
var _bob_phase: float = 0.0
var _magnetized: bool = false
var _collected: bool = false
var _mesh: MeshInstance3D
var _pop_vel: Vector3 = Vector3.ZERO
var _height: float = 0.5


func _ready() -> void:
	add_to_group("pickups")
	_bob_phase = randf() * TAU
	_mesh = MeshInstance3D.new()
	_mesh.mesh = ModelFactory.get_static("item:" + kind)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	var shadow := MeshInstance3D.new()
	shadow.mesh = ModelFactory.ground_quad()
	shadow.material_override = ModelFactory.blob_shadow_material()
	shadow.scale = Vector3(0.45, 1.0, 0.45)
	shadow.position.y = 0.025
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	if kind == "heal":
		_mesh.scale = Vector3.ONE * 1.15
	# Pequeno "pulo" ao surgir, espalhando o loot.
	_pop_vel = Vector3(randf_range(-1.2, 1.2), 4.2, randf_range(-1.2, 1.2))
	_height = 0.1


func _physics_process(delta: float) -> void:
	if _collected or not is_instance_valid(arena) or not is_instance_valid(arena.player) or RunState.hp <= 0.0:
		return

	_bob_phase += delta * 4.0
	if _pop_vel.y > -8.0 and _height > 0.0:
		_pop_vel.y -= 16.0 * delta
		_height = maxf(0.0, _height + _pop_vel.y * delta)
		position.x += _pop_vel.x * delta
		position.z += _pop_vel.z * delta
		if _height <= 0.0:
			_pop_vel = Vector3.ZERO
	_mesh.position.y = 0.45 + _height + sin(_bob_phase) * 0.08
	_mesh.rotation.y += delta * (2.0 if kind != "coin" else 4.0)

	var p_pos: Vector3 = arena.player.global_position
	var to_p := GameConst.flat(p_pos - global_position)
	var dist := to_p.length()
	var pick_r: float = RunState.pickup_radius * GameConst.U
	if not _magnetized and dist <= pick_r:
		_magnetized = true

	if _magnetized:
		var spd := 13.0 + maxf(0.0, 6.0 - dist) * 2.0
		var step := minf(dist, spd * delta)
		if dist > 0.001:
			position += to_p / dist * step
		dist -= step

	if dist <= 0.6:
		collect_now()


func collect_now() -> void:
	if _collected or not is_instance_valid(arena) or not is_instance_valid(arena.player) or RunState.hp <= 0.0:
		return
	_collected = true
	remove_from_group("pickups")
	var player = arena.player
	match kind:
		"xp", "xp_big":
			player.collect_xp(float(value))
		"coin":
			RunState.run_coins += value
			AudioManager.play_sfx("coin", 0.08, -6.0)
			arena.spawn_floating_text(global_position + Vector3(0, 1.0, 0), "+%d" % value, Color("#FFD54F"))
		"heal":
			var healed := RunState.heal(float(value))
			AudioManager.play_sfx("heal", 0.05, -2.0)
			if healed > 0.5:
				arena.spawn_floating_text(global_position + Vector3(0, 1.2, 0), "+%d HP" % int(roundf(healed)), Color("#69F0AE"))
				Fx.burst(arena.entities, global_position + Vector3(0, 0.8, 0), Color("#69F0AE"), 10, 3.0, 0.5, 0.25, 2.0)
	queue_free()
