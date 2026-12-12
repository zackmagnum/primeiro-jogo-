extends Node3D
## Monstros 3D com 14 arquétipos (melee, fast, swarm, ranged, tank, elite, charger, bomber,
## sniper, summoner, samurai, reaper, juggernaut, beam_caster), variantes Campeão Elite,
## animação de surgimento, telegráficos no chão e separação de horda.
## Distâncias de IA continuam em "px" (balanceamento original) e são convertidas com GameConst.U.

const PICKUP_SCENE := preload("res://Scenes/Gameplay/Pickup.tscn")
const PROJ_SCENE := preload("res://Scenes/Gameplay/Projectile.tscn")
const ENEMY_SCENE_PATH := "res://Scenes/Gameplay/Enemy.tscn"
const U := GameConst.U
const SPAWN_TIME := 0.5

var enemy_id: String = "slime_oni"
var ai_type: String = "melee"
var arena: Node3D
var is_elite: bool = false
var is_boss: bool = false
var spawning: bool = true
var hit_radius: float = 0.45
var bar_timer: float = 0.0
var bar_height: float = 2.0

var max_hp: float = 38.0
var hp: float = 38.0
var move_speed: float = 98.0 # px/s
var damage: float = 10.0
var xp_reward: int = 14
var coin_reward: int = 2

var rig: CharacterRig
var _knockback_vel: Vector3 = Vector3.ZERO # m/s
var _attack_cd: float = 0.0
var _burn_timer: float = 0.0
var _burn_dps: float = 0.0
var _burn_tick: float = 0.0
var _stun_timer: float = 0.0
var _is_dead: bool = false
var _state_timer: float = 0.0
var _dash_timer: float = 0.0
var _charge_dir: Vector3 = Vector3.RIGHT
var _fuse_active: bool = false
var _aim_locked: bool = false
var _slam_telegraph: bool = false
var _summon_count: int = 0
var _phase: float = 0.0
var _swarm_sign: float = 1.0
var _spawn_t: float = 0.0
var _cached_spark_col: Color = Color("#FFE082")
var _model_scale: float = 1.0
var _attack_style: String = "swing"

var _telegraph: MeshInstance3D
var _aim_line: MeshInstance3D
var _burn_fx: CPUParticles3D
var _stun_fx: Node3D
var _overlay_state: int = 0 # 0 nada, 1 stun, 2 alerta


func setup(eid: String, wave_num: int, arena_ref: Node3D) -> void:
	enemy_id = eid
	arena = arena_ref
	var edata: Dictionary = GameData.ENEMIES[eid]
	var diff: Dictionary = GameData.DIFFICULTIES[RunState.difficulty_id]
	var wave_hp_scale := 1.0 + float(wave_num - 1) * 0.20
	var wave_dmg_scale := 1.0 + float(wave_num - 1) * 0.10
	var wave_spd_scale := minf(1.45, 1.0 + float(wave_num - 1) * 0.028)

	ai_type = str(edata["ai"])
	max_hp = float(edata["hp"]) * wave_hp_scale * float(diff["hp_mult"])
	hp = max_hp
	move_speed = float(edata["speed"]) * wave_spd_scale * float(diff["speed_mult"])
	damage = float(edata["damage"]) * wave_dmg_scale * float(diff["dmg_mult"])
	xp_reward = int(edata["xp"]) + wave_num * 2
	coin_reward = int(edata["coins"])
	_swarm_sign = 1.0 if randf() < 0.5 else -1.0


func set_elite() -> void:
	is_elite = true
	max_hp *= 2.15
	hp = max_hp
	damage *= 1.25
	move_speed *= 1.08
	xp_reward = int(roundf(float(xp_reward) * 2.4))
	coin_reward = maxi(coin_reward + 3, int(roundf(float(coin_reward) * 2.5)))


