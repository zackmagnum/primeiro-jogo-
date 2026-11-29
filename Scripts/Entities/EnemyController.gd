extends CharacterBody2D
## Controlador dos monstros normais com 10 arquétipos (melee, fast, ranged, tank,
## elite, charger, bomber, sniper, summoner, samurai), animações e efeitos.

const PICKUP_SCENE := preload("res://Scenes/Gameplay/Pickup.tscn")
const PROJ_SCENE := preload("res://Scenes/Gameplay/Projectile.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hp_bg: ColorRect = $HPBarBG
@onready var hp_fill: ColorRect = $HPBarBG/HPBarFill

var enemy_id: String = "slime_oni"
var ai_type: String = "melee"
var arena: Node2D

var max_hp: float = 38.0
var hp: float = 38.0
var move_speed: float = 98.0
var damage: float = 10.0
var xp_reward: int = 14
var coin_reward: int = 2

var _knockback_vel: Vector2 = Vector2.ZERO
var _hit_timer: float = 0.0
var _attack_cd: float = 0.0
var _burn_timer: float = 0.0
var _burn_dps: float = 0.0
var _burn_tick: float = 0.0
var _stun_timer: float = 0.0
var _is_dead: bool = false
var _state_timer: float = 0.0
var _dash_timer: float = 0.0
var _charge_dir: Vector2 = Vector2.RIGHT
var _fuse_active: bool = false
var _aim_locked: bool = false
var _summon_count: int = 0
var _phase: float = 0.0


func setup(eid: String, wave_num: int, arena_ref: Node2D) -> void:
	enemy_id = eid
	arena = arena_ref
	var edata: Dictionary = GameData.ENEMIES[eid]
	var diff: Dictionary = GameData.DIFFICULTIES[RunState.difficulty_id]
	var wave_hp_scale := 1.0 + float(wave_num - 1) * 0.22
	var wave_dmg_scale := 1.0 + float(wave_num - 1) * 0.11
	var wave_spd_scale := minf(1.45, 1.0 + float(wave_num - 1) * 0.03)

	ai_type = str(edata["ai"])
	max_hp = float(edata["hp"]) * wave_hp_scale * float(diff["hp_mult"])
	hp = max_hp
	move_speed = float(edata["speed"]) * wave_spd_scale * float(diff["speed_mult"])
	damage = float(edata["damage"]) * wave_dmg_scale * float(diff["dmg_mult"])
	xp_reward = int(edata["xp"]) + wave_num * 2
	coin_reward = int(edata["coins"])


func _ready() -> void:
	add_to_group("enemies")
	var edata: Dictionary = GameData.ENEMIES[enemy_id]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = SpriteFactory.get_character_frames(str(edata["sprite"]), 32)
	var sc := float(edata.get("scale", 1.5))
	sprite.scale = Vector2(sc, sc)
	sprite.play("run")
	hp_bg.visible = false


func _physics_process(delta: float) -> void:
	if _is_dead or arena == null or not is_instance_valid(arena.player):
		return

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_hit_timer = maxf(0.0, _hit_timer - delta)
	_phase += delta * 12.0

	if _burn_timer > 0.0:
		_burn_timer -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			take_damage(_burn_dps * 0.5, Vector2.ZERO, false, Color("#FF7043"), true)

	if _stun_timer > 0.0:
		_stun_timer -= delta
		_aim_locked = false
		velocity = _knockback_vel
		_knockback_vel = _knockback_vel.lerp(Vector2.ZERO, delta * 9.0)
		move_and_slide()
		sprite.modulate = Color("#80D8FF")
		queue_redraw()
		return
	elif _hit_timer > 0.0:
		sprite.modulate = Color(1.65, 1.45, 1.45, 1.0)
	elif _fuse_active:
		sprite.modulate = Color("#FF8A80") if int(_phase) % 2 == 0 else Color.WHITE
	elif _aim_locked or (ai_type == "charger" and _state_timer > 0.0):
		sprite.modulate = Color("#80D8FF") if int(_phase) % 2 == 0 else Color.WHITE
	else:
		sprite.modulate = Color.WHITE

	var player: Node2D = arena.player
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var dir := to_p.normalized() if dist > 0.1 else Vector2.RIGHT

	var desired_vel := Vector2.ZERO
	var custom_attack_handled := false

	match ai_type:
		"ranged":
			if dist > 260.0:
				desired_vel = dir * move_speed
			elif dist < 145.0:
				desired_vel = -dir * move_speed * 0.8
			else:
				desired_vel = Vector2(-dir.y, dir.x) * (move_speed * 0.45)
			if dist < 340.0 and _attack_cd <= 0.0:
				_attack_cd = 1.9
				_fire_enemy_orb(dir)
		"elite":
			var weave := Vector2(-dir.y, dir.x) * sin(Time.get_ticks_msec() * 0.006) * 0.55
			desired_vel = (dir + weave).normalized() * move_speed
			if dist < 240.0 and _attack_cd <= 0.0:
				_attack_cd = 2.2
				_fire_enemy_orb(dir)
		"charger":
			if _dash_timer > 0.0:
				_dash_timer -= delta
				desired_vel = _charge_dir * (move_speed * 2.85)
			elif _state_timer > 0.0:
				_state_timer -= delta
				desired_vel = dir * (move_speed * 0.25)
				if _state_timer <= 0.0:
					_dash_timer = 0.34
					_attack_cd = 2.6
					sprite.play("attack")
					SkillExecutor.spawn_vfx(arena, global_position, Color("#80D8FF"), 38.0, "slash", _charge_dir.angle())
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
				queue_redraw()
				if _state_timer <= 0.0:
					_detonate_bomber()
					return
			else:
				desired_vel = dir * move_speed
				if dist < 64.0:
					_fuse_active = true
					_state_timer = 0.55
					sprite.play("attack")
					queue_redraw()
		"sniper":
			custom_attack_handled = true
			if _aim_locked:
				_state_timer -= delta
				desired_vel = Vector2.ZERO
				queue_redraw()
				if _state_timer <= 0.0:
					_aim_locked = false
					_attack_cd = 2.7
					queue_redraw()
					_fire_enemy_orb(_charge_dir, 520.0, Color("#00E5FF"), 5, 1.45)
					SkillExecutor.spawn_vfx(arena, global_position + _charge_dir * 16.0, Color("#00E5FF"), 22.0, "hit", _charge_dir.angle())
			else:
				if dist > 390.0:
					desired_vel = dir * move_speed
				elif dist < 220.0:
					desired_vel = -dir * move_speed * 0.9
				else:
					desired_vel = Vector2(-dir.y, dir.x) * (move_speed * 0.45)
				if dist < 470.0 and _attack_cd <= 0.0:
					_aim_locked = true
					_state_timer = 0.65
					_charge_dir = dir
					sprite.play("attack")
					queue_redraw()
		"summoner":
			if dist > 340.0:
				desired_vel = dir * move_speed
			elif dist < 200.0:
				desired_vel = -dir * move_speed * 0.8
			else:
				desired_vel = Vector2(-dir.y, dir.x) * (move_speed * 0.4)
			if _attack_cd <= 0.0:
				_attack_cd = 4.0
				sprite.play("attack")
				if arena.get_enemy_count() < 44 and _summon_count < 4:
					_summon_minion(dir)
					_summon_count += 1
				else:
					_fire_enemy_orb(dir.rotated(-0.15), 240.0, Color("#00E676"), 6, 1.35)
					_fire_enemy_orb(dir.rotated(0.15), 240.0, Color("#00E676"), 6, 1.35)
		"samurai":
			desired_vel = dir * move_speed
			if dist < 220.0 and dist > 45.0 and _attack_cd <= 0.0:
				_attack_cd = 2.25
				sprite.play("attack")
				SkillExecutor.spawn_vfx(arena, global_position + dir * 20.0, Color("#FF5252"), 46.0, "slash", dir.angle())
				for ang_off in [-0.26, 0.0, 0.26]:
					_fire_enemy_orb(dir.rotated(ang_off), 320.0, Color("#FF5252"), 1, 1.35)
		_:
			desired_vel = dir * move_speed

	velocity = desired_vel + _knockback_vel
	_knockback_vel = _knockback_vel.lerp(Vector2.ZERO, delta * 10.0)
	move_and_slide()

	if absf(dir.x) > 0.1:
		sprite.flip_h = dir.x < 0.0

	if not custom_attack_handled and dist < 28.0 and _attack_cd <= 0.0:
		_attack_cd = 0.85 if (ai_type == "fast" or ai_type == "charger") else 1.1
		sprite.play("attack")
		player.take_damage(damage)
	elif _hit_timer <= 0.0 and sprite.animation != "attack":
		sprite.play("run" if velocity.length() > 12.0 else "idle")
	elif sprite.animation == "attack" and not sprite.is_playing():
		sprite.play("run")


func _draw() -> void:
	if _fuse_active:
		var prog := 1.0 - clampf(_state_timer / 0.55, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 84.0 * prog, Color(1.0, 0.3, 0.1, 0.22))
		draw_arc(Vector2.ZERO, 84.0, 0.0, TAU, 32, Color("#FF5252"), 2.5)
	elif _aim_locked:
		var pulse := 0.5 + 0.5 * sin(_phase * 1.5)
		draw_line(Vector2.ZERO, _charge_dir * 460.0, Color(0.0, 0.92, 1.0, 0.4 + 0.4 * pulse), 2.2)


func _detonate_bomber() -> void:
	if _is_dead:
		return
	_is_dead = true
	remove_from_group("enemies")
	set_physics_process(false)
	$CollisionShape2D.set_deferred("disabled", true)
	hp_bg.visible = false
	AudioManager.play_sfx("explosion", 0.08, -3.0)
	if arena != null:
		SkillExecutor.spawn_vfx(arena, global_position, Color("#FF5722"), 90.0, "nova")
		if is_instance_valid(arena.player):
			if arena.player.global_position.distance_to(global_position) <= 88.0:
				arena.player.take_damage(damage)
			elif arena.player.has_method("add_screen_shake"):
				arena.player.add_screen_shake(3.5)
	queue_free()


func _summon_minion(dir: Vector2) -> void:
	if not is_instance_valid(arena) or RunState.hp <= 0.0 or arena.get_enemy_count() >= WaveSpawner.MAX_ACTIVE_ENEMIES:
		return
	var enemy_scene := load("res://Scenes/Gameplay/Enemy.tscn") as PackedScene
	if enemy_scene == null:
		return
	var m_id := "shadow_imp" if randf() < 0.5 else "slime_oni"
	var m := enemy_scene.instantiate()
	var spawn_pos: Vector2 = arena.clamp_to_arena(global_position + dir * 28.0 + Vector2(randf_range(-24, 24), randf_range(-24, 24)))
	m.setup(m_id, maxi(1, RunState.wave - 1), arena)
	m.global_position = spawn_pos
	arena.add_enemy(m)
	SkillExecutor.spawn_vfx(arena, spawn_pos, Color("#00E676"), 44.0, "nova")
	AudioManager.play_sfx("magic", 0.1, -6.0)


func _fire_enemy_orb(dir: Vector2, spd: float = 230.0, tint_col: Color = Color("#EA80FC"), col_idx: int = 6, sc: float = 1.35) -> void:
	sprite.play("attack")
	var p := PROJ_SCENE.instantiate()
	p.global_position = global_position + dir * 12.0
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
	_burn_dps = maxf(_burn_dps, dps)
	_burn_timer = maxf(_burn_timer, duration)


func apply_stun(duration: float) -> void:
	var resist := 0.5 if ai_type == "tank" else 1.0
	_stun_timer = maxf(_stun_timer, duration * resist)


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, force_crit: bool = false, tint: Color = Color.WHITE, is_dot: bool = false) -> void:
	if _is_dead:
		return

	var is_crit := force_crit or (not is_dot and randf() < RunState.crit_chance)
	var final_dmg := amount * (RunState.crit_damage_mult if is_crit else 1.0)
	hp -= final_dmg

	var kb_mult := 0.35 if ai_type == "tank" else 1.0
	_knockback_vel += knockback * kb_mult
	_hit_timer = 0.16
	sprite.modulate = Color(1.65, 1.45, 1.45, 1.0)
	sprite.play("hit")

	hp_bg.visible = true
	hp_fill.size.x = 28.0 * clampf(hp / max_hp, 0.0, 1.0)

	if not is_dot:
		var spark_cfg := GameData.get_cosmetic_spark(str(SaveManager.data.get("equipped_spark", "spark_default")))
		var txt_col: Color = Color("#FFD740") if is_crit else (spark_cfg["color"] if tint == Color.WHITE else tint)
		var label_str := "%d!" % int(roundf(final_dmg)) if is_crit else "%d" % int(roundf(final_dmg))
		if arena != null:
			arena.spawn_floating_text(global_position + Vector2(0, -18), label_str, txt_col, is_crit)
			if is_crit:
				SkillExecutor.spawn_vfx(arena, global_position, txt_col, 24.0, "hit")
		AudioManager.play_sfx("hit", 0.12, -8.0)

	if hp <= 0.0:
		_die()


