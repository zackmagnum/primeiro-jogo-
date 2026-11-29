extends CharacterBody2D
## Controlador do jogador: movimentação WASD/Setas/Gamepad, mira via Mouse ou
## Gamepad/Auto-Aim, animações (idle/run/attack/hit/death), ataques, skills e cosméticos.

signal died
signal leveled_up(new_level: int)
signal skill_used(skill_id: String)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var aura_particles: CPUParticles2D = $AuraParticles
@onready var camera: Camera2D = $Camera2D

var arena: Node2D
var touch_controls: Control = null
var aim_dir: Vector2 = Vector2.RIGHT
var combo_step: int = 0

var _attack_timer: float = 0.0
var _skill_cooldowns: Dictionary = {}
var _auto_timers: Dictionary = {}

var _invuln_timer: float = 0.0
var _hit_anim_timer: float = 0.0
var _attack_anim_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_vel: Vector2 = Vector2.ZERO

var _shield_timer: float = 0.0
var _shield_reduction: float = 0.0
var _titan_timer: float = 0.0
var _titan_dmg_bonus: float = 0.0
var _overdrive_timer: float = 0.0
var _is_dead: bool = false
var _shake_strength: float = 0.0
var _aura_phase: float = 0.0
var _afterimage_timer: float = 0.0
var _was_aura_active: bool = false


func _ready() -> void:
	add_to_group("player")
	_setup_appearance()
	_setup_aura_cosmetic()
	for sid in RunState.active_skills.keys():
		_skill_cooldowns[sid] = 0.0


func _setup_appearance() -> void:
	var skin := GameData.get_skin_data(RunState.hero_id, RunState.skin_id)
	var path: String = str(skin.get("sprite", "res://Sprites/Characters/blaze_kun_default.png"))
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fsize := SpriteFactory.get_detected_frame_size(path, 32, 4)
	sprite.sprite_frames = SpriteFactory.get_character_frames(path, fsize)
	var sc := 2.1 * (32.0 / float(fsize)) * 1.08
	sprite.scale = Vector2(sc, sc)
	sprite.play("idle")
	queue_redraw()


func _setup_aura_cosmetic() -> void:
	var aura_id: String = str(SaveManager.data.get("equipped_aura", "aura_none"))
	var aura := GameData.get_cosmetic_aura(aura_id)
	var col: Color = aura["color"]
	if col.a <= 0.01:
		aura_particles.emitting = false
	else:
		aura_particles.color = col
		aura_particles.emitting = true


func set_camera_limits(bounds: Rect2) -> void:
	if camera == null:
		return
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
	_update_responsive_camera()


func _update_responsive_camera() -> void:
	if camera == null:
		return
	var vp := get_viewport_rect().size
	if SaveManager.should_show_touch_controls() or vp.x < vp.y:
		camera.zoom = Vector2(0.95, 0.95)
	else:
		camera.zoom = Vector2(1.15, 1.15)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	_update_timers(delta)
	_update_aim()
	_handle_movement(delta)
	_handle_combat(delta)
	_handle_auto_powers(delta)
	_update_animations()
	_update_camera_shake(delta)