func _ready() -> void:
	add_to_group("enemies")
	var edata: Dictionary = GameData.ENEMIES[enemy_id]
	rig = ModelFactory.create_rig("enemy:" + enemy_id)
	add_child(rig)
	_model_scale = float(edata.get("scale", 1.55)) / 1.55 * (1.24 if is_elite else 1.0)
	rig.set_base_scale(_model_scale)
	rig.set_cast_shadows(arena != null and bool(arena.high_quality) and (is_elite or ai_type in ["tank", "juggernaut"]))
	rig.anim_speed = randf_range(0.9, 1.1)
	hit_radius = maxf(0.32, rig.radius * _model_scale)
	bar_height = (rig.height + rig.hover) * _model_scale + 0.35

	match ai_type:
		"ranged", "elite", "sniper", "summoner", "beam_caster":
			_attack_style = "cast"
		"tank", "juggernaut", "fast":
			_attack_style = "punch"
		_:
			_attack_style = "swing"

	if is_elite:
		var ring := Fx.ring(hit_radius + 0.38, Color("#FFD740"), 1)
		add_child(ring)
		var glow := Fx.emitter(Color(1.0, 0.82, 0.3, 0.8), 8, 0.9, Vector3(hit_radius, 0.1, hit_radius), Vector3(0, 1.2, 0), 0.16)
		glow.position.y = 0.2
		add_child(glow)

	var spark_cfg := GameData.get_cosmetic_spark(str(SaveManager.data.get("equipped_spark", "spark_default")))
	_cached_spark_col = spark_cfg["color"]

	# Surge do chão.
	_spawn_t = SPAWN_TIME
	rig.position.y = -rig.height * _model_scale
	if arena != null:
		SkillExecutor.spawn_vfx(arena, position, Color("#B388FF") if not is_elite else Color("#FFD740"), hit_radius * 2.2, "spawn")


