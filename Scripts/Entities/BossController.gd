extends Node3D
## Chefes 3D (a cada 5 ondas) com 4 estilos (oni, valkyrie, shogun, dragon): entrada cinematográfica,
## telegráficos no chão, investidas, rajadas radiais, ondas de choque e fase de fúria abaixo de 45% de vida.

signal hp_changed(current: float, maximum: float)

const PICKUP_SCENE := preload("res://Scenes/Gameplay/Pickup.tscn")
const PROJ_SCENE := preload("res://Scenes/Gameplay/Projectile.tscn")
const U := GameConst.U
const INTRO_TIME := 1.1

var boss_data: Dictionary = {}
var arena: Node3D
var pattern_type: String = "oni"
var is_boss: bool = true
var is_elite: bool = false
var spawning: bool = true
var hit_radius: float = 1.0
var bar_timer: float = 0.0
var bar_height: float = 4.0

var max_hp: float = 800.0
var hp: float = 800.0
var move_speed: float = 110.0 # px/s
var damage: float = 22.0
var xp_reward: int = 160
var coin_reward: int = 45

var rig: CharacterRig
var _pattern_timer: float = 2.0
var _pattern_step: int = 0
var _dash_timer: float = 0.0
var _dash_vel: Vector3 = Vector3.ZERO # m/s
var _telegraph_timer: float = 0.0
var _telegraph_len: float = 0.55
var _pending_action: String = ""
var _contact_cd: float = 0.0
var _is_dead: bool = false
var _enraged: bool = false
var _spiral_angle: float = 0.0
var _intro_t: float = INTRO_TIME
var _accent: Color = Color("#FF1744")
var _model_scale: float = 2.0
var _telegraph: MeshInstance3D
var _enrage_ring: MeshInstance3D
var _enrage_fx: CPUParticles3D
var _knock: Vector3 = Vector3.ZERO


func setup(bdata: Dictionary, wave_num: int, arena_ref: Node3D) -> void:
	boss_data = bdata
	arena = arena_ref
	pattern_type = str(bdata.get("pattern", "oni"))
	var diff: Dictionary = GameData.DIFFICULTIES[RunState.difficulty_id]
	var cycle := 1.0 + float(maxi(0, wave_num - 5)) * 0.13

	max_hp = float(bdata["hp"]) * cycle * float(diff["hp_mult"])
	hp = max_hp
	move_speed = float(bdata["speed"]) * float(diff["speed_mult"])
	damage = float(bdata["damage"]) * float(diff["dmg_mult"])
	xp_reward = int(bdata["xp"])
	coin_reward = int(bdata["coins"])
	_accent = bdata.get("accent", Color("#FF1744"))


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	rig = ModelFactory.create_rig("boss:" + str(boss_data.get("id", "kuro_oni")))
	add_child(rig)
	_model_scale = float(boss_data.get("scale", 2.3)) * 0.85
	rig.set_base_scale(_model_scale)
	rig.set_cast_shadows(arena == null or bool(arena.high_quality))
	hit_radius = maxf(0.8, rig.radius * _model_scale)
	bar_height = (rig.height + rig.hover) * _model_scale + 0.4

	_enrage_ring = Fx.ring(hit_radius + 0.6, _accent, 1)
	_enrage_ring.visible = false
	add_child(_enrage_ring)
	_enrage_fx = Fx.emitter(_accent, 26, 0.8, Vector3(hit_radius, 0.3, hit_radius), Vector3(0, 2.6, 0), 0.3)
	_enrage_fx.position.y = 0.4
	_enrage_fx.emitting = false
	add_child(_enrage_fx)

	_telegraph = Fx.ring(3.0, _accent, 3)
	_telegraph.visible = false
	add_child(_telegraph)

	# Entrada: desce do céu.
	rig.position.y = 9.0
	var warn := Fx.ring(hit_radius * 2.2, _accent, 3)
	add_child(warn)
	var tw := warn.create_tween()
	tw.tween_method(func(v: float) -> void: Fx.ring_param(warn, "progress", v), 0.0, 1.0, INTRO_TIME * 0.8)
	tw.tween_callback(warn.queue_free)
	hp_changed.emit(hp, max_hp)


