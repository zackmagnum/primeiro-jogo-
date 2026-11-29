class_name SkillExecutor
extends RefCounted
## Executa ataques básicos, habilidades únicas dos 5 heróis e poderes automáticos.
## Cenas pré-carregadas para eliminar micro-travamentos em hordas grandes.

const PROJ_SCENE := preload("res://Scenes/Gameplay/Projectile.tscn")
const HAZARD_SCENE := preload("res://Scenes/Gameplay/HazardZone.tscn")
const DRONE_SCENE := preload("res://Scenes/Gameplay/HoloDrone.tscn")
const VFX_SCENE := preload("res://Scenes/Gameplay/VfxBurst.tscn")

static func _rs() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("RunState")

static func _gd() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("GameData")

static func _am() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("AudioManager")


static func execute_basic_attack(arena: Node2D, player: CharacterBody2D, aim_dir: Vector2) -> void:
	var rs := _rs()
	var am := _am()
	var hero_id := str(rs.hero_id)
	var dmg: float = rs.get_effective_damage(1.0)

	match hero_id:
		"blaze_kun":
			am.play_sfx("slash", 0.08, -2.0)
			_spawn_proj(arena, player.global_position + aim_dir * 16.0, aim_dir, 460.0, dmg, 1, Color("#FF7043"), 0.42, 2, 1.5, 22.0)
			_melee_cone_hit(arena, player.global_position, aim_dir, 86.0, 0.35, dmg * 0.65, 130.0, Color("#FF5722"))
		"shadow_blade":
			am.play_sfx("slash", 0.12, -3.0)
			var perp := Vector2(-aim_dir.y, aim_dir.x)
			_spawn_proj(arena, player.global_position + perp * 7.0, aim_dir, 650.0, dmg * 0.62, 2, Color("#E040FB"), 0.72, 1, 1.15)
			_spawn_proj(arena, player.global_position - perp * 7.0, aim_dir, 650.0, dmg * 0.62, 2, Color("#B388FF"), 0.72, 1, 1.15)
		"mystic_girl":
			am.play_sfx("magic", 0.08, -4.0)
			_spawn_proj(arena, player.global_position + aim_dir * 14.0, aim_dir, 430.0, dmg, 3, Color("#80D8FF"), 1.25, 1, 1.35, 0.0, true)
		"iron_fist":
			am.play_sfx("hit", 0.1, -1.0)
			var step := int(player.combo_step) % 3
			player.combo_step = (step + 1) % 3
			if step < 2:
				_melee_cone_hit(arena, player.global_position, aim_dir, 92.0, 0.35, dmg * 1.05, 180.0, Color("#FFD54F"))
				_spawn_proj(arena, player.global_position + aim_dir * 16.0, aim_dir, 360.0, dmg * 0.75, 4, Color("#FFAB40"), 0.25, 2, 1.4)
			else:
				am.play_sfx("explosion", 0.08, -4.0)
				_melee_cone_hit(arena, player.global_position, aim_dir, 125.0, 0.15, dmg * 1.65, 320.0, Color("#FFD740"))
				spawn_vfx(arena, player.global_position + aim_dir * 42.0, Color("#FFD740"), 88.0, "nova")
				if player.has_method("add_screen_shake"):
					player.add_screen_shake(4.2)
				_spawn_proj(arena, player.global_position + aim_dir * 18.0, aim_dir, 460.0, dmg * 1.2, 4, Color("#FFD740"), 0.45, 4, 2.0)
		"cyber_cat":
			am.play_sfx("laser", 0.09, -3.0)
			spawn_vfx(arena, player.global_position + aim_dir * 16.0, Color("#00E5FF"), 20.0, "hit", aim_dir.angle())
			var spread := 0.08
			_spawn_proj(arena, player.global_position + aim_dir * 14.0, aim_dir.rotated(-spread), 720.0, dmg * 0.58, 5, Color("#00E5FF"), 0.75, 1, 1.2)
			_spawn_proj(arena, player.global_position + aim_dir * 14.0, aim_dir.rotated(spread), 720.0, dmg * 0.58, 5, Color("#FF4081"), 0.75, 1, 1.2)


