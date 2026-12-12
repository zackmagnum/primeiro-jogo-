extends Node3D
## Zonas de efeito 3D no chão: chamas contínuas, vórtice de lâminas, santuário de cura e minas.

var radius: float = 2.0 # metros
var damage_per_tick: float = 12.0
var duration: float = 3.0
var kind: String = "fire_pool"
var tint: Color = Color("#FF5722")
var heal_amount: float = 0.0
var follow_target: Node3D = null
var arena: Node3D

var _tick_timer: float = 0.1
var _phase: float = 0.0
var _ring: MeshInstance3D
var _spin: Node3D
var _fx: CPUParticles3D
var _max_duration: float = 1.0
var _arming: float = 0.25


func _ready() -> void:
	_max_duration = maxf(0.1, duration)
	if kind == "shock_mine":
		var mine := MeshInstance3D.new()
		mine.mesh = ModelFactory.get_static("item:mine")
		add_child(mine)
		_ring = Fx.ring(radius * 0.55, tint, 3)
		add_child(_ring)
		return
	_ring = Fx.ring(radius, tint, 1)
	Fx.ring_param(_ring, "time_offset", randf() * 10.0)
	add_child(_ring)
	match kind:
		"fire_pool":
			_fx = Fx.emitter(Color("#FF8A3D"), 14, 0.8, Vector3(radius * 0.7, 0.1, radius * 0.7), Vector3(0, 2.6, 0), 0.3)
			add_child(_fx)
			_fx.position.y = 0.2
		"blade_vortex":
			_spin = Node3D.new()
			add_child(_spin)
			for i in 4:
				var blade := MeshInstance3D.new()
				blade.mesh = ModelFactory.unit_box()
				blade.material_override = ModelFactory.additive_material(tint.lerp(Color.WHITE, 0.3), 0.85)
				blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var a := TAU * float(i) / 4.0
				blade.position = Vector3(cos(a) * radius * 0.75, 0.9, sin(a) * radius * 0.75)
				blade.rotation.y = -a
				blade.scale = Vector3(0.08, 0.1, radius * 0.7)
				_spin.add_child(blade)
			_fx = Fx.emitter(tint, 12, 0.5, Vector3(radius * 0.6, 0.5, radius * 0.6), Vector3(0, 1.0, 0), 0.22)
			add_child(_fx)
			_fx.position.y = 0.8
		"sanctuary":
			_fx = Fx.emitter(tint.lerp(Color.WHITE, 0.4), 16, 1.4, Vector3(radius * 0.7, 0.1, radius * 0.7), Vector3(0, 1.8, 0), 0.22)
			add_child(_fx)
			var pillar := MeshInstance3D.new()
			pillar.mesh = ModelFactory.unit_cylinder(true)
			pillar.material_override = ModelFactory.additive_material(tint, 0.12)
			pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pillar.scale = Vector3(radius * 2.0, 3.0, radius * 2.0)
			pillar.position.y = 1.5
			add_child(pillar)


func _process(delta: float) -> void:
	duration -= delta
	_phase += delta * 6.0
	if is_instance_valid(follow_target):
		global_position = GameConst.flat(follow_target.global_position)
	if _spin != null:
		_spin.rotation.y -= delta * 9.0
	if _ring != null:
		var alpha := clampf(duration / 0.5, 0.0, 1.0)
		Fx.ring_param(_ring, "fade", alpha)
		if kind == "shock_mine":
			Fx.ring_param(_ring, "progress", 0.5 + 0.5 * sin(_phase))

	if duration <= 0.0:
		queue_free()
		return
	if arena == null:
		return

	if kind == "shock_mine":
		_arming -= delta
		if _arming > 0.0:
			return
		var near: Array = arena.get_enemies_in_radius(global_position, radius * 0.75)
		if not near.is_empty():
			AudioManager.play_sfx("explosion", 0.1, -3.0)
			SkillExecutor.spawn_vfx(arena, global_position, tint, radius, "nova")
			for e in arena.get_enemies_in_radius(global_position, radius):
				e.take_damage(damage_per_tick, GameConst.flat(e.global_position - global_position).normalized() * 4.8, false, tint)
			queue_free()
		return

	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = 0.45
		for e in arena.get_enemies_in_radius(global_position, radius):
			e.take_damage(damage_per_tick, Vector3.ZERO, false, tint, kind == "fire_pool")
		if kind == "sanctuary" and is_instance_valid(arena.player):
			if GameConst.flat(arena.player.global_position - global_position).length() <= radius:
				var healed := RunState.heal(heal_amount)
				if healed > 0.5:
					arena.spawn_floating_text(arena.player.global_position + Vector3(0, 2.0, 0), "+%d" % int(roundf(healed)), Color("#69F0AE"))
