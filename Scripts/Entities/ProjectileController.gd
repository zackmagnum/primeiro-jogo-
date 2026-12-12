extends Node3D
## Projétil 3D reutilizável para ataques do jogador, inimigos e chefes.
## Velocidade/knockback chegam em "px" (unidades do equilíbrio original) e são convertidos para metros.

const STYLE_FIREBALL := 0
const STYLE_SHURIKEN := 2
const STYLE_STAR := 3
const STYLE_KI := 4
const STYLE_LASER := 5
const STYLE_ENEMY_ORB := 6
const STYLE_BOSS_ORB := 7
const STYLE_KUNAI := 8

var direction: Vector3 = Vector3.RIGHT
var speed: float = 420.0 # px/s
var damage: float = 20.0
var sprite_col: int = 0
var tint: Color = Color.WHITE
var lifetime: float = 1.0
var pierce: int = 1
var visual_scale: float = 1.4
var knockback: float = 95.0 # px
var homing: bool = false
var from_player: bool = true
var explode_radius: float = 0.0 # metros
var explode_clusters: int = 0
var arena: Node3D

var _hit_ids: Dictionary = {}
var _candidates: Array[Node3D] = []
var _visual: Node3D
var _spinner: Node3D
var _speed_m: float = 10.0
var _hit_r: float = 0.5


func _ready() -> void:
	_speed_m = speed * GameConst.U
	_hit_r = (20.0 * visual_scale) * GameConst.U if from_player else (18.0 * GameConst.U + 0.1 * visual_scale)
	position.y = GameConst.PROJECTILE_HEIGHT
	_build_visual()
	_orient()


func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var s := visual_scale
	match sprite_col:
		STYLE_SHURIKEN:
			_spinner = _mesh_node(ModelFactory.get_static("item:shuriken"), null, Vector3.ONE * (0.9 + s * 0.35))
			_add_tail(0.18 * s, 0.7 * s, 0.35)
		STYLE_KUNAI:
			_mesh_node(ModelFactory.get_static("item:kunai"), null, Vector3.ONE * (0.8 + s * 0.3))
			_add_tail(0.12 * s, 0.8 * s, 0.5)
		STYLE_KI:
			var ki := _mesh_node(ModelFactory.unit_sphere(10), ModelFactory.additive_material(tint, 0.85), Vector3(0.75 * s, 0.25 * s, 0.32 * s))
			ki.position.z = 0.05
			_mesh_node(ModelFactory.unit_sphere(10), ModelFactory.emissive_material(tint.lerp(Color.WHITE, 0.5), 1.4), Vector3(0.45 * s, 0.12 * s, 0.16 * s))
			_add_tail(0.4 * s, 0.6 * s, 0.4)
		STYLE_LASER:
			_mesh_node(ModelFactory.unit_sphere(8), ModelFactory.emissive_material(tint.lerp(Color.WHITE, 0.45), 1.6), Vector3(0.1 * s, 0.1 * s, 0.55 * s))
			_mesh_node(ModelFactory.unit_sphere(8), ModelFactory.additive_material(tint, 0.7), Vector3(0.24 * s, 0.24 * s, 0.8 * s))
		STYLE_STAR:
			_spinner = _mesh_node(ModelFactory.get_static("item:xp"), null, Vector3.ONE * 0.75 * s)
			_mesh_node(ModelFactory.unit_sphere(10), ModelFactory.additive_material(tint, 0.6), Vector3.ONE * 0.45 * s)
			_add_tail(0.25 * s, 0.9 * s, 0.45)
		STYLE_BOSS_ORB:
			_mesh_node(ModelFactory.unit_sphere(10), ModelFactory.emissive_material(tint.lerp(Color.WHITE, 0.35), 1.5), Vector3.ONE * 0.26 * s)
			_mesh_node(ModelFactory.unit_sphere(10), ModelFactory.additive_material(tint, 0.65), Vector3.ONE * 0.48 * s)
			_add_tail(0.3 * s, 0.7 * s, 0.4)
		STYLE_ENEMY_ORB:
			_mesh_node(ModelFactory.unit_sphere(10), ModelFactory.emissive_material(tint.lerp(Color.WHITE, 0.3), 1.4), Vector3.ONE * 0.2 * s)
			_mesh_node(ModelFactory.unit_sphere(10), ModelFactory.additive_material(tint, 0.6), Vector3.ONE * 0.38 * s)
			_add_tail(0.22 * s, 0.6 * s, 0.35)
		_:
			_mesh_node(ModelFactory.unit_sphere(10), ModelFactory.emissive_material(tint.lerp(Color("#FFE082"), 0.35), 1.7), Vector3.ONE * 0.24 * s)
			_mesh_node(ModelFactory.unit_sphere(10), ModelFactory.additive_material(tint, 0.7), Vector3.ONE * 0.44 * s)
			_add_tail(0.34 * s, 0.9 * s, 0.5)