func _physics_process(delta: float) -> void:
	if _is_dead or arena == null or not is_instance_valid(arena.player):
		return

	bar_timer = maxf(0.0, bar_timer - delta)
	if _spawn_t > 0.0:
		_spawn_t -= delta
		var k := 1.0 - clampf(_spawn_t / SPAWN_TIME, 0.0, 1.0)
		rig.position.y = -rig.height * _model_scale * (1.0 - k) * (1.0 - k)
		if _spawn_t <= 0.0:
			spawning = false
			rig.position.y = 0.0
		rig.face(GameConst.flat(arena.player.global_position - global_position))
		return

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_phase += delta * 12.0

	if _burn_timer > 0.0:
		_burn_timer -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			take_damage(_burn_dps * 0.5, Vector3.ZERO, false, Color("#FF7043"), true)
			if _is_dead:
				return
		if _burn_timer <= 0.0 and _burn_fx != null:
			_burn_fx.emitting = false

	if _stun_timer > 0.0:
		_stun_timer -= delta
		_cancel_telegraphs()
		_set_overlay_state(1)
		if _stun_fx != null:
			_stun_fx.visible = true
			_stun_fx.rotation.y += delta * 6.0
		rig.move_amount = 0.0
		_apply_motion(Vector3.ZERO, delta)
		return
	if _stun_fx != null:
		_stun_fx.visible = false
	var alert := _fuse_active or _slam_telegraph or _aim_locked or (ai_type == "charger" and _state_timer > 0.0)
	_set_overlay_state(2 if alert and int(_phase) % 2 == 0 else 0)

	var player: Node3D = arena.player
	var to_p := GameConst.flat(player.global_position - global_position)
	var dist_m := to_p.length()
	var dist := dist_m / U # px
	var dir := to_p / dist_m if dist_m > 0.01 else Vector3.RIGHT
	var side := GameConst.perp(dir)

	var desired_vel := Vector3.ZERO # px/s
	var custom_attack_handled := false

	match ai_type:
		"swarm":
			var flank := side * _swarm_sign * sin(_phase * 0.32) * 0.65
			desired_vel = (dir + flank).normalized() * move_speed
		"ranged":
			desired_vel = _kite(dir, side, dist, 260.0, 145.0, 0.45)
			if dist < 350.0 and _attack_cd <= 0.0:
				_attack_cd = 1.9
				_fire_enemy_orb(dir)
		"elite":
			var weave := side * sin(_phase * 0.5) * 0.55
			desired_vel = (dir + weave).normalized() * move_speed
			if dist < 245.0 and _attack_cd <= 0.0:
				_attack_cd = 2.15
				_fire_enemy_orb(dir)
		"charger":
			if _dash_timer > 0.0:
				_dash_timer -= delta
				desired_vel = _charge_dir * (move_speed * 2.85)
			elif _state_timer > 0.0:
				_state_timer -= delta
				desired_vel = dir * (move_speed * 0.25)
				_charge_dir = dir
				if _state_timer <= 0.0:
					_dash_timer = 0.34
					_attack_cd = 2.6
					rig.play_attack("punch", 0.3)
					SkillExecutor.spawn_vfx(arena, global_position, Color("#80D8FF"), 1.0, "slash", GameConst.angle_of(_charge_dir))
					AudioManager.play_sfx("dash", 0.12, -8.0)
			else:
				desired_vel = dir * move_speed
				if dist < 240.0 and dist > 70.0 and _attack_cd <= 0.0:
					_state_timer = 0.36
					_charge_dir = dir
		"bomber":
			custom_attack_handled = true
			if _fuse_active:
				_state_timer -= delta
				desired_vel = dir * (move_speed * 0.45)
				_update_telegraph(1.0 - clampf(_state_timer / 0.55, 0.0, 1.0))
				if _state_timer <= 0.0:
					_detonate_bomber()
					return
			else:
				desired_vel = dir * move_speed
				if dist < 64.0:
					_fuse_active = true
					_state_timer = 0.55
					rig.play_attack("punch", 0.5)
					_show_telegraph(84.0 * U, Color("#FF5252"))
		"sniper":
			custom_attack_handled = true
			if _aim_locked:
				_state_timer -= delta
				desired_vel = Vector3.ZERO
				_update_aim_line()
				if _state_timer <= 0.0:
					_aim_locked = false
					_attack_cd = 2.7
					_hide_aim_line()
					_fire_enemy_orb(_charge_dir, 520.0, Color("#00E5FF"), 5, 1.45)
					SkillExecutor.spawn_vfx(arena, global_position + _charge_dir * 0.4, Color("#00E5FF"), 0.55, "hit", GameConst.angle_of(_charge_dir))
			else:
				desired_vel = _kite(dir, side, dist, 390.0, 220.0, 0.45)
				if dist < 470.0 and _attack_cd <= 0.0:
					_aim_locked = true
					_state_timer = 0.65
					_charge_dir = dir
					rig.play_attack("cast", 0.65)
					_show_aim_line()
		"summoner":
			desired_vel = _kite(dir, side, dist, 340.0, 200.0, 0.4)
			if _attack_cd <= 0.0:
				_attack_cd = 4.0
				rig.play_attack("cast", 0.4)
				if arena.get_enemy_count() < GameConst.MAX_ACTIVE_ENEMIES - 6 and _summon_count < 4:
					_summon_minion(dir)
					_summon_count += 1
				else:
					_fire_enemy_orb(GameConst.rotate_dir(dir, -0.15), 240.0, Color("#00E676"), 6, 1.35)
					_fire_enemy_orb(GameConst.rotate_dir(dir, 0.15), 240.0, Color("#00E676"), 6, 1.35)
		"samurai":
			desired_vel = dir * move_speed
			if dist < 225.0 and dist > 45.0 and _attack_cd <= 0.0:
				_attack_cd = 2.25
				rig.play_attack("swing", 0.32)
				SkillExecutor.spawn_vfx(arena, global_position + dir * 0.5, Color("#FF5252"), 1.15, "slash", GameConst.angle_of(dir))
				for ang_off in [-0.26, 0.0, 0.26]:
					_fire_enemy_orb(GameConst.rotate_dir(dir, ang_off), 320.0, Color("#FF5252"), 1, 1.35)
		"reaper":
			desired_vel = dir * move_speed
			if dist > 110.0 and dist < 340.0 and _attack_cd <= 0.0:
				_attack_cd = 3.1
				var start_p := global_position
				var jitter := Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7))
				var blink_pos: Vector3 = arena.clamp_to_arena(player.global_position - dir * 1.4 + jitter)
				blink_pos = arena.resolve_obstacles(blink_pos, hit_radius)
				SkillExecutor.spawn_vfx(arena, start_p, Color("#E040FB"), 0.9, "burst")
				global_position = Vector3(blink_pos.x, 0.0, blink_pos.z)
				rig.face(dir, true)
				rig.play_attack("swing", 0.3)
				SkillExecutor.spawn_vfx(arena, global_position, Color("#E040FB"), 1.7, "slash", GameConst.angle_of(dir))
				AudioManager.play_sfx("dash", 0.14, -7.0)
				_fire_enemy_orb(GameConst.rotate_dir(dir, -0.2), 290.0, Color("#E040FB"), 1, 1.35)
				_fire_enemy_orb(GameConst.rotate_dir(dir, 0.2), 290.0, Color("#E040FB"), 1, 1.35)
		"juggernaut":
			if _slam_telegraph:
				_state_timer -= delta
				desired_vel = Vector3.ZERO
				_update_telegraph(1.0 - clampf(_state_timer / 0.62, 0.0, 1.0))
				if _state_timer <= 0.0:
					_slam_telegraph = false
					_attack_cd = 3.2
					_hide_telegraph()
					rig.play_attack("punch", 0.3)
					rig.play_hop(0.3, 0.25)
					SkillExecutor.spawn_vfx(arena, global_position, Color("#FF5722"), 118.0 * U, "nova")
					AudioManager.play_sfx("explosion", 0.1, -4.0)
					arena.add_screen_shake(0.35)
					if GameConst.flat(player.global_position - global_position).length() <= 112.0 * U:
						player.take_damage(damage * 1.15)
					for k in 6:
						_fire_enemy_orb(GameConst.dir_from_angle(TAU * float(k) / 6.0), 235.0, Color("#FF7043"), 0, 1.35)
			else:
				desired_vel = dir * move_speed
				if dist < 130.0 and _attack_cd <= 0.0:
					_slam_telegraph = true
					_state_timer = 0.62
					_show_telegraph(112.0 * U, Color("#FF7043"))
		"beam_caster":
			if dist > 300.0:
				desired_vel = dir * move_speed
			elif dist < 165.0:
				desired_vel = -dir * move_speed * 0.85
			else:
				desired_vel = side * (_swarm_sign * move_speed * 0.6)
			if dist < 390.0 and _attack_cd <= 0.0:
				_attack_cd = 2.35
				rig.play_attack("cast", 0.35)
				for ang_off in [-0.24, 0.0, 0.24]:
					_fire_enemy_orb(GameConst.rotate_dir(dir, ang_off), 285.0, Color("#FF4081"), 6, 1.35)
		_:
			desired_vel = dir * move_speed

	_apply_motion(desired_vel * U, delta)

	var spd := desired_vel.length()
	rig.move_amount = clampf(spd / maxf(1.0, move_speed), 0.0, 1.0)
	if _dash_timer > 0.0:
		rig.face(_charge_dir)
	elif _aim_locked:
		rig.face(_charge_dir)
	else:
		rig.face(dir)

	var contact := hit_radius + 0.42 + 0.25
	if not custom_attack_handled and dist_m < contact and _attack_cd <= 0.0:
		_attack_cd = 0.82 if (ai_type in ["fast", "charger", "swarm"]) else 1.05
		rig.play_attack(_attack_style if _attack_style != "cast" else "punch", 0.26)
		player.take_damage(damage)


