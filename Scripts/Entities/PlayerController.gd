extends Node3D
## Herói 3D: movimento (teclado/gamepad/toque), mira por mouse projetado no chão, auto-mira,
## esquiva com invencibilidade, ataques, habilidades, poderes automáticos, buffs e cosméticos.

signal died
signal leveled_up(new_level: int)
signal skill_used(skill_id: String)

const RADIUS := 0.42
const DODGE_COOLDOWN := 1.15
const DODGE_DURATION := 0.3
const DODGE_SPEED := 17.0
const SKILL_ACTIONS := [&"skill_1", &"skill_2", &"skill_3"]

var arena: Node3D
var rig: CharacterRig
var touch_controls: Control = null
var aim_dir: Vector3 = Vector3(0, 0, 1)
var velocity: Vector3 = Vector3.ZERO
var combo_step: int = 0

var _attack_timer: float = 0.0
var _skill_cooldowns: Dictionary = {}
var _auto_timers: Dictionary = {}
var _dodge_cd: float = 0.0

var _invuln_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_vel: Vector3 = Vector3.ZERO
var _spin_timer: float = 0.0

var _shield_timer: float = 0.0
var _shield_reduction: float = 0.0
var _titan_timer: float = 0.0
var _overdrive_timer: float = 0.0
var _is_dead: bool = false
var _afterimage_timer: float = 0.0
var _aura_phase: float = 0.0
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _mouse_aim_timer: float = 0.0
var _mouse_attacking := false

var _shield_fx: MeshInstance3D
var _titan_fx: MeshInstance3D
var _overdrive_fx: CPUParticles3D
var _hero_accent: Color = Color.WHITE


func _ready() -> void:
	add_to_group("player")
	var hero: Dictionary = GameData.HEROES[RunState.hero_id]
	_hero_accent = hero.get("accent", Color.WHITE)
	rig = ModelFactory.create_rig(ModelFactory.hero_key(RunState.hero_id, RunState.skin_id))
	add_child(rig)
	rig.set_cast_shadows(arena == null or bool(arena.high_quality))
	rig.face(aim_dir, true)
	_setup_aura_cosmetic()
	_build_buff_fx()
	for sid in RunState.active_skills.keys():
		_skill_cooldowns[sid] = 0.0


func _setup_aura_cosmetic() -> void:
	var aura_id: String = str(SaveManager.data.get("equipped_aura", "aura_none"))
	var aura := GameData.get_cosmetic_aura(aura_id)
	var col: Color = aura["color"]
	if col.a <= 0.01:
		return
	var em := Fx.emitter(Color(col.r, col.g, col.b, 0.9), 22, 0.8, Vector3(0.35, 0.1, 0.35), Vector3(0, 1.4, 0), 0.2)
	em.position.y = 0.2
	add_child(em)


func _build_buff_fx() -> void:
	_shield_fx = MeshInstance3D.new()
	_shield_fx.mesh = ModelFactory.unit_sphere(16)
	_shield_fx.material_override = ModelFactory.additive_material(Color("#80D8FF"), 0.28)
	_shield_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_fx.scale = Vector3(1.9, 2.2, 1.9)
	_shield_fx.position.y = 0.95
	_shield_fx.visible = false
	add_child(_shield_fx)

	_titan_fx = Fx.ring(1.3, Color("#FFD740"), 1)
	_titan_fx.visible = false
	add_child(_titan_fx)

	_overdrive_fx = Fx.emitter(Color("#18FFFF"), 18, 0.5, Vector3(0.3, 0.6, 0.3), Vector3(0, 1.2, 0), 0.18)
	_overdrive_fx.position.y = 0.8
	_overdrive_fx.emitting = false
	add_child(_overdrive_fx)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_update_timers(delta)
	_update_aim(delta)
	_handle_movement(delta)
	_handle_combat()
	_handle_auto_powers(delta)
	_update_visuals(delta)


