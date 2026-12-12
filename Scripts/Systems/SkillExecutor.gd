class_name SkillExecutor
extends RefCounted
## Executa ataques básicos, habilidades únicas dos 5 heróis e poderes automáticos no mundo 3D.
## Raios e distâncias de equilíbrio seguem os valores originais em px, convertidos por GameConst.U.

const PROJ_SCENE := preload("res://Scenes/Gameplay/Projectile.tscn")
const HAZARD_SCENE := preload("res://Scenes/Gameplay/HazardZone.tscn")
const DRONE_SCENE := preload("res://Scenes/Gameplay/HoloDrone.tscn")
const VFX_SCENE := preload("res://Scenes/Gameplay/VfxBurst.tscn")

const U := GameConst.U


static func _rs() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("RunState")


static func _am() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("AudioManager")


static func execute_basic_attack(arena: Node3D, player: Node3D, aim_dir: Vector3) -> void:
	var rs := _rs()
	var am := _am()
	var hero_id := str(rs.hero_id)
	var dmg: float = rs.get_effective_damage(1.0)
	var pos := GameConst.flat(player.global_position)
	var rig: CharacterRig = player.get("rig")

	match hero_id:
		"blaze_kun":
			am.play_sfx("slash", 0.08, -2.0)
			if rig != null:
				rig.play_attack("swing", 0.26)
			spawn_proj(arena, pos + aim_dir * 0.4, aim_dir, 460.0, dmg, 4, Color("#FF7043"), 0.42, 2, 1.5, 22.0)
			_melee_cone_hit(arena, pos, aim_dir, 86.0 * U, 0.35, dmg * 0.65, 130.0 * U, Color("#FF5722"))
		"shadow_blade":
			am.play_sfx("slash", 0.12, -3.0)
			if rig != null:
				rig.play_attack("throw", 0.2)
			var side := GameConst.perp(aim_dir)
			spawn_proj(arena, pos + side * 0.18, aim_dir, 650.0, dmg * 0.62, 8, Color("#E040FB"), 0.72, 1, 1.15)
			spawn_proj(arena, pos - side * 0.18, aim_dir, 650.0, dmg * 0.62, 8, Color("#B388FF"), 0.72, 1, 1.15)
		"mystic_girl":
			am.play_sfx("magic", 0.08, -4.0)
			if rig != null:
				rig.play_attack("cast", 0.26)
			spawn_proj(arena, pos + aim_dir * 0.35, aim_dir, 430.0, dmg, 3, Color("#80D8FF"), 1.25, 1, 1.35, 0.0, true)
		"iron_fist":
			am.play_sfx("hit", 0.1, -1.0)
			var step := int(player.combo_step) % 3
			player.combo_step = (step + 1) % 3
			if rig != null:
				rig.play_attack("punch", 0.22 if step < 2 else 0.32)
			if step < 2:
				_melee_cone_hit(arena, pos, aim_dir, 92.0 * U, 0.35, dmg * 1.05, 180.0 * U, Color("#FFD54F"))
				spawn_proj(arena, pos + aim_dir * 0.4, aim_dir, 360.0, dmg * 0.75, 4, Color("#FFAB40"), 0.25, 2, 1.4)
			else:
				am.play_sfx("explosion", 0.08, -4.0)
				_melee_cone_hit(arena, pos, aim_dir, 125.0 * U, 0.15, dmg * 1.65, 320.0 * U, Color("#FFD740"))
				spawn_vfx(arena, pos + aim_dir * 1.05, Color("#FFD740"), 88.0 * U, "nova")
				arena.add_screen_shake(0.35)
				spawn_proj(arena, pos + aim_dir * 0.45, aim_dir, 460.0, dmg * 1.2, 4, Color("#FFD740"), 0.45, 4, 2.0)
		"cyber_cat":
			am.play_sfx("laser", 0.09, -3.0)
			if rig != null:
				rig.play_attack("punch", 0.16)
			spawn_vfx(arena, pos + aim_dir * 0.4, Color("#00E5FF"), 0.5, "hit", GameConst.angle_of(aim_dir))
			var spread := 0.08
			spawn_proj(arena, pos + aim_dir * 0.35, GameConst.rotate_dir(aim_dir, -spread), 720.0, dmg * 0.58, 5, Color("#00E5FF"), 0.75, 1, 1.2)
			spawn_proj(arena, pos + aim_dir * 0.35, GameConst.rotate_dir(aim_dir, spread), 720.0, dmg * 0.58, 5, Color("#FF4081"), 0.75, 1, 1.2)