func _kite(dir: Vector3, side: Vector3, dist: float, far_d: float, near_d: float, strafe: float) -> Vector3:
	if dist > far_d:
		return dir * move_speed
	if dist < near_d:
		return -dir * move_speed * 0.8
	return side * (_swarm_sign * move_speed * strafe)


func _apply_motion(vel_m: Vector3, delta: float) -> void:
	var sep: Vector3 = arena.get_separation(global_position, hit_radius, self)
	var v := vel_m + _knockback_vel + sep * 4.5
	_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, minf(1.0, delta * 10.0))
	var pos := global_position + v * delta
	pos = arena.resolve_obstacles(pos, hit_radius)
	pos = arena.clamp_to_arena(pos)
	pos.y = 0.0
	global_position = pos


func _set_overlay_state(s: int) -> void:
	if s == _overlay_state:
		return
	_overlay_state = s
	match s:
		1:
			rig.set_overlay(ModelFactory.overlay_material(Color(0.5, 0.85, 1.0, 0.5)))
		2:
			rig.set_overlay(ModelFactory.overlay_material(Color(1.0, 0.35, 0.3, 0.45)))
		_:
			rig.set_overlay(null)


# ---------------------------------------------------------------------------
# Telegráficos
# ---------------------------------------------------------------------------

func _show_telegraph(radius_m: float, col: Color) -> void:
	if _telegraph == null:
		_telegraph = Fx.ring(radius_m, col, 3)
		add_child(_telegraph)
	else:
		Fx.set_ring_radius(_telegraph, radius_m)
		Fx.ring_param(_telegraph, "color", col)
	Fx.ring_param(_telegraph, "progress", 0.0)
	_telegraph.visible = true