func _update_timers(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_hit_anim_timer = maxf(0.0, _hit_anim_timer - delta)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
	_shield_timer = maxf(0.0, _shield_timer - delta)
	if _shield_timer <= 0.0:
		_shield_reduction = 0.0
	if _titan_timer > 0.0:
		_titan_timer -= delta
		if _titan_timer <= 0.0:
			_titan_dmg_bonus = 0.0
			RunState.temp_damage_bonus = 0.0
			sprite.modulate = Color.WHITE
	if _overdrive_timer > 0.0:
		_overdrive_timer -= delta
	_aura_phase += delta * 5.2

	if (_dash_timer > 0.0 or _overdrive_timer > 0.0) and arena != null:
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.045 if _dash_timer > 0.0 else 0.11
			_spawn_afterimage()

	for sid in _skill_cooldowns.keys():
		_skill_cooldowns[sid] = maxf(0.0, float(_skill_cooldowns[sid]) - delta)

	var aura_active := (_shield_timer > 0.0 or _titan_timer > 0.0 or _overdrive_timer > 0.0)
	if aura_active or _was_aura_active:
		_was_aura_active = aura_active
		queue_redraw()


func _draw() -> void:
	# Sombra de contato no chão para dar profundidade ao herói
	draw_set_transform(Vector2(0, 22.0), 0.0, Vector2(1.0, 0.44))
	draw_circle(Vector2.ZERO, 20.0, Color(0.03, 0.02, 0.08, 0.44))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _shield_timer > 0.0:
		var pulse := 1.0 + sin(_aura_phase * 1.4) * 0.06
		draw_circle(Vector2.ZERO, 31.0 * pulse, Color(0.35, 0.85, 1.0, 0.16))
		draw_arc(Vector2.ZERO, 31.0 * pulse, 0.0, TAU, 32, Color("#80D8FF"), 2.6)
		draw_arc(Vector2.ZERO, 35.0 * pulse, _aura_phase, _aura_phase + PI * 1.2, 20, Color(1.0, 1.0, 1.0, 0.72), 1.8)
	if _titan_timer > 0.0:
		var t_r := 36.0 + sin(_aura_phase * 2.0) * 2.5
		draw_circle(Vector2.ZERO, t_r, Color(1.0, 0.75, 0.15, 0.12))
		draw_arc(Vector2.ZERO, t_r, 0.0, TAU, 32, Color("#FFD740"), 3.2)
		draw_arc(Vector2.ZERO, t_r + 5.0, -_aura_phase * 1.3, -_aura_phase * 1.3 + PI * 1.5, 24, Color("#FF9100"), 2.0)
	if _overdrive_timer > 0.0:
		draw_arc(Vector2.ZERO, 28.0, _aura_phase * 2.4, _aura_phase * 2.4 + PI * 1.3, 22, Color("#18FFFF"), 2.4)
		draw_arc(Vector2.ZERO, 33.0, -_aura_phase * 2.0, -_aura_phase * 2.0 + PI, 18, Color("#FF4081"), 2.0)


func _update_aim() -> void:
	var joy_aim := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if joy_aim.length() > 0.35:
		aim_dir = joy_aim.normalized()
		return

	var using_touch: bool = (touch_controls != null and touch_controls.visible)
	if not using_touch and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not bool(SaveManager.get_option("auto_aim", true))):
		var m_vec := get_global_mouse_position() - global_position
		if m_vec.length() > 8.0:
			aim_dir = m_vec.normalized()
			return

	if arena != null and (using_touch or bool(SaveManager.get_option("auto_aim", true))):
		var nearest: Node2D = arena.get_nearest_enemy(global_position, 520.0)
		if nearest != null:
			aim_dir = (nearest.global_position - global_position).normalized()
			return

	if using_touch and velocity.length() > 12.0:
		aim_dir = velocity.normalized()
		return

	if not using_touch:
		var m_pos := get_global_mouse_position() - global_position
		if m_pos.length() > 10.0:
			aim_dir = m_pos.normalized()


func _handle_movement(delta: float) -> void:
	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = _dash_vel
		move_and_slide()
		if arena != null:
			global_position = arena.clamp_to_arena(global_position)
		return

	var input_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if touch_controls != null and touch_controls.visible:
		var t_vec: Vector2 = touch_controls.move_vector
		if t_vec.length() > 0.05:
			input_vec = t_vec
	var spd := RunState.move_speed * (1.25 if _overdrive_timer > 0.0 else 1.0)
	velocity = input_vec * spd
	move_and_slide()
	if arena != null:
		global_position = arena.clamp_to_arena(global_position)

	if absf(input_vec.x) > 0.1:
		sprite.flip_h = input_vec.x < 0.0
	elif absf(aim_dir.x) > 0.15:
		sprite.flip_h = aim_dir.x < 0.0