static func execute_skill(arena: Node3D, player: Node3D, skill_id: String, aim_dir: Vector3) -> void:
	var rs := _rs()
	var am := _am()
	var lv := int(rs.active_skills.get(skill_id, 1))
	var is_evo := lv >= 5
	var dmg: float = rs.get_effective_damage(rs.get_skill_power_mult(skill_id))
	var area: float = float(rs.area_mult) * (1.28 if is_evo else 1.0)
	var pos := GameConst.flat(player.global_position)
	var rig: CharacterRig = player.get("rig")
	if rig != null:
		rig.play_attack("cast", 0.34)

	match skill_id:
		"crimson_meteor":
			am.play_sfx("fireball", 0.06, 0.0)
			var p := spawn_proj(arena, pos + aim_dir * 0.45, aim_dir, 420.0, dmg, 0, Color("#FF3D00"), 1.05, 1, 2.1 * area)
			p.explode_radius = 96.0 * U * area
			p.explode_clusters = 4 if is_evo else 0
		"solar_nova":
			am.play_sfx("explosion", 0.08, -1.0)
			var r := 150.0 * U * area
			_aoe_burst(arena, pos, r, dmg, 290.0 * U, Color("#FF9100"), true)
			if is_evo:
				_spawn_hazard(arena, pos, r * 0.7, dmg * 0.35, 2.5, "fire_pool", Color("#FF5722"))
		"blaze_rush":
			am.play_sfx("dash", 0.06, 0.0)
			player.trigger_dash(aim_dir, 640.0 * U, 0.28, true)
			var count := 5 if is_evo else 3
			for i in count:
				_spawn_hazard(arena, pos + aim_dir * float(i) * 1.05, 54.0 * U * area, dmg * 0.42, 3.0, "fire_pool", Color("#FF5722"))
		"phantom_shuriken":
			am.play_sfx("slash", 0.1, -2.0)
			if rig != null:
				rig.play_attack("throw", 0.24)
			var total := 7 if is_evo else (2 + lv)
			var fan := 0.72
			for i in total:
				var frac := (float(i) / maxf(1.0, float(total - 1))) - 0.5
				var dir := GameConst.rotate_dir(aim_dir, frac * fan)
				spawn_proj(arena, pos + dir * 0.35, dir, 620.0, dmg * 0.75, 2, Color("#E040FB"), 1.0, 4 + lv, 1.35 * area)
		"shadow_step":
			am.play_sfx("dash", 0.09, 0.0)
			var dist := (240.0 if is_evo else 190.0) * U
			var end_p: Vector3 = arena.clamp_to_arena(pos + aim_dir * dist)
			_line_slash(arena, pos, end_p, 64.0 * U * area, dmg, Color("#EA80FC"), true)
			player.teleport_to(end_p)
			player.grant_invulnerability(0.45)
			spawn_vfx(arena, pos, Color("#7C4DFF"), 1.05, "burst")
			spawn_vfx(arena, end_p, Color("#E040FB"), 1.4, "burst")
		"blade_tempest":
			am.play_sfx("slash", 0.06, 0.0)
			var rad := 135.0 * U * area
			var hz := _spawn_hazard(arena, pos, rad, dmg * 0.55, 2.8, "blade_vortex", Color("#B388FF"))
			hz.follow_target = player
			player.start_spin(2.8)
			if is_evo:
				for i in 8:
					var d := GameConst.dir_from_angle(TAU * float(i) / 8.0)
					spawn_proj(arena, pos, d, 480.0, dmg * 0.8, 2, Color("#E040FB"), 0.85, 3, 1.4)
		"arcane_sanctuary":
			am.play_sfx("magic", 0.05, 0.0)
			var hz2 := _spawn_hazard(arena, pos, 140.0 * U * area, dmg * 0.5, 4.5, "sanctuary", Color("#FF80AB"))
			hz2.heal_amount = (11.0 if is_evo else 6.0) + float(lv * 2)
		"starfall":
			am.play_sfx("magic", 0.08, -1.0)
			var stars := 6 if is_evo else (2 + lv)
			var targets: Array = arena.get_enemies_sorted_by_distance(pos, 420.0 * U)
			for i in stars:
				var spos := pos + GameConst.random_dir() * randf_range(1.25, 4.75)
				if not targets.is_empty():
					var t = targets[i % targets.size()]
					if is_instance_valid(t):
						spos = GameConst.flat(t.global_position) + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
				spawn_vfx(arena, spos, Color("#80D8FF"), 56.0 * U * area, "sky_beam")
				_aoe_burst(arena, spos, 88.0 * U * area, dmg * 0.85, 130.0 * U, Color("#40C4FF"), false)
		"aether_shield":
			am.play_sfx("heal", 0.05, 0.0)
			player.activate_shield(4.5, 0.70 if is_evo else 0.50)
			_aoe_burst(arena, pos, 130.0 * U * area, dmg * 0.8, 340.0 * U, Color("#80D8FF"), false)
		"meteor_slam":
			am.play_sfx("explosion", 0.06, 0.0)
			if rig != null:
				rig.play_attack("punch", 0.3)
			player.do_slam_hop()
			_aoe_burst(arena, pos, 148.0 * U * area, dmg, 340.0 * U, Color("#FF9100"), false, 1.8 if is_evo else 1.3)
			Fx.burst(arena.entities, pos + Vector3(0, 0.2, 0), Color("#8D6E63"), 16, 6.0, 0.7, 0.35, -9.0, 60.0)
		"hundred_punches":
			am.play_sfx("hit", 0.12, 0.0)
			var punches := 9 if is_evo else (4 + lv)
			for i in punches:
				var dir2 := GameConst.rotate_dir(aim_dir, randf_range(-0.28, 0.28))
				var off := dir2 * (0.35 + float(i % 3) * 0.35)
				spawn_proj(arena, pos + off, dir2, 520.0 + float(i * 15), dmg * 0.45, 4, Color("#FFD740"), 0.42, (3 if is_evo else 1), 1.5 * area)
		"titan_guard":
			am.play_sfx("level_up", 0.05, -2.0)
			player.activate_titan_buff(5.5 if is_evo else 4.2, 0.45)
			_aoe_burst(arena, pos, 125.0 * U * area, dmg * 0.85, 320.0 * U, Color("#FF6D00"), false)
		"holo_drone":
			am.play_sfx("laser", 0.05, 0.0)
			var count2 := 2 if is_evo else 1
			for i in count2:
				var drone := DRONE_SCENE.instantiate()
				drone.position = pos + Vector3(-0.7 + float(i) * 1.4, 2.0, 0.0)
				drone.owner_player = player
				drone.arena = arena
				drone.damage = dmg * 0.72
				drone.duration = 8.5 if is_evo else 7.0
				drone.fire_interval = 0.28 if is_evo else 0.42
				arena.add_entity(drone)
		"neon_dash":
			am.play_sfx("dash", 0.08, 0.0)
			player.trigger_dash(aim_dir, 680.0 * U, 0.26, true)
			var mines := 4 if is_evo else (1 + mini(2, lv / 2))
			for i in mines:
				_spawn_hazard(arena, pos + aim_dir * float(i) * 0.9, 62.0 * U * area, dmg, 6.0, "shock_mine", Color("#00E5FF"))
		"emp_overdrive":
			am.play_sfx("magic", 0.05, 1.0)
			_aoe_burst(arena, pos, 185.0 * U * area, dmg, 240.0 * U, Color("#18FFFF"), false, 2.2 if is_evo else 1.4)
			player.activate_overdrive(4.0 if is_evo else 3.0)