func _update_telegraph(p: float) -> void:
	if _telegraph != null:
		Fx.ring_param(_telegraph, "progress", p)


func _hide_telegraph() -> void:
	if _telegraph != null:
		_telegraph.visible = false


func _show_aim_line() -> void:
	if _aim_line == null:
		_aim_line = MeshInstance3D.new()
		_aim_line.mesh = ModelFactory.unit_box()
		_aim_line.material_override = ModelFactory.additive_material(Color("#00E5FF"), 0.55)
		_aim_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aim_line.top_level = true
		add_child(_aim_line)
	_aim_line.visible = true
	_update_aim_line()


func _update_aim_line() -> void:
	if _aim_line == null:
		return
	var length := 460.0 * U
	var pulse := 0.5 + 0.5 * sin(_phase * 1.5)
	var w := 0.05 + 0.05 * pulse
	var origin := global_position + Vector3(0, GameConst.PROJECTILE_HEIGHT, 0)
	var b := Basis(Vector3.UP, GameConst.yaw_for(_charge_dir)) * Basis.from_scale(Vector3(w, w, length))
	_aim_line.global_transform = Transform3D(b, origin + _charge_dir * length * 0.5)


func _hide_aim_line() -> void:
	if _aim_line != null:
		_aim_line.visible = false


func _cancel_telegraphs() -> void:
	_aim_locked = false
	_slam_telegraph = false
	_hide_telegraph()
	_hide_aim_line()
	if _fuse_active:
		# Pavio continua: o atordoamento só atrasa a explosão.
		_show_telegraph(84.0 * U, Color("#FF5252"))


# ---------------------------------------------------------------------------
# Ataques
# ---------------------------------------------------------------------------

func _detonate_bomber() -> void:
	if _is_dead:
		return
	_mark_dead()
	_hide_telegraph()
	AudioManager.play_sfx("explosion", 0.08, -3.0)
	if arena != null:
		SkillExecutor.spawn_vfx(arena, global_position, Color("#FF5722"), 90.0 * U, "nova")
		arena.add_screen_shake(0.4)
		if is_instance_valid(arena.player):
			if GameConst.flat(arena.player.global_position - global_position).length() <= 88.0 * U:
				arena.player.take_damage(damage)
	queue_free()


func _summon_minion(dir: Vector3) -> void:
	if not is_instance_valid(arena) or RunState.hp <= 0.0 or arena.get_enemy_count() >= GameConst.MAX_ACTIVE_ENEMIES:
		return
	var m_id := "plasma_beetle" if randf() < 0.4 else ("shadow_imp" if randf() < 0.5 else "slime_oni")
	var m: Node3D = (load(ENEMY_SCENE_PATH) as PackedScene).instantiate()
	var spawn_pos: Vector3 = arena.clamp_to_arena(global_position + dir * 0.7 + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)))
	spawn_pos = arena.resolve_obstacles(spawn_pos, 0.45)
	m.setup(m_id, maxi(1, RunState.wave - 1), arena)
	m.position = Vector3(spawn_pos.x, 0.0, spawn_pos.z)
	arena.add_enemy(m)
	SkillExecutor.spawn_vfx(arena, spawn_pos, Color("#00E676"), 1.1, "nova")
	AudioManager.play_sfx("magic", 0.1, -6.0)


func _fire_enemy_orb(dir: Vector3, spd: float = 230.0, tint_col: Color = Color("#EA80FC"), col_idx: int = 6, sc: float = 1.35) -> void:
	if not rig.is_dying() and ai_type != "sniper":
		rig.play_attack(_attack_style, 0.28)
	var p := PROJ_SCENE.instantiate()
	var start := global_position + dir * (hit_radius + 0.15)
	p.position = Vector3(start.x, 0.0, start.z)
	p.direction = dir
	p.speed = spd
	p.damage = damage
	p.sprite_col = col_idx
	p.tint = tint_col
	p.visual_scale = sc
	p.lifetime = 2.6
	p.from_player = false
	p.arena = arena
	arena.add_entity(p)


func apply_burn(dps: float, duration: float) -> void:
	if _is_dead:
		return
	_burn_dps = maxf(_burn_dps, dps)
	_burn_timer = maxf(_burn_timer, duration)
	if _burn_fx == null:
		_burn_fx = Fx.emitter(Color(1.0, 0.45, 0.1, 0.9), 10, 0.55, Vector3(hit_radius * 0.6, 0.2, hit_radius * 0.6), Vector3(0, 1.8, 0), 0.18)
		_burn_fx.position.y = rig.height * _model_scale * 0.45
		add_child(_burn_fx)
	_burn_fx.emitting = true