func _die() -> void:
	_is_dead = true
	remove_from_group("enemies")
	set_physics_process(false)
	$CollisionShape2D.set_deferred("disabled", true)
	hp_bg.visible = false
	RunState.kills += 1
	if arena != null:
		SkillExecutor.spawn_vfx(arena, global_position, Color("#FFAB91"), 28.0, "burst")

	# Roubo de vida passivo (Presa Vampírica)
	if RunState.life_steal_pct > 0.0:
		RunState.heal(RunState.max_hp * RunState.life_steal_pct)

	_drop_loot()
	sprite.play("death")
	await sprite.animation_finished
	queue_free()


func _drop_loot() -> void:
	if arena == null:
		return
	var xp_p := PICKUP_SCENE.instantiate()
	xp_p.global_position = global_position + Vector2(randf_range(-8, 8), randf_range(-8, 8))
	xp_p.kind = "xp_big" if ai_type == "tank" else "xp"
	xp_p.value = xp_reward
	xp_p.arena = arena
	arena.add_entity(xp_p)

	if randf() < 0.72:
		var coin_p := PICKUP_SCENE.instantiate()
		coin_p.global_position = global_position + Vector2(randf_range(-10, 10), randf_range(-10, 10))
		coin_p.kind = "coin"
		coin_p.value = coin_reward
		coin_p.arena = arena
		arena.add_entity(coin_p)

	if randf() < 0.08:
		var heal_p := PICKUP_SCENE.instantiate()
		heal_p.global_position = global_position
		heal_p.kind = "heal"
		heal_p.value = 22
		heal_p.arena = arena
		arena.add_entity(heal_p)