static func execute_auto_power(arena: Node3D, player: Node3D, power_id: String) -> void:
	var rs := _rs()
	var am := _am()
	var lv := int(rs.passive_powers.get(power_id, 0))
	if lv <= 0:
		return
	var is_evo := lv >= 5
	var dmg: float = rs.get_effective_damage(rs.get_skill_power_mult(power_id))
	var pos := GameConst.flat(player.global_position)

	match power_id:
		"frost_echo":
			# Só a esquiva manual emite o pulso, no ponto de partida.
			var skill: Dictionary = (Engine.get_main_loop() as SceneTree).root.get_node("GameData").SKILLS[power_id]
			var radius := (float(skill.radius) + 10.0 * (lv - 1)) * U * float(rs.area_mult)
			_aoe_burst(arena, pos, radius, dmg, 90.0 * U, skill.color, false, 0.35)
		"lightning_orb":
			var targets: Array = arena.get_enemies_sorted_by_distance(pos, 320.0 * U)
			var hits := 3 if is_evo else (1 + lv / 2)
			if not targets.is_empty():
				am.play_sfx("laser", 0.14, -5.0)
			for i in mini(hits, targets.size()):
				var enemy = targets[i]
				if is_instance_valid(enemy):
					enemy.take_damage(dmg, Vector3.ZERO, false, Color("#FFF176"))
					spawn_vfx(arena, pos, Color("#FFF176"), 0.9, "lightning", 0.0, GameConst.flat(enemy.global_position))
		"orbital_blades":
			am.play_sfx("slash", 0.15, -6.0)
			var blades := 6 if is_evo else (3 + lv / 2)
			spawn_vfx(arena, pos, Color("#80D8FF"), 1.45, "slash", randf() * TAU)
			for i in blades:
				var d := GameConst.dir_from_angle(TAU * float(i) / float(blades))
				spawn_proj(arena, pos + d * 0.45, d, 380.0, dmg * 0.85, 2, Color("#80D8FF"), 0.55, 3, 1.3)


