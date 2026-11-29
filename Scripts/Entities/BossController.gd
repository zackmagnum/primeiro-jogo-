extends CharacterBody2D
## Controlador dos Chefes (a cada 5 ondas) com 4 padrões únicos (oni, valkyrie,
## shogun, dragon), fase de fúria abaixo de 45% de vida, sombra no chão e telegráficos.

signal hp_changed(current: float, maximum: float)

const PICKUP_SCENE := preload("res://Scenes/Gameplay/Pickup.tscn")
const PROJ_SCENE := preload("res://Scenes/Gameplay/Projectile.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var boss_data: Dictionary = {}
var arena: Node2D
var pattern_type: String = "oni"

var max_hp: float = 800.0
var hp: float = 800.0
var move_speed: float = 110.0
var damage: float = 22.0
var xp_reward: int = 160
var coin_reward: int = 45

var _pattern_timer: float = 2.0
var _pattern_step: int = 0
var _dash_timer: float = 0.0
var _dash_vel: Vector2 = Vector2.ZERO
var _telegraph_timer: float = 0.0
var _pending_action: String = ""
var _hit_timer: float = 0.0
var _contact_cd: float = 0.0
var _is_dead: bool = false
var _enraged: bool = false
var _spiral_angle: float = 0.0


func setup(bdata: Dictionary, wave_num: int, arena_ref: Node2D) -> void:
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


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	var spr_path := str(boss_data["sprite"])
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fsize := SpriteFactory.get_detected_frame_size(spr_path, 48, 4)
	sprite.sprite_frames = SpriteFactory.get_character_frames(spr_path, fsize)
	var sc := float(boss_data.get("scale", 2.2)) * (48.0 / float(fsize)) * 1.15
	sprite.scale = Vector2(sc, sc)
	sprite.play("run")
	hp_changed.emit(hp, max_hp)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _is_dead or arena == null or not is_instance_valid(arena.player):
		return

	_contact_cd = maxf(0.0, _contact_cd - delta)
	_hit_timer = maxf(0.0, _hit_timer - delta)
	_spiral_angle += delta * 2.2

	if not _enraged and hp <= max_hp * 0.45:
		_enraged = true
		move_speed *= 1.16
		AudioManager.play_sfx("boss_warning", 0.04, 1.0)
		SkillExecutor.spawn_vfx(arena, global_position, boss_data.get("accent", Color("#FF1744")), 150.0, "nova")
		arena.spawn_floating_text(global_position + Vector2(0, -48), "MODO FÚRIA!", Color("#FF5252"), true)
		queue_redraw()

	var player: Node2D = arena.player
	var to_p := player.global_position - global_position
	var dist_sq := to_p.length_squared()
	var dist := sqrt(dist_sq)
	var dir := to_p / dist if dist > 0.1 else Vector2.RIGHT

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		sprite.modulate = Color("#FF8A80") if int(_telegraph_timer * 18.0) % 2 == 0 else Color.WHITE
		queue_redraw()
		if _telegraph_timer <= 0.0:
			sprite.modulate = Color(1.18, 0.92, 0.92, 1.0) if _enraged else Color.WHITE
			queue_redraw()
			_execute_boss_pattern(dir)
		return
	elif _hit_timer > 0.0:
		sprite.modulate = Color(1.55, 1.45, 1.45, 1.0)
	elif _enraged:
		sprite.modulate = Color(1.18, 0.92, 0.92, 1.0)
	else:
		sprite.modulate = Color.WHITE

	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = _dash_vel
		move_and_slide()
		global_position = arena.clamp_to_arena(global_position)
	else:
		velocity = dir * move_speed
		move_and_slide()
		global_position = arena.clamp_to_arena(global_position)

	if absf(dir.x) > 0.1:
		sprite.flip_h = dir.x < 0.0

	_pattern_timer -= delta
	if _pattern_timer <= 0.0:
		_start_next_pattern()

	if dist_sq < 46.0 * 46.0 and _contact_cd <= 0.0:
		_contact_cd = 0.85
		player.take_damage(damage)

	if _hit_timer <= 0.0 and sprite.animation != "attack":
		sprite.play("run")


func _start_next_pattern() -> void:
	_pattern_step = (_pattern_step + 1) % 3
	_telegraph_timer = 0.45 if _enraged else 0.55
	var cd_scale := 0.78 if _enraged else 1.0
	match _pattern_step:
		0:
			_pending_action = "radial_volley"
			_pattern_timer = 2.5 * cd_scale
		1:
			_pending_action = "dash_charge"
			_pattern_timer = 2.3 * cd_scale
		2:
			_pending_action = "shockwave_slam"
			_pattern_timer = 2.9 * cd_scale


func _execute_boss_pattern(dir: Vector2) -> void:
	sprite.play("attack")
	var accent: Color = boss_data.get("accent", Color("#FF1744"))
	match _pending_action:
		"radial_volley":
			AudioManager.play_sfx("fireball", 0.05, 0.0)
			var count := 10
			match pattern_type:
				"oni": count = 12 if _enraged else 10
				"valkyrie": count = 16 if _enraged else 12
				"shogun": count = 18 if _enraged else 14
				"dragon": count = 20 if _enraged else 16
			var base_ang := dir.angle() + _spiral_angle
			for i in count:
				var d := Vector2.RIGHT.rotated(base_ang + TAU * float(i) / float(count))
				_spawn_boss_orb(d, 265.0 if pattern_type == "dragon" else 250.0, accent)
			if pattern_type == "dragon":
				for i in 8:
					var d2 := Vector2.RIGHT.rotated(base_ang + 0.22 + TAU * float(i) / 8.0)
					_spawn_boss_orb(d2, 340.0, Color("#80D8FF"))
		"dash_charge":
			AudioManager.play_sfx("dash", 0.05, 2.0)
			_dash_vel = dir * (510.0 if _enraged else 460.0)
			_dash_timer = 0.45
			SkillExecutor.spawn_vfx(arena, global_position, accent, 82.0, "slash", dir.angle())
			if pattern_type in ["shogun", "dragon"]:
				for off in [-0.35, 0.35]:
					_spawn_boss_orb(dir.rotated(off), 310.0, accent)
		"shockwave_slam":
			AudioManager.play_sfx("explosion", 0.05, 1.0)
			var slam_r := 175.0 if pattern_type == "dragon" else 160.0
			SkillExecutor.spawn_vfx(arena, global_position, accent, slam_r, "nova")
			if is_instance_valid(arena.player) and arena.player.has_method("add_screen_shake"):
				arena.player.add_screen_shake(6.8)
			if arena.player.global_position.distance_squared_to(global_position) <= slam_r * slam_r:
				arena.player.take_damage(damage * 1.15)
			if pattern_type != "oni":
				var fan := [-0.45, -0.22, 0.0, 0.22, 0.45] if (pattern_type == "dragon" or _enraged) else [-0.3, 0.0, 0.3]
				for k in fan:
					_spawn_boss_orb(dir.rotated(k), 315.0, accent)


func _draw() -> void:
	var accent: Color = boss_data.get("accent", Color("#FF1744"))
	# Sombra de contato + aura de chefe
	draw_set_transform(Vector2(0, 34.0), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 44.0, Color(0.02, 0.01, 0.06, 0.48))
	if _enraged:
		draw_arc(Vector2.ZERO, 50.0, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.85), 3.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _telegraph_timer <= 0.0:
		return
	var denom := 0.45 if _enraged else 0.55
	var t := 1.0 - clampf(_telegraph_timer / denom, 0.0, 1.0)
	if _pending_action == "shockwave_slam":
		var r := 175.0 if pattern_type == "dragon" else 160.0
		draw_circle(Vector2.ZERO, r * t, Color(accent.r, accent.g, accent.b, 0.18))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.85), 3.2)
	else:
		draw_arc(Vector2.ZERO, lerpf(34.0, 74.0, t), 0.0, TAU, 28, Color(accent.r, accent.g, accent.b, 0.82), 2.8)