func _mesh_node(mesh: Mesh, mat: Material, sc: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = sc
	_visual.add_child(mi)
	return mi


func _add_tail(width: float, length: float, alpha: float) -> void:
	var tail := _mesh_node(ModelFactory.unit_sphere(8), ModelFactory.additive_material(tint, alpha), Vector3(width, width * 0.8, length))
	tail.position.z = -length * 0.5


func _orient() -> void:
	if direction.length_squared() > 0.0001:
		_visual.rotation.y = GameConst.yaw_for(direction)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		_finish()
		return

	if homing and from_player and arena != null:
		var target: Node3D = arena.get_nearest_enemy(global_position, 6.5)
		if target != null and not _hit_ids.has(target.get_instance_id()):
			var desired := GameConst.flat(target.global_position - global_position).normalized()
			direction = direction.lerp(desired, minf(1.0, delta * 6.5)).normalized()
			_orient()

	position += direction * _speed_m * delta
	if _spinner != null:
		_spinner.rotation.y += delta * 20.0

	if arena == null:
		return
	if absf(position.x) > GameConst.ARENA_HALF.x + 6.0 or absf(position.z) > GameConst.ARENA_HALF.y + 6.0:
		queue_free()
		return

	if from_player:
		var ground := Vector3(position.x, 0.0, position.z)
		for enemy in arena.get_enemies_in_radius(ground, _hit_r + 0.35, _candidates):
			var eid: int = enemy.get_instance_id()
			if _hit_ids.has(eid):
				continue
			var er: float = float(enemy.hit_radius)
			if GameConst.flat(enemy.global_position - ground).length_squared() > (_hit_r + er) * (_hit_r + er):
				continue
			_hit_ids[eid] = true
			if explode_radius > 0.0:
				_trigger_explosion()
				queue_free()
				return
			enemy.take_damage(damage, direction * knockback * GameConst.U, false, tint)
			SkillExecutor.spawn_vfx(arena, enemy.global_position, tint, 0.45, "hit", GameConst.angle_of(direction))
			pierce -= 1
			if pierce <= 0:
				queue_free()
				return
	else:
		var pl = arena.player
		if is_instance_valid(pl):
			var d_sq := GameConst.flat(pl.global_position - position).length_squared()
			if d_sq <= (_hit_r + 0.3) * (_hit_r + 0.3):
				SkillExecutor.spawn_vfx(arena, Vector3(position.x, 0, position.z), tint, 0.55, "hit")
				pl.take_damage(damage)
				queue_free()


func _finish() -> void:
	if explode_radius > 0.0:
		_trigger_explosion()
	queue_free()


func _trigger_explosion() -> void:
	if arena == null:
		return
	var ground := Vector3(position.x, 0.0, position.z)
	AudioManager.play_sfx("explosion", 0.09, -2.0)
	SkillExecutor.spawn_vfx(arena, ground, tint, explode_radius, "nova")
	arena.add_screen_shake(0.35)
	for enemy in arena.get_enemies_in_radius(ground, explode_radius):
		var push := GameConst.flat(enemy.global_position - ground).normalized() * 5.0
		enemy.take_damage(damage, push, false, tint)
		if enemy.has_method("apply_burn"):
			enemy.apply_burn(damage * 0.25, 3.0)

	if explode_clusters > 0:
		for i in explode_clusters:
			var d := GameConst.dir_from_angle(TAU * float(i) / float(explode_clusters))
			var sub: Node3D = SkillExecutor.spawn_proj(arena, ground, d, 320.0, damage * 0.55, STYLE_FIREBALL, Color("#FFAB00"), 0.45, 2, 1.15)
			sub.set("_hit_ids", _hit_ids.duplicate())