static func spawn_proj(
	arena: Node3D, pos: Vector3, dir: Vector3, speed: float, dmg: float,
	style: int, tint: Color, life: float, pierce: int = 1,
	scale_v: float = 1.4, knockback: float = 95.0, homing: bool = false
) -> Node3D:
	var p := PROJ_SCENE.instantiate()
	p.position = Vector3(pos.x, 0.0, pos.z)
	p.direction = GameConst.flat(dir).normalized()
	p.speed = speed
	p.damage = dmg
	p.sprite_col = style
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


static func _spawn_hazard(arena: Node3D, pos: Vector3, radius: float, tick_dmg: float, duration: float, kind: String, tint: Color) -> Node3D:
	var hz := HAZARD_SCENE.instantiate()
	hz.position = arena.clamp_to_arena(pos)
	hz.radius = radius
	hz.damage_per_tick = tick_dmg
	hz.duration = duration
	hz.kind = kind
	hz.tint = tint
	hz.arena = arena
	arena.add_entity(hz)
	return hz


static func _melee_cone_hit(arena: Node3D, origin: Vector3, dir: Vector3, radius: float, dot_min: float, dmg: float, knockback: float, tint: Color) -> void:
	spawn_vfx(arena, origin + dir * (radius * 0.18), tint, radius * 0.82, "slash", GameConst.angle_of(dir))
	for enemy in arena.get_enemies_in_radius(origin, radius + 0.3):
		var to_e := GameConst.flat(enemy.global_position - origin)
		var d := to_e.length()
		var to_n := to_e / d if d > 0.001 else dir
		if dir.dot(to_n) >= dot_min or d < 0.85:
			enemy.take_damage(dmg, to_n * knockback, false, tint)
			spawn_vfx(arena, GameConst.flat(enemy.global_position), tint, 0.5, "hit", GameConst.angle_of(to_n))


static func _aoe_burst(arena: Node3D, origin: Vector3, radius: float, dmg: float, knockback: float, tint: Color, apply_burn: bool = false, stun_time: float = 0.0) -> void:
	spawn_vfx(arena, origin, tint, radius, "nova")
	arena.add_screen_shake(clampf(radius * 0.08, 0.25, 0.6))
	for enemy in arena.get_enemies_in_radius(origin, radius):
		var push := GameConst.flat(enemy.global_position - origin).normalized() * knockback
		enemy.take_damage(dmg, push, false, tint)
		if apply_burn and enemy.has_method("apply_burn"):
			enemy.apply_burn(dmg * 0.22, 3.0)
		if stun_time > 0.0 and enemy.has_method("apply_stun"):
			enemy.apply_stun(stun_time)


static func _line_slash(arena: Node3D, a: Vector3, b: Vector3, width: float, dmg: float, tint: Color, force_crit: bool) -> void:
	spawn_vfx(arena, a, tint, width, "line_slash", GameConst.angle_of(b - a), b)
	var seg_vec := GameConst.flat(b - a)
	var seg_len_sq := maxf(0.001, seg_vec.length_squared())
	for enemy in arena.get_all_enemies().duplicate():
		if not is_instance_valid(enemy):
			continue
		var ep := GameConst.flat(enemy.global_position)
		var t := clampf((ep - a).dot(seg_vec) / seg_len_sq, 0.0, 1.0)
		var closest := a + seg_vec * t
		if ep.distance_to(closest) <= width:
			enemy.take_damage(dmg, seg_vec.normalized() * 3.5, force_crit, tint)
			spawn_vfx(arena, ep, tint, 0.6, "hit")


## radius em metros; angle em radianos no plano XZ (atan2(z, x)).
static func spawn_vfx(
	arena: Node3D, pos: Vector3, color: Color, radius: float = 1.2,
	style: String = "burst", angle: float = 0.0, end_world_pos: Variant = null
) -> void:
	if arena == null:
		return
	if arena.has_method("can_spawn_vfx") and not arena.can_spawn_vfx(style):
		return
	var vfx: Node3D = VFX_SCENE.instantiate() as Node3D
	vfx.position = Vector3(pos.x, 0.0, pos.z)
	vfx.color = color
	vfx.radius = radius
	vfx.style = style
	vfx.angle = angle
	if arena.has_method("is_under_vfx_load"):
		vfx.skip_particles = style == "hit" and arena.is_under_vfx_load()
	if end_world_pos != null:
		vfx.end_pos = end_world_pos
		vfx.has_end = true
	if arena.has_method("track_vfx"):
		arena.track_vfx(vfx)
	arena.add_entity(vfx)