func _spawn_boss_orb(dir: Vector2, spd: float, tint: Color) -> void:
	var p := PROJ_SCENE.instantiate()
	p.global_position = global_position + dir * 24.0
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


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, force_crit: bool = false, tint: Color = Color.WHITE) -> void:
	if _is_dead:
		return
	var is_crit := force_crit or randf() < RunState.crit_chance
	var final_dmg := amount * (RunState.crit_damage_mult if is_crit else 1.0)
	hp = maxf(0.0, hp - final_dmg)
	hp_changed.emit(hp, max_hp)

	global_position += knockback * 0.03
	_hit_timer = 0.12
	if arena != null:
		arena.spawn_floating_text(global_position + Vector2(0, -40), "%d" % int(roundf(final_dmg)), (Color("#FFD740") if is_crit else tint), is_crit)
	AudioManager.play_sfx("hit", 0.1, -6.0)

	if hp <= 0.0:
		_die()


func _die() -> void:
	_is_dead = true
	remove_from_group("enemies")
	remove_from_group("bosses")
	if arena != null and arena.has_method("unregister_enemy"):
		arena.unregister_enemy(self)
	set_physics_process(false)
	$CollisionShape2D.set_deferred("disabled", true)
	RunState.kills += 1
	RunState.bosses_killed += 1
	AudioManager.play_sfx("explosion", 0.0, 2.0)
	SkillExecutor.spawn_vfx(arena, global_position, Color("#FFD740"), 175.0, "nova")
	SkillExecutor.spawn_vfx(arena, global_position, Color("#FF4081"), 110.0, "burst")
	if is_instance_valid(arena.player) and arena.player.has_method("add_screen_shake"):
		arena.player.add_screen_shake(8.5)

	for i in 8:
		var xp_p := PICKUP_SCENE.instantiate()
		xp_p.global_position = global_position + Vector2.RIGHT.rotated(TAU * float(i) / 8.0) * 30.0
		xp_p.kind = "xp_big"
		xp_p.value = int(float(xp_reward) / 8.0)
		xp_p.arena = arena
		arena.add_pickup(xp_p)

		var coin_p := PICKUP_SCENE.instantiate()
		coin_p.global_position = global_position + Vector2.RIGHT.rotated(TAU * float(i) / 8.0 + 0.3) * 36.0
		coin_p.kind = "coin"
		coin_p.value = int(float(coin_reward) / 8.0)
		coin_p.arena = arena
		arena.add_pickup(coin_p)

	sprite.play("death")
	await sprite.animation_finished
	queue_free()