static func execute_skill(arena: Node2D, player: CharacterBody2D, skill_id: String, aim_dir: Vector2) -> void:
	var rs := _rs()
	var am := _am()
	var lv := int(rs.active_skills.get(skill_id, 1))
	var is_evo := lv >= 5
	var dmg: float = rs.get_effective_damage(rs.get_skill_power_mult(skill_id))
	var area: float = float(rs.area_mult) * (1.28 if is_evo else 1.0)

	match skill_id:
		"crimson_meteor":
			am.play_sfx("fireball", 0.06, 0.0)
			var p := _spawn_proj(arena, player.global_position + aim_dir * 18.0, aim_dir, 420.0, dmg, 0, Color("#FF3D00"), 1.05, 1, 2.1 * area)
			p.explode_radius = 96.0 * area
			p.explode_clusters = 4 if is_evo else 0
		"solar_nova":
			am.play_sfx("explosion", 0.08, -1.0)
			var r := 150.0 * area
			_aoe_burst(arena, player.global_position, r, dmg, 290.0, Color("#FF9100"), true)
			if is_evo:
				_spawn_hazard(arena, player.global_position, r * 0.7, dmg * 0.35, 2.5, "fire_pool", Color("#FF5722"))
		"blaze_rush":
			am.play_sfx("dash", 0.06, 0.0)
			player.trigger_dash(aim_dir, 640.0, 0.28, true)
			var count := 5 if is_evo else 3
			for i in count:
				_spawn_hazard(arena, player.global_position + aim_dir * float(i * 42), 54.0 * area, dmg * 0.42, 3.0, "fire_pool", Color("#FF5722"))
		"phantom_shuriken":
			am.play_sfx("slash", 0.1, -2.0)
			var total := 7 if is_evo else (2 + lv)
			var fan := 0.72
			for i in total:
				var frac := (float(i) / maxf(1.0, float(total - 1))) - 0.5
				var dir := aim_dir.rotated(frac * fan)
				_spawn_proj(arena, player.global_position + dir * 14.0, dir, 620.0, dmg * 0.75, 2, Color("#E040FB"), 1.0, 4 + lv, 1.35 * area)
		"shadow_step":
			am.play_sfx("dash", 0.09, 0.0)
			var start_p := player.global_position
			var dist := 240.0 if is_evo else 190.0
			var end_p: Vector2 = arena.clamp_to_arena(start_p + aim_dir * dist)
			_line_slash(arena, start_p, end_p, 64.0 * area, dmg, Color("#EA80FC"), true)
			player.global_position = end_p
			player.grant_invulnerability(0.45)
			spawn_vfx(arena, start_p, Color("#7C4DFF"), 42.0)
			spawn_vfx(arena, end_p, Color("#E040FB"), 56.0)
		"blade_tempest":
			am.play_sfx("slash", 0.06, 0.0)
			var rad := 135.0 * area
			var hz := _spawn_hazard(arena, player.global_position, rad, dmg * 0.55, 2.8, "blade_vortex", Color("#B388FF"))
			hz.follow_target = player
			if is_evo:
				for i in 8:
					var d := Vector2.RIGHT.rotated(TAU * float(i) / 8.0)
					_spawn_proj(arena, player.global_position, d, 480.0, dmg * 0.8, 2, Color("#E040FB"), 0.85, 3, 1.4)
		"arcane_sanctuary":
			am.play_sfx("magic", 0.05, 0.0)
			var hz := _spawn_hazard(arena, player.global_position, 140.0 * area, dmg * 0.5, 4.5, "sanctuary", Color("#FF80AB"))
			hz.heal_amount = (11.0 if is_evo else 6.0) + float(lv * 2)
		"starfall":
			am.play_sfx("magic", 0.08, -1.0)
			var stars := 6 if is_evo else (2 + lv)
			var targets: Array[Node2D] = arena.get_enemies_sorted_by_distance(player.global_position, 420.0)
			for i in stars:
				var pos := player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(50.0, 190.0)
				if not targets.is_empty():
					var t: Node2D = targets[i % targets.size()]
					if is_instance_valid(t):
						pos = t.global_position + Vector2(randf_range(-16, 16), randf_range(-16, 16))
				spawn_vfx(arena, pos, Color("#80D8FF"), 56.0 * area, "sky_beam")
				_aoe_burst(arena, pos, 88.0 * area, dmg * 0.85, 130.0, Color("#40C4FF"), false)
		"aether_shield":
			am.play_sfx("heal", 0.05, 0.0)
			player.activate_shield(4.5, 0.70 if is_evo else 0.50)
			_aoe_burst(arena, player.global_position, 130.0 * area, dmg * 0.8, 340.0, Color("#80D8FF"), false)
		"meteor_slam":
			am.play_sfx("explosion", 0.06, 0.0)
			_aoe_burst(arena, player.global_position, 148.0 * area, dmg, 340.0, Color("#FF9100"), false, 1.8 if is_evo else 1.3)
		"hundred_punches":
			am.play_sfx("hit", 0.12, 0.0)
			var punches := 9 if is_evo else (4 + lv)
			for i in punches:
				var ang := randf_range(-0.28, 0.28)
				var dir := aim_dir.rotated(ang)
				var off := dir * float(14 + (i % 3) * 14)
				_spawn_proj(arena, player.global_position + off, dir, 520.0 + float(i * 15), dmg * 0.45, 4, Color("#FFD740"), 0.42, (3 if is_evo else 1), 1.5 * area)
		"titan_guard":
			am.play_sfx("level_up", 0.05, -2.0)
			player.activate_titan_buff(5.5 if is_evo else 4.2, 0.45)
			_aoe_burst(arena, player.global_position, 125.0 * area, dmg * 0.85, 320.0, Color("#FF6D00"), false)
		"holo_drone":
			am.play_sfx("laser", 0.05, 0.0)
			var count := 2 if is_evo else 1
			for i in count:
				var drone := DRONE_SCENE.instantiate()
				drone.global_position = player.global_position + Vector2(-28 + i * 56, -24)
				drone.owner_player = player
				drone.arena = arena
				drone.damage = dmg * 0.72
				drone.duration = 8.5 if is_evo else 7.0
				drone.fire_interval = 0.28 if is_evo else 0.42
				arena.add_entity(drone)
		"neon_dash":
			am.play_sfx("dash", 0.08, 0.0)
			player.trigger_dash(aim_dir, 680.0, 0.26, true)
			var mines := 4 if is_evo else (1 + mini(2, lv / 2))
			for i in mines:
				_spawn_hazard(arena, player.global_position + aim_dir * float(i * 36), 62.0 * area, dmg, 6.0, "shock_mine", Color("#00E5FF"))
		"emp_overdrive":
			am.play_sfx("magic", 0.05, 1.0)
			_aoe_burst(arena, player.global_position, 185.0 * area, dmg, 240.0, Color("#18FFFF"), false, 2.2 if is_evo else 1.4)
			player.activate_overdrive(4.0 if is_evo else 3.0)