func _update_timers(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_shield_timer = maxf(0.0, _shield_timer - delta)
	if _shield_timer <= 0.0:
		_shield_reduction = 0.0
	if _titan_timer > 0.0:
		_titan_timer -= delta
		if _titan_timer <= 0.0:
			RunState.temp_damage_bonus = 0.0
			rig.set_overlay(null)
	if _overdrive_timer > 0.0:
		_overdrive_timer -= delta
		if _overdrive_timer <= 0.0 and _titan_timer <= 0.0:
			rig.set_overlay(null)
	if _spin_timer > 0.0:
		_spin_timer -= delta
		if _spin_timer <= 0.0:
			rig.spin_attack = false
	_aura_phase += delta

	if (_dash_timer > 0.0 or _overdrive_timer > 0.0) and arena != null:
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.04 if _dash_timer > 0.0 else 0.12
			_spawn_afterimage()

	for sid in _skill_cooldowns:
		_skill_cooldowns[sid] = maxf(0.0, float(_skill_cooldowns[sid]) - delta)


func _using_touch() -> bool:
	return touch_controls != null and touch_controls.visible


func _unhandled_input(event: InputEvent) -> void:
	# Cliques já usados pela interface e o mouse emulado pelo toque não
	# devem disparar um ataque ao pausar ou movimentar o joystick.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_attacking = event.pressed and not _using_touch()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_attacking = false


func _update_aim(delta: float) -> void:
	var joy_aim := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if joy_aim.length() > 0.35:
		aim_dir = Vector3(joy_aim.x, 0, joy_aim.y).normalized()
		return

	var using_touch := _using_touch()
	var auto_aim := bool(SaveManager.get_option("auto_aim", true))
	var mp := get_viewport().get_mouse_position()
	if mp.distance_squared_to(_last_mouse_pos) > 4.0:
		_last_mouse_pos = mp
		_mouse_aim_timer = 1.2
	_mouse_aim_timer = maxf(0.0, _mouse_aim_timer - delta)

	var mouse_dir := Vector3.ZERO
	if not using_touch and arena != null:
		var gp: Variant = arena.get_mouse_ground_point()
		if gp != null:
			var v := GameConst.flat((gp as Vector3) - global_position)
			if v.length() > 0.25:
				mouse_dir = v.normalized()

	if not using_touch and mouse_dir != Vector3.ZERO and (_mouse_attacking or not auto_aim):
		aim_dir = mouse_dir
		return

	if arena != null and (using_touch or auto_aim):
		var nearest: Node3D = arena.get_nearest_enemy(global_position, 13.0)
		if nearest != null:
			aim_dir = GameConst.flat(nearest.global_position - global_position).normalized()
			return

	if velocity.length() > 0.3:
		aim_dir = GameConst.flat(velocity).normalized()
		return
	if mouse_dir != Vector3.ZERO and _mouse_aim_timer > 0.0:
		aim_dir = mouse_dir


func _handle_movement(delta: float) -> void:
	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = _dash_vel
		_move(delta)
		return

	var input_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _using_touch():
		var t_vec: Vector2 = touch_controls.move_vector
		if t_vec.length() > 0.05:
			input_vec = t_vec
	var spd: float = RunState.move_speed * GameConst.U * (1.25 if _overdrive_timer > 0.0 else 1.0)
	var target_vel := Vector3(input_vec.x, 0, input_vec.y) * spd
	velocity = velocity.lerp(target_vel, minf(1.0, delta * 16.0))

	var dodge_pressed := Input.is_action_just_pressed("dodge")
	if _using_touch() and bool(touch_controls.consume_dodge()):
		dodge_pressed = true
	if dodge_pressed and _dodge_cd <= 0.0:
		_do_dodge(input_vec)

	_move(delta)


func _move(delta: float) -> void:
	var pos := global_position + velocity * delta
	if arena != null:
		pos = arena.resolve_obstacles(pos, RADIUS)
		pos = arena.clamp_to_arena(pos)
	pos.y = 0.0
	global_position = pos


func _do_dodge(input_vec: Vector2) -> void:
	var dir := Vector3(input_vec.x, 0, input_vec.y)
	if dir.length() < 0.2:
		dir = aim_dir
	dir = dir.normalized()
	_dodge_cd = DODGE_COOLDOWN - 0.07 * int(RunState.passive_powers.get("wind_step", 0))
	_dash_vel = dir * DODGE_SPEED
	_dash_timer = DODGE_DURATION
	grant_invulnerability(DODGE_DURATION + 0.1)
	rig.face(dir, true)
	rig.play_roll(DODGE_DURATION)
	AudioManager.play_sfx("dash", 0.1, -4.0)
	if arena != null:
		if RunState.passive_powers.has("frost_echo"):
			SkillExecutor.execute_auto_power(arena, self, "frost_echo")
		Fx.burst(arena.entities, global_position + Vector3(0, 0.2, 0), Color(0.85, 0.85, 1.0, 0.8), 8, 3.0, 0.4, 0.3, 1.0, 50.0)


func _handle_combat() -> void:
	var hero: Dictionary = GameData.HEROES[RunState.hero_id]
	var using_touch := _using_touch()
	var touch_atk: bool = using_touch and bool(touch_controls.consume_attack())
	if _mouse_attacking and (using_touch or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		_mouse_attacking = false
	var atk_pressed := touch_atk or Input.is_action_pressed("attack") or _mouse_attacking
	if atk_pressed and _attack_timer <= 0.0 and _dash_timer <= 0.0:
		var spd_bonus: float = RunState.attack_speed_mult * (1.55 if _overdrive_timer > 0.0 else 1.0)
		_attack_timer = maxf(0.11, float(hero["attack_cooldown"]) / spd_bonus)
		rig.face(aim_dir, true)
		SkillExecutor.execute_basic_attack(arena, self, aim_dir)

	var hero_skills: Array = hero["skills"]
	for i in mini(SKILL_ACTIONS.size(), hero_skills.size()):
		var sid: String = str(hero_skills[i])
		if not RunState.active_skills.has(sid):
			continue
		var touch_sk: bool = using_touch and bool(touch_controls.consume_skill(i))
		if (touch_sk or Input.is_action_just_pressed(SKILL_ACTIONS[i])) and float(_skill_cooldowns.get(sid, 0.0)) <= 0.0:
			var cd := RunState.get_effective_cooldown(sid)
			_skill_cooldowns[sid] = cd
			rig.face(aim_dir, true)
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


func _update_visuals(_delta: float) -> void:
	var spd := GameConst.flat(velocity).length()
	var max_spd: float = maxf(1.0, RunState.move_speed * GameConst.U)
	rig.move_amount = clampf(spd / max_spd, 0.0, 1.0) if _dash_timer <= 0.0 else 0.0
	rig.anim_speed = 1.0 + (0.25 if _overdrive_timer > 0.0 else 0.0)
	if _dash_timer <= 0.0:
		if _attack_timer > 0.05 or rig.move_amount < 0.15:
			rig.face(aim_dir)
		else:
			rig.face(velocity)

	_shield_fx.visible = _shield_timer > 0.0
	if _shield_fx.visible:
		var pulse := 1.0 + sin(_aura_phase * 6.0) * 0.04
		_shield_fx.scale = Vector3(1.9, 2.2, 1.9) * pulse
		_shield_fx.rotation.y += 0.02
	_titan_fx.visible = _titan_timer > 0.0
	_overdrive_fx.emitting = _overdrive_timer > 0.0
	# Piscar durante a invencibilidade pós-dano.
	if _invuln_timer > 0.0 and _dash_timer <= 0.0 and _invuln_timer < 0.5:
		rig.visible = int(_invuln_timer * 20.0) % 2 == 0
	else:
		rig.visible = true


func trigger_dash(dir: Vector3, speed_m: float, duration: float, invuln: bool = true) -> void:
	var d := GameConst.flat(dir).normalized() if dir.length() > 0.1 else aim_dir
	_dash_vel = d * speed_m
	_dash_timer = duration
	_afterimage_timer = 0.0
	rig.face(d, true)
	if arena != null:
		SkillExecutor.spawn_vfx(arena, global_position, _hero_accent, 1.05, "slash", GameConst.angle_of(-d))
	if invuln:
		grant_invulnerability(duration + 0.12)


func teleport_to(pos: Vector3) -> void:
	var p := pos
	if arena != null:
		p = arena.resolve_obstacles(arena.clamp_to_arena(p), RADIUS)
	p.y = 0.0
	global_position = p


func start_spin(duration: float) -> void:
	_spin_timer = duration
	rig.spin_attack = true


func do_slam_hop() -> void:
	rig.play_hop(0.9, 0.3)


func _spawn_afterimage() -> void:
	if arena == null or rig == null:
		return
	var ghost := Node3D.new()
	var mat := ModelFactory.additive_material(_hero_accent, 0.32)
	arena.add_entity(ghost)
	for mi in rig.meshes:
		if not mi.is_visible_in_tree():
			continue
		var g := MeshInstance3D.new()
		g.mesh = mi.mesh
		g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(g)
		g.global_transform = mi.global_transform
	var tw := ghost.create_tween()
	tw.tween_interval(0.16)
	tw.finished.connect(ghost.queue_free)


func grant_invulnerability(duration: float) -> void:
	_invuln_timer = maxf(_invuln_timer, duration)


func activate_shield(duration: float, reduction: float) -> void:
	_shield_timer = duration
	_shield_reduction = reduction


func activate_titan_buff(duration: float, dmg_bonus: float) -> void:
	_titan_timer = duration
	RunState.temp_damage_bonus = dmg_bonus
	rig.set_overlay(ModelFactory.overlay_material(Color(1.0, 0.75, 0.2, 0.3)))


func activate_overdrive(duration: float) -> void:
	_overdrive_timer = maxf(_overdrive_timer, duration)
	if _titan_timer <= 0.0:
		rig.set_overlay(ModelFactory.overlay_material(Color(0.1, 0.9, 1.0, 0.22)))


func add_screen_shake(amount: float) -> void:
	if arena != null:
		arena.add_screen_shake(amount)


func take_damage(raw_amount: float) -> void:
	if _is_dead or _invuln_timer > 0.0:
		return
	var dmg := maxf(2.0, raw_amount - RunState.armor)
	if _shield_timer > 0.0:
		dmg *= (1.0 - _shield_reduction)

	RunState.hp = maxf(0.0, RunState.hp - dmg)
	_invuln_timer = 0.5
	rig.play_hit()
	rig.flash(0.12, Color(1.0, 0.2, 0.2, 0.7))
	add_screen_shake(0.32)
	AudioManager.play_sfx("player_hurt", 0.08, 0.0)
	if arena != null:
		arena.spawn_floating_text(global_position + Vector3(0, 2.2, 0), "-%d" % int(roundf(dmg)), Color("#FF5252"), true)
		if arena.hud != null and arena.hud.has_method("flash_damage"):
			arena.hud.flash_damage()
	if RunState.hp <= 0.0:
		_die()


func _die() -> void:
	_is_dead = true
	velocity = Vector3.ZERO
	rig.visible = true
	rig.play_death()
	AudioManager.play_sfx("game_over", 0.0, 0.0)
	if arena != null:
		SkillExecutor.spawn_vfx(arena, global_position, Color("#FF5252"), 2.5, "nova")
	await rig.death_finished
	await get_tree().create_timer(0.6, false).timeout
	died.emit()


func collect_xp(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	var gained_levels := RunState.add_xp(amount)
	if gained_levels > 0:
		AudioManager.play_sfx("level_up", 0.03, 0.0)
		RunState.heal(RunState.max_hp * 0.12)
		SkillExecutor.spawn_vfx(arena, global_position, Color("#FFD740"), 3.0, "nova")
		SkillExecutor.spawn_vfx(arena, global_position, Color("#80D8FF"), 2.0, "sky_beam")
		add_screen_shake(0.3)
		if arena != null:
			arena.spawn_floating_text(global_position + Vector3(0, 2.6, 0), "LEVEL UP!", Color("#FFD740"), true)
		leveled_up.emit(RunState.level)


func get_basic_attack_cooldown_remaining() -> float:
	return _attack_timer


func get_skill_cooldown_remaining(skill_id: String) -> float:
	return float(_skill_cooldowns.get(skill_id, 0.0))


func get_dodge_cooldown_remaining() -> float:
	return _dodge_cd