func _physics_process(delta: float) -> void:
	if _is_dead or arena == null or not is_instance_valid(arena.player):
		return

	var player: Node3D = arena.player
	var to_p := GameConst.flat(player.global_position - global_position)
	var dist_m := to_p.length()
	var dir := to_p / dist_m if dist_m > 0.01 else Vector3.RIGHT

	if _intro_t > 0.0:
		_intro_t -= delta
		var k := 1.0 - clampf(_intro_t / (INTRO_TIME * 0.8), 0.0, 1.0)
		rig.position.y = 9.0 * (1.0 - k * k)
		rig.face(dir)
		if k >= 1.0 and spawning:
			spawning = false
			rig.position.y = 0.0
			arena.add_screen_shake(0.9)
			AudioManager.play_sfx("explosion", 0.0, 1.0)
			SkillExecutor.spawn_vfx(arena, global_position, _accent, 4.5, "nova")
			Fx.burst(arena.entities, global_position + Vector3(0, 0.3, 0), Color(0.75, 0.7, 0.65, 0.8), 26, 7.0, 0.7, 0.45, -6.0, 70.0)
			if dist_m < hit_radius + 2.2:
				player.take_damage(damage * 0.6)
		return
	spawning = false

	_contact_cd = maxf(0.0, _contact_cd - delta)
	_spiral_angle += delta * 2.2
	bar_timer = 1.0

	if not _enraged and hp <= max_hp * 0.45:
		_enraged = true
		move_speed *= 1.16
		AudioManager.play_sfx("boss_warning", 0.04, 1.0)
		SkillExecutor.spawn_vfx(arena, global_position, _accent, 150.0 * U, "nova")
		arena.spawn_floating_text(global_position + Vector3(0, bar_height + 0.4, 0), "MODO FÚRIA!", Color("#FF5252"), true)
		arena.add_screen_shake(0.7)
		_enrage_ring.visible = true
		_enrage_fx.emitting = true
		rig.set_overlay(ModelFactory.overlay_material(Color(1.0, 0.15, 0.1, 0.16)))
		rig.anim_speed = 1.3

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		var t := 1.0 - clampf(_telegraph_timer / _telegraph_len, 0.0, 1.0)
		Fx.ring_param(_telegraph, "progress", t)
		rig.face(dir)
		rig.move_amount = 0.0
		_apply_motion(Vector3.ZERO, delta)
		if int(_telegraph_timer * 18.0) % 2 == 0:
			rig.flash(0.03, Color(1.0, 0.5, 0.45, 0.45))
		if _telegraph_timer <= 0.0:
			_telegraph.visible = false
			_execute_boss_pattern(dir)
		return

	if _dash_timer > 0.0:
		_dash_timer -= delta
		_apply_motion(_dash_vel, delta)
		rig.move_amount = 1.0
		rig.face(_dash_vel)
		if arena.high_quality and Engine.get_physics_frames() % 3 == 0:
			Fx.burst(arena.entities, global_position + Vector3(0, 0.3, 0), _accent, 3, 2.0, 0.35, 0.3, 0.0)
	else:
		var keep_dist := hit_radius + 0.6
		var v := dir * move_speed * U if dist_m > keep_dist else Vector3.ZERO
		_apply_motion(v, delta)
		rig.move_amount = 0.85 if v != Vector3.ZERO else 0.0
		rig.face(dir)

	_pattern_timer -= delta
	if _pattern_timer <= 0.0:
		_start_next_pattern()

	if dist_m < hit_radius + 0.42 + 0.2 and _contact_cd <= 0.0:
		_contact_cd = 0.85
		rig.play_attack("swing", 0.3)
		player.take_damage(damage)


func _apply_motion(v: Vector3, delta: float) -> void:
	var pos := global_position + (v + _knock) * delta
	_knock = _knock.lerp(Vector3.ZERO, minf(1.0, delta * 8.0))
	pos = arena.resolve_obstacles(pos, hit_radius * 0.8)
	pos = arena.clamp_to_arena(pos)
	pos.y = 0.0
	global_position = pos


func _slam_radius() -> float:
	return (175.0 if pattern_type == "dragon" else 160.0) * U


func _start_next_pattern() -> void:
	_pattern_step = (_pattern_step + 1) % 3
	_telegraph_len = 0.5 if _enraged else 0.65
	_telegraph_timer = _telegraph_len
	var cd_scale := 0.78 if _enraged else 1.0
	match _pattern_step:
		0:
			_pending_action = "radial_volley"
			_pattern_timer = 2.5 * cd_scale
			Fx.set_ring_radius(_telegraph, hit_radius + 1.4)
		1:
			_pending_action = "dash_charge"
			_pattern_timer = 2.3 * cd_scale
			Fx.set_ring_radius(_telegraph, hit_radius + 0.9)
		2:
			_pending_action = "shockwave_slam"
			_pattern_timer = 2.9 * cd_scale
			Fx.set_ring_radius(_telegraph, _slam_radius())
	Fx.ring_param(_telegraph, "progress", 0.0)
	_telegraph.visible = true
	rig.play_attack("cast", _telegraph_len)