static func execute_auto_power(arena: Node2D, player: CharacterBody2D, power_id: String) -> void:
	var rs := _rs()
	var am := _am()
	var lv := int(rs.passive_powers.get(power_id, 0))
	if lv <= 0:
		return
	var is_evo := lv >= 5
	var dmg: float = rs.get_effective_damage(rs.get_skill_power_mult(power_id))

	match power_id:
		"lightning_orb":
			var targets: Array[Node2D] = arena.get_enemies_sorted_by_distance(player.global_position, 320.0)
			var hits := 3 if is_evo else (1 + lv / 2)
			if not targets.is_empty():
				am.play_sfx("laser", 0.14, -5.0)
			for i in mini(hits, targets.size()):
				var enemy: Node2D = targets[i]
				if is_instance_valid(enemy):
					enemy.take_damage(dmg, Vector2.ZERO, false, Color("#FFF176"))
					spawn_vfx(arena, player.global_position, Color("#FFF176"), 36.0, "lightning", 0.0, enemy.global_position)
		"orbital_blades":
			am.play_sfx("slash", 0.15, -6.0)
			var blades := 6 if is_evo else (3 + lv / 2)
			spawn_vfx(arena, player.global_position, Color("#80D8FF"), 58.0, "slash", randf() * TAU)
			for i in blades:
				var d := Vector2.RIGHT.rotated(TAU * float(i) / float(blades))
				_spawn_proj(arena, player.global_position + d * 18.0, d, 380.0, dmg * 0.85, 2, Color("#80D8FF"), 0.55, 3, 1.3)


