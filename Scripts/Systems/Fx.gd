class_name Fx
extends RefCounted
## Utilitários de efeitos 3D: anéis no chão (shader), rajadas de partículas e emissores contínuos.

static var _fade_gradient: Gradient = null


static func fade_gradient() -> Gradient:
	if _fade_gradient == null:
		_fade_gradient = Gradient.new()
		_fade_gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)])
		_fade_gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	return _fade_gradient


## Quad deitado no chão com o shader de anel. radius em metros.
static func ring(radius: float, col: Color, mode: int = 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ModelFactory.ground_quad()
	mi.material_override = ModelFactory.new_ring_material(col, mode)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(radius * 2.0, 1.0, radius * 2.0)
	mi.position.y = 0.06
	return mi


static func set_ring_radius(mi: MeshInstance3D, radius: float) -> void:
	mi.scale = Vector3(radius * 2.0, 1.0, radius * 2.0)


static func ring_param(mi: MeshInstance3D, param: String, value) -> void:
	(mi.material_override as ShaderMaterial).set_shader_parameter(param, value)


## Rajada única de partículas que se apaga sozinha.
static func burst(parent: Node, pos: Vector3, col: Color, amount: int = 12, speed: float = 4.0, lifetime: float = 0.5, size: float = 0.25, gravity: float = -4.0, spread: float = 180.0, dir: Vector3 = Vector3.UP, flat: bool = false) -> CPUParticles3D:
	if parent == null:
		return null
	var p := CPUParticles3D.new()
	p.mesh = ModelFactory.particle_quad()
	p.material_override = ModelFactory.particle_material(true)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(1, amount)
	p.lifetime = lifetime
	p.direction = dir
	p.spread = spread
	p.flatness = 1.0 if flat else 0.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.damping_min = speed * 0.6
	p.damping_max = speed * 1.2
	p.scale_amount_min = size * 0.6 / 0.35
	p.scale_amount_max = size / 0.35
	p.color = col
	p.color_ramp = fade_gradient()
	p.local_coords = false
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


## Emissor contínuo (auras, fogo, clima).
static func emitter(col: Color, amount: int, lifetime: float, box: Vector3, velocity: Vector3, size: float = 0.2, additive: bool = true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = ModelFactory.particle_quad()
	p.material_override = ModelFactory.particle_material(additive)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = maxi(1, amount)
	p.lifetime = lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	var spd := velocity.length()
	p.direction = velocity.normalized() if spd > 0.001 else Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = spd * 0.6
	p.initial_velocity_max = spd
	p.gravity = Vector3.ZERO
	p.scale_amount_min = size * 0.6 / 0.35
	p.scale_amount_max = size / 0.35
	p.color = col
	p.color_ramp = fade_gradient()
	p.local_coords = false
	return p