func _handle_combat(_delta: float) -> void:
	var hero: Dictionary = GameData.HEROES[RunState.hero_id]
	var using_touch: bool = (touch_controls != null and touch_controls.visible)
	var touch_atk: bool = (using_touch and bool(touch_controls.attack_held))
	var atk_pressed: bool = touch_atk or Input.is_action_pressed("attack") or (not using_touch and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if atk_pressed and _attack_timer <= 0.0:
		var spd_bonus := RunState.attack_speed_mult * (1.55 if _overdrive_timer > 0.0 else 1.0)
		_attack_timer = maxf(0.11, float(hero["attack_cooldown"]) / spd_bonus)
		_attack_anim_timer = 0.24
		SkillExecutor.execute_basic_attack(arena, self, aim_dir)

	var hero_skills: Array = hero["skills"]
	var actions := ["skill_1", "skill_2", "skill_3"]
	for i in mini(actions.size(), hero_skills.size()):
		var sid: String = str(hero_skills[i])
		if not RunState.active_skills.has(sid):
			continue
		var touch_sk: bool = (using_touch and bool(touch_controls.consume_skill(i)))
		if (touch_sk or Input.is_action_just_pressed(actions[i])) and float(_skill_cooldowns.get(sid, 0.0)) <= 0.0:
			var cd := RunState.get_effective_cooldown(sid)
			_skill_cooldowns[sid] = cd
			_attack_anim_timer = 0.28
			SkillExecutor.execute_skill(arena, self, sid, aim_dir)
			skill_used.emit(sid)


func _handle_auto_powers(delta: float) -> void:
	for pid in ["lightning_orb", "orbital_blades"]:
		if not RunState.passive_powers.has(pid):
			continue
		var t := float(_auto_timers.get(pid, 0.5)) - delta
		if t <= 0.0:
			t = RunState.get_effective_cooldown(pid)
			SkillExecutor.execute_auto_power(arena, self, pid)
		_auto_timers[pid] = t


func _update_animations() -> void:
	if _hit_anim_timer > 0.0:
		if sprite.animation != "hit":
			sprite.play("hit")
	elif _attack_anim_timer > 0.0:
		if sprite.animation != "attack":
			sprite.play("attack")
	elif velocity.length() > 15.0:
		if sprite.animation != "run":
			sprite.play("run")
	else:
		if sprite.animation != "idle":
			sprite.play("idle")


func _update_camera_shake(delta: float) -> void:
	if camera == null:
		return
	if _shake_strength > 0.1 and bool(SaveManager.get_option("screen_shake", true)):
		camera.offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
		_shake_strength = lerpf(_shake_strength, 0.0, delta * 12.0)
	else:
		camera.offset = Vector2.ZERO


func add_screen_shake(amount: float) -> void:
	_shake_strength = maxf(_shake_strength, amount)


func trigger_dash(dir: Vector2, speed: float, duration: float, invuln: bool = true) -> void:
	var d := dir.normalized() if dir.length() > 0.1 else aim_dir
	_dash_vel = d * speed
	_dash_timer = duration
	_afterimage_timer = 0.0
	if arena != null:
		var hcol: Color = GameData.HEROES[RunState.hero_id].get("accent", Color.WHITE)
		SkillExecutor.spawn_vfx(arena, global_position, hcol, 42.0, "slash", (-d).angle())
	if invuln:
		grant_invulnerability(duration + 0.12)


func _spawn_afterimage() -> void:
	if sprite == null or sprite.sprite_frames == null or arena == null:
		return
	var tex: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.flip_h = sprite.flip_h
	ghost.scale = sprite.scale
	ghost.global_position = global_position
	var hero_col: Color = GameData.HEROES.get(RunState.hero_id, {}).get("accent", Color("#80D8FF"))
	ghost.modulate = Color(hero_col.r, hero_col.g, hero_col.b, 0.65)
	ghost.material = GameData.get_additive_material()
	arena.add_entity(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw.finished.connect(ghost.queue_free)


func grant_invulnerability(duration: float) -> void:
	_invuln_timer = maxf(_invuln_timer, duration)


func activate_shield(duration: float, reduction: float) -> void:
	_shield_timer = duration
	_shield_reduction = reduction


func activate_titan_buff(duration: float, dmg_bonus: float) -> void:
	_titan_timer = duration
	_titan_dmg_bonus = dmg_bonus
	RunState.temp_damage_bonus = dmg_bonus
	sprite.modulate = Color("#FFE082")


func activate_overdrive(duration: float) -> void:
	_overdrive_timer = maxf(_overdrive_timer, duration)


func take_damage(raw_amount: float) -> void:
	if _is_dead or _invuln_timer > 0.0:
		return

	var dmg := maxf(2.0, raw_amount - RunState.armor)
	if _shield_timer > 0.0:
		dmg *= (1.0 - _shield_reduction)

	RunState.hp = maxf(0.0, RunState.hp - dmg)
	_invuln_timer = 0.42
	_hit_anim_timer = 0.22
	add_screen_shake(6.5)
	AudioManager.play_sfx("player_hurt", 0.08, 0.0)
	if arena != null:
		arena.spawn_floating_text(global_position + Vector2(0, -24), "-%d" % int(roundf(dmg)), Color("#FF5252"))

	if RunState.hp <= 0.0:
		_die()


func _die() -> void:
	_is_dead = true
	velocity = Vector2.ZERO
	sprite.play("death")
	AudioManager.play_sfx("game_over", 0.0, 0.0)
	await sprite.animation_finished
	died.emit()


func collect_xp(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	var gained_levels := RunState.add_xp(amount)
	if gained_levels > 0:
		AudioManager.play_sfx("level_up", 0.03, 0.0)
		RunState.heal(RunState.max_hp * 0.12)
		SkillExecutor.spawn_vfx(arena, global_position, Color("#FFD740"), 120.0, "nova")
		SkillExecutor.spawn_vfx(arena, global_position, Color("#80D8FF"), 80.0, "sky_beam")
		add_screen_shake(4.5)
		if arena != null:
			arena.spawn_floating_text(global_position + Vector2(0, -34), "LEVEL UP!", Color("#FFD740"), true)
		leveled_up.emit(RunState.level)


func get_basic_attack_cooldown_remaining() -> float:
	return _attack_timer


func get_skill_cooldown_remaining(skill_id: String) -> float:
	return float(_skill_cooldowns.get(skill_id, 0.0))