func apply_stun(duration: float) -> void:
	if _is_dead:
		return
	var resist := 0.45 if (ai_type in ["tank", "juggernaut"] or is_elite) else 1.0
	_stun_timer = maxf(_stun_timer, duration * resist)
	if _stun_fx == null:
		_stun_fx = Node3D.new()
		_stun_fx.position.y = bar_height - 0.15
		for i in 3:
			var star := MeshInstance3D.new()
			star.mesh = ModelFactory.get_static("item:xp")
			star.scale = Vector3.ONE * 0.45
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			star.position = GameConst.dir_from_angle(TAU * float(i) / 3.0) * 0.35
			_stun_fx.add_child(star)
		add_child(_stun_fx)


func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO, force_crit: bool = false, tint: Color = Color.WHITE, is_dot: bool = false) -> void:
	if _is_dead:
		return

	var is_crit := force_crit or (not is_dot and randf() < RunState.crit_chance)
	var final_dmg := amount * (RunState.crit_damage_mult if is_crit else 1.0)
	hp -= final_dmg
	bar_timer = 2.5

	var kb_mult := 0.30 if (ai_type in ["tank", "juggernaut"] or is_elite) else 1.0
	_knockback_vel += GameConst.flat(knockback) * kb_mult
	if not is_dot:
		rig.play_hit()

	if not is_dot:
		var txt_col: Color = Color("#FFD740") if is_crit else (_cached_spark_col if tint == Color.WHITE else tint)
		var label_str := "%d!" % int(roundf(final_dmg)) if is_crit else "%d" % int(roundf(final_dmg))
		if arena != null:
			arena.spawn_floating_text(global_position + Vector3(0, bar_height, 0), label_str, txt_col, is_crit)
			if is_crit:
				SkillExecutor.spawn_vfx(arena, global_position, txt_col, 0.6, "hit")
		AudioManager.play_sfx("hit", 0.12, -8.0)
	elif arena != null and randf() < 0.5:
		arena.spawn_floating_text(global_position + Vector3(0, bar_height, 0), "%d" % int(roundf(final_dmg)), tint, false)

	if hp <= 0.0:
		_die()


func _mark_dead() -> void:
	_is_dead = true
	spawning = false
	remove_from_group("enemies")
	if arena != null and arena.has_method("unregister_enemy"):
		arena.unregister_enemy(self)
	set_physics_process(false)
	bar_timer = 0.0


func _die() -> void:
	_mark_dead()
	_hide_telegraph()
	_hide_aim_line()
	if _burn_fx != null:
		_burn_fx.emitting = false
	if _stun_fx != null:
		_stun_fx.visible = false
	RunState.kills += 1
	if arena != null:
		if arena.has_method("register_kill_combo"):
			arena.register_kill_combo(is_elite)
		var col := Color("#FFD740") if is_elite else Color("#FFAB91")
		SkillExecutor.spawn_vfx(arena, global_position, col, 1.05 if is_elite else 0.7, "burst")
		if is_elite:
			arena.add_screen_shake(0.3)
			arena.hit_stop(0.05, 0.15)

	if RunState.life_steal_pct > 0.0:
		RunState.heal(RunState.max_hp * RunState.life_steal_pct)

	_drop_loot()
	rig.set_overlay(null)
	rig.play_death()
	await rig.death_finished
	queue_free()


func _make_pickup(kind: String, value: int, spread: float) -> void:
	var pk := PICKUP_SCENE.instantiate()
	pk.position = Vector3(global_position.x + randf_range(-spread, spread), 0.0, global_position.z + randf_range(-spread, spread))
	pk.kind = kind
	pk.value = value
	pk.arena = arena
	arena.add_pickup(pk)


func _drop_loot() -> void:
	if arena == null:
		return
	_make_pickup("xp_big" if (ai_type in ["tank", "juggernaut"] or is_elite) else "xp", xp_reward, 0.2)
	if is_elite or randf() < 0.68:
		_make_pickup("coin", coin_reward, 0.25)
	if randf() < (0.35 if is_elite else 0.065):
		_make_pickup("heal", 28 if is_elite else 22, 0.1)