func _execute_boss_pattern(dir: Vector3) -> void:
	match _pending_action:
		"radial_volley":
			rig.play_attack("cast", 0.35)
			AudioManager.play_sfx("fireball", 0.05, 0.0)
			var count := 10
			match pattern_type:
				"oni": count = 12 if _enraged else 10
				"valkyrie": count = 16 if _enraged else 12
				"shogun": count = 18 if _enraged else 14
				"dragon": count = 20 if _enraged else 16
			var base_ang := GameConst.angle_of(dir) + _spiral_angle
			for i in count:
				var d := GameConst.dir_from_angle(base_ang + TAU * float(i) / float(count))
				_spawn_boss_orb(d, 265.0 if pattern_type == "dragon" else 250.0, _accent)
			if pattern_type == "dragon":
				for i in 8:
					var d2 := GameConst.dir_from_angle(base_ang + 0.22 + TAU * float(i) / 8.0)
					_spawn_boss_orb(d2, 340.0, Color("#80D8FF"))
			SkillExecutor.spawn_vfx(arena, global_position, _accent, hit_radius + 1.2, "burst")
		"dash_charge":
			rig.play_attack("punch", 0.4)
			AudioManager.play_sfx("dash", 0.05, 2.0)
			_dash_vel = dir * (510.0 if _enraged else 460.0) * U
			_dash_timer = 0.45
			SkillExecutor.spawn_vfx(arena, global_position, _accent, 2.0, "slash", GameConst.angle_of(dir))
			if pattern_type in ["shogun", "dragon"]:
				for off in [-0.35, 0.35]:
					_spawn_boss_orb(GameConst.rotate_dir(dir, off), 310.0, _accent)
		"shockwave_slam":
			rig.play_attack("swing", 0.35)
			rig.play_hop(0.6, 0.3)
			AudioManager.play_sfx("explosion", 0.05, 1.0)
			var slam_r := _slam_radius()
			SkillExecutor.spawn_vfx(arena, global_position, _accent, slam_r, "nova")
			Fx.burst(arena.entities, global_position + Vector3(0, 0.3, 0), Color(0.8, 0.75, 0.7, 0.8), 18, 6.0, 0.6, 0.4, -6.0, 70.0)
			arena.add_screen_shake(0.75)
			if GameConst.flat(arena.player.global_position - global_position).length() <= slam_r:
				arena.player.take_damage(damage * 1.15)
			if pattern_type != "oni":
				var fan := [-0.45, -0.22, 0.0, 0.22, 0.45] if (pattern_type == "dragon" or _enraged) else [-0.3, 0.0, 0.3]
				for k in fan:
					_spawn_boss_orb(GameConst.rotate_dir(dir, k), 315.0, _accent)


func _spawn_boss_orb(dir: Vector3, spd: float, tint: Color) -> void:
	var p := PROJ_SCENE.instantiate()
	var start := global_position + dir * (hit_radius + 0.2)
	p.position = Vector3(start.x, 0.0, start.z)
	p.direction = dir
	p.speed = spd
	p.damage = damage * 0.85
	p.sprite_col = 7
	p.tint = tint
	p.lifetime = 3.2
	p.visual_scale = 1.65
	p.from_player = false
	p.arena = arena
	arena.add_entity(p)


func apply_burn(_dps: float, _duration: float) -> void:
	pass


func apply_stun(_duration: float) -> void:
	pass


func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO, force_crit: bool = false, tint: Color = Color.WHITE, is_dot: bool = false) -> void:
	if _is_dead or _intro_t > 0.0:
		return
	var is_crit := force_crit or (not is_dot and randf() < RunState.crit_chance)
	var final_dmg := amount * (RunState.crit_damage_mult if is_crit else 1.0)
	hp = maxf(0.0, hp - final_dmg)
	hp_changed.emit(hp, max_hp)

	_knock += GameConst.flat(knockback) * 0.12
	if not is_dot:
		rig.flash(0.08)
	if arena != null:
		var jitter := Vector3(randf_range(-0.5, 0.5), 0, 0)
		arena.spawn_floating_text(global_position + Vector3(0, bar_height, 0) + jitter, "%d" % int(roundf(final_dmg)), (Color("#FFD740") if is_crit else tint), is_crit)
	if not is_dot:
		AudioManager.play_sfx("hit", 0.1, -6.0)

	if hp <= 0.0:
		_die()


func _die() -> void:
	_is_dead = true
	spawning = false
	remove_from_group("enemies")
	remove_from_group("bosses")
	if arena != null and arena.has_method("unregister_enemy"):
		arena.unregister_enemy(self)
	set_physics_process(false)
	_telegraph.visible = false
	_enrage_fx.emitting = false
	_enrage_ring.visible = false
	RunState.kills += 1
	RunState.bosses_killed += 1
	AudioManager.play_sfx("explosion", 0.0, 2.0)
	SkillExecutor.spawn_vfx(arena, global_position, Color("#FFD740"), 175.0 * U, "nova")
	SkillExecutor.spawn_vfx(arena, global_position, Color("#FF4081"), 110.0 * U, "burst")
	SkillExecutor.spawn_vfx(arena, global_position, _accent, 3.0, "sky_beam")
	arena.add_screen_shake(1.2)
	arena.hit_stop(0.35, 0.12)

	for i in 8:
		var a := TAU * float(i) / 8.0
		var xp_p := PICKUP_SCENE.instantiate()
		xp_p.position = global_position + GameConst.dir_from_angle(a) * 0.8
		xp_p.kind = "xp_big"
		xp_p.value = int(float(xp_reward) / 8.0)
		xp_p.arena = arena
		arena.add_pickup(xp_p)

		var coin_p := PICKUP_SCENE.instantiate()
		coin_p.position = global_position + GameConst.dir_from_angle(a + 0.3) * 0.95
		coin_p.kind = "coin"
		coin_p.value = int(float(coin_reward) / 8.0)
		coin_p.arena = arena
		arena.add_pickup(coin_p)

	rig.set_overlay(null)
	rig.play_death()
	await rig.death_finished
	queue_free()