static func _spawn_proj(
	arena: Node2D, pos: Vector2, dir: Vector2, speed: float, dmg: float,
	sprite_col: int, tint: Color, life: float, pierce: int = 1,
	scale_v: float = 1.4, knockback: float = 95.0, homing: bool = false
) -> Node2D:
	var p := PROJ_SCENE.instantiate()
	p.global_position = pos
	p.direction = dir.normalized()
	p.speed = speed
	p.damage = dmg
	p.sprite_col = sprite_col
	p.tint = tint
	p.lifetime = life
	p.pierce = pierce
	p.visual_scale = scale_v
	p.knockback = knockback
	p.homing = homing
	p.from_player = true
	p.arena = arena
	arena.add_entity(p)
	return p


static func _spawn_hazard(arena: Node2D, pos: Vector2, radius: float, tick_dmg: float, duration: float, kind: String, tint: Color) -> Node2D:
	var hz := HAZARD_SCENE.instantiate()
	hz.global_position = pos
	hz.radius = radius
	hz.damage_per_tick = tick_dmg
	hz.duration = duration
	hz.kind = kind
	hz.tint = tint
	hz.arena = arena
	arena.add_entity(hz)
	return hz


static func _melee_cone_hit(arena: Node2D, origin: Vector2, dir: Vector2, radius: float, dot_min: float, dmg: float, knockback: float, tint: Color) -> void:
	spawn_vfx(arena, origin + dir * (radius * 0.18), tint, radius * 0.82, "slash", dir.angle())
	for enemy in arena.get_enemies_in_radius(origin, radius):
		var to_e: Vector2 = (enemy.global_position - origin).normalized()
		if dir.dot(to_e) >= dot_min or enemy.global_position.distance_to(origin) < 34.0:
			enemy.take_damage(dmg, to_e * knockback, false, tint)
			spawn_vfx(arena, enemy.global_position, tint, 20.0, "hit", to_e.angle())


static func _aoe_burst(arena: Node2D, origin: Vector2, radius: float, dmg: float, knockback: float, tint: Color, apply_burn: bool = false, stun_time: float = 0.0) -> void:
	spawn_vfx(arena, origin, tint, radius, "nova")
	if arena != null and is_instance_valid(arena.player) and arena.player.has_method("add_screen_shake"):
		arena.player.add_screen_shake(clampf(radius * 0.032, 3.0, 7.0))
	for enemy in arena.get_enemies_in_radius(origin, radius):
		var push: Vector2 = (enemy.global_position - origin).normalized() * knockback
		enemy.take_damage(dmg, push, false, tint)
		if apply_burn and enemy.has_method("apply_burn"):
			enemy.apply_burn(dmg * 0.22, 3.0)
		if stun_time > 0.0 and enemy.has_method("apply_stun"):
			enemy.apply_stun(stun_time)


static func _line_slash(arena: Node2D, a: Vector2, b: Vector2, width: float, dmg: float, tint: Color, force_crit: bool) -> void:
	spawn_vfx(arena, a, tint, width, "line_slash", (b - a).angle(), b)
	var seg_vec := b - a
	var seg_len_sq := maxf(1.0, seg_vec.length_squared())
	for enemy in arena.get_all_enemies():
		if not is_instance_valid(enemy):
			continue
		var t := clampf((enemy.global_position - a).dot(seg_vec) / seg_len_sq, 0.0, 1.0)
		var closest := a + seg_vec * t
		if enemy.global_position.distance_to(closest) <= width:
			enemy.take_damage(dmg, seg_vec.normalized() * 140.0, force_crit, tint)
			spawn_vfx(arena, enemy.global_position, tint, 24.0, "hit")


static func spawn_vfx(
	arena: Node2D, pos: Vector2, color: Color, radius: float = 48.0,
	style: String = "burst", angle: float = 0.0, end_world_pos: Vector2 = Vector2.ZERO
) -> void:
	if arena == null:
		return
	if arena.has_method("can_spawn_vfx") and not arena.can_spawn_vfx(style):
		return
	var vfx: Node2D = VFX_SCENE.instantiate() as Node2D
	vfx.global_position = pos
	vfx.color = color
	vfx.max_radius = radius
	vfx.set("style", style)
	vfx.set("angle", angle)
	if arena.has_method("is_under_vfx_load"):
		vfx.set("skip_particles", style == "hit" and arena.is_under_vfx_load())
	if end_world_pos != Vector2.ZERO:
		vfx.set("end_offset", end_world_pos - pos)
	if arena.has_method("track_vfx"):
		arena.track_vfx(vfx)
	arena.add_entity(vfx)
