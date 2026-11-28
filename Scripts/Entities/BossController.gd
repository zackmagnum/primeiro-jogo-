extends CharacterBody2D
## Controlador dos Chefes (a cada 5 ondas) com barra de vida global, padrões
## múltiplos de ataque (investida telegrafada, rajadas em espiral, ondas em área).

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


func setup(bdata: Dictionary, wave_num: int, arena_ref: Node2D) -> void:
	boss_data = bdata
	arena = arena_ref
	pattern_type = str(bdata.get("pattern", "oni"))
	var diff: Dictionary = GameData.DIFFICULTIES[RunState.difficulty_id]
	var cycle := 1.0 + float(maxi(0, wave_num - 5)) * 0.14

	max_hp = float(bdata["hp"]) * cycle * float(diff["hp_mult"])
	hp = max_hp
	move_speed = float(bdata["speed"]) * float(diff["speed_mult"])
	damage = float(bdata["damage"]) * float(diff["dmg_mult"])
	xp_reward = int(bdata["xp"])
	coin_reward = int(bdata["coins"])


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = SpriteFactory.get_character_frames(str(boss_data["sprite"]), 48)
	var sc := float(boss_data.get("scale", 2.2))
	sprite.scale = Vector2(sc, sc)
	sprite.play("run")
	hp_changed.emit(hp, max_hp)


func _physics_process(delta: float) -> void:
	if _is_dead or arena == null or not is_instance_valid(arena.player):
		return

	_contact_cd = maxf(0.0, _contact_cd - delta)
	_hit_timer = maxf(0.0, _hit_timer - delta)

	var player: Node2D = arena.player
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var dir := to_p.normalized() if dist > 0.1 else Vector2.RIGHT

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		sprite.modulate = Color("#FF8A80") if int(_telegraph_timer * 18.0) % 2 == 0 else Color.WHITE
		queue_redraw()
		if _telegraph_timer <= 0.0:
			sprite.modulate = Color.WHITE
			queue_redraw()
			_execute_boss_pattern(dir)
		return
	elif _hit_timer > 0.0:
		sprite.modulate = Color(1.55, 1.45, 1.45, 1.0)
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

	if dist < 44.0 and _contact_cd <= 0.0:
		_contact_cd = 0.85
		player.take_damage(damage)

	if _hit_timer <= 0.0 and sprite.animation != "attack":
		sprite.play("run")


func _start_next_pattern() -> void:
	_pattern_step = (_pattern_step + 1) % 3
	_telegraph_timer = 0.55
	match _pattern_step:
		0:
			_pending_action = "radial_volley"
			_pattern_timer = 2.6
		1:
			_pending_action = "dash_charge"
			_pattern_timer = 2.4
		2:
			_pending_action = "shockwave_slam"
			_pattern_timer = 3.0


func _execute_boss_pattern(dir: Vector2) -> void:
	sprite.play("attack")
	var accent: Color = boss_data.get("accent", Color("#FF1744"))
	match _pending_action:
		"radial_volley":
			AudioManager.play_sfx("fireball", 0.05, 0.0)
			var count := 10 if pattern_type == "oni" else (12 if pattern_type == "valkyrie" else 14)
			var base_ang := dir.angle()
			for i in count:
				var d := Vector2.RIGHT.rotated(base_ang + TAU * float(i) / float(count))
				_spawn_boss_orb(d, 250.0, accent)
		"dash_charge":
			AudioManager.play_sfx("dash", 0.05, 2.0)
			_dash_vel = dir * 460.0
			_dash_timer = 0.45
			SkillExecutor.spawn_vfx(arena, global_position, accent, 72.0, "slash", dir.angle())
		"shockwave_slam":
			AudioManager.play_sfx("explosion", 0.05, 1.0)
			SkillExecutor.spawn_vfx(arena, global_position, accent, 165.0, "nova")
			if is_instance_valid(arena.player) and arena.player.has_method("add_screen_shake"):
				arena.player.add_screen_shake(6.5)
			if arena.player.global_position.distance_to(global_position) <= 155.0:
				arena.player.take_damage(damage * 1.15)
			# Leque direcionado adicional para o Shogun e Valkyrie
			if pattern_type != "oni":
				for k in [-0.3, 0.0, 0.3]:
					_spawn_boss_orb(dir.rotated(k), 300.0, accent)


func _draw() -> void:
	if _telegraph_timer <= 0.0:
		return
	var accent: Color = boss_data.get("accent", Color("#FF1744"))
	var t := 1.0 - clampf(_telegraph_timer / 0.55, 0.0, 1.0)
	if _pending_action == "shockwave_slam":
		draw_circle(Vector2.ZERO, 155.0 * t, Color(accent.r, accent.g, accent.b, 0.16))
		draw_arc(Vector2.ZERO, 155.0, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.8), 3.0)
	else:
		draw_arc(Vector2.ZERO, lerpf(32.0, 68.0, t), 0.0, TAU, 28, Color(accent.r, accent.g, accent.b, 0.78), 2.5)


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
		arena.spawn_floating_text(global_position + Vector2(0, -32), "%d" % int(roundf(final_dmg)), (Color("#FFD740") if is_crit else tint), is_crit)
	AudioManager.play_sfx("hit", 0.1, -6.0)

	if hp <= 0.0:
		_die()


func _die() -> void:
	_is_dead = true
	remove_from_group("enemies")
	remove_from_group("bosses")
	set_physics_process(false)
	$CollisionShape2D.set_deferred("disabled", true)
	RunState.kills += 1
	RunState.bosses_killed += 1
	AudioManager.play_sfx("explosion", 0.0, 2.0)
	SkillExecutor.spawn_vfx(arena, global_position, Color("#FFD740"), 165.0, "nova")
	SkillExecutor.spawn_vfx(arena, global_position, Color("#FF4081"), 100.0, "burst")
	if is_instance_valid(arena.player) and arena.player.has_method("add_screen_shake"):
		arena.player.add_screen_shake(8.5)

	for i in 6:
		var xp_p := PICKUP_SCENE.instantiate()
		xp_p.global_position = global_position + Vector2.RIGHT.rotated(TAU * float(i) / 6.0) * 26.0
		xp_p.kind = "xp_big"
		xp_p.value = int(float(xp_reward) / 6.0)
		xp_p.arena = arena
		arena.add_entity(xp_p)

		var coin_p := PICKUP_SCENE.instantiate()
		coin_p.global_position = global_position + Vector2.RIGHT.rotated(TAU * float(i) / 6.0 + 0.3) * 32.0
		coin_p.kind = "coin"
		coin_p.value = int(float(coin_reward) / 6.0)
		coin_p.arena = arena
		arena.add_entity(coin_p)

	sprite.play("death")
	await sprite.animation_finished
	queue_free()
