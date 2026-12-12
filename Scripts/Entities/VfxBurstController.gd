extends Node3D
## Efeitos visuais 3D estilo anime: explosão, impacto, corte em arco, nova (onda de choque),
## relâmpago, corte em linha e feixe do céu. Todos se removem sozinhos.

var color: Color = Color("#FFD740")
var radius: float = 1.2 # metros
var style: String = "burst"
var angle: float = 0.0 # direção no plano XZ (atan2(z, x))
var end_pos: Vector3 = Vector3.ZERO
var has_end: bool = false
var skip_particles: bool = false

var _t: float = 0.0
var _life: float = 0.4
var _ring: MeshInstance3D
var _shell: MeshInstance3D
var _core: MeshInstance3D
var _bolts: Array[MeshInstance3D] = []


func _ready() -> void:
	match style:
		"hit":
			_life = 0.22
			_core = _make_sphere(0.35 + radius * 0.25, 1.0)
			_core.position.y = 0.9
			if not skip_particles:
				Fx.burst(get_parent(), global_position + Vector3(0, 0.9, 0), color, 7, 6.0, 0.28, 0.18, -6.0)
		"burst":
			_life = 0.45
			_ring = Fx.ring(radius, color, 0)
			add_child(_ring)
			_core = _make_sphere(radius * 0.6, 0.9)
			_core.position.y = 0.7
			if not skip_particles:
				Fx.burst(get_parent(), global_position + Vector3(0, 0.7, 0), color, 14, radius * 4.0 + 2.0, 0.55, 0.26, -5.0)
		"slash":
			_life = 0.26
			_ring = Fx.ring(radius, color, 2)
			_ring.position.y = 0.85
			_ring.rotation.y = -angle + PI * 0.5
			Fx.ring_param(_ring, "arc", 2.2)
			Fx.ring_param(_ring, "intensity", 2.4)
			add_child(_ring)
		"nova":
			_life = 0.55
			_ring = Fx.ring(radius, color, 0)
			Fx.ring_param(_ring, "thickness", 0.16)
			add_child(_ring)
			_shell = MeshInstance3D.new()
			_shell.mesh = ModelFactory.unit_cylinder(true)
			_shell.material_override = ModelFactory.additive_material(color, 0.35)
			_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_shell)
			if not skip_particles:
				Fx.burst(get_parent(), global_position + Vector3(0, 0.4, 0), color, 22, radius * 5.0 + 3.0, 0.6, 0.3, -2.0, 90.0, Vector3.UP, true)
		"lightning":
			_life = 0.24
			_build_lightning()
			Fx.burst(get_parent(), end_pos + Vector3(0, 0.9, 0), color, 8, 5.0, 0.3, 0.2, -4.0)
		"line_slash":
			_life = 0.32
			var from := global_position
			var to := end_pos if has_end else global_position + GameConst.dir_from_angle(angle) * 4.0
			var mid := (from + to) * 0.5
			var length := maxf(0.2, GameConst.flat(to - from).length())
			_core = MeshInstance3D.new()
			_core.mesh = ModelFactory.unit_box()
			_core.material_override = ModelFactory.additive_material(color, 0.9)
			_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_core)
			_core.global_position = mid + Vector3(0, 0.9, 0)
			_core.rotation.y = -GameConst.angle_of(to - from)
			_core.scale = Vector3(length, 0.12, radius * 0.5)
			if not skip_particles:
				for i in 4:
					Fx.burst(get_parent(), from.lerp(to, float(i) / 3.0) + Vector3(0, 0.9, 0), color, 5, 4.0, 0.35, 0.2, -3.0)
		"sky_beam":
			_life = 0.5
			_shell = MeshInstance3D.new()
			_shell.mesh = ModelFactory.unit_cylinder(true)
			_shell.material_override = ModelFactory.additive_material(color, 0.55)
			_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_shell.scale = Vector3(radius * 0.7, 14.0, radius * 0.7)
			_shell.position.y = 7.0
			add_child(_shell)
			_ring = Fx.ring(radius, color, 0)
			add_child(_ring)
			if not skip_particles:
				Fx.burst(get_parent(), global_position + Vector3(0, 0.3, 0), color, 12, 6.0, 0.5, 0.25, -6.0)
		"spawn":
			_life = 0.6
			_ring = Fx.ring(radius, color, 3)
			add_child(_ring)
			Fx.burst(get_parent(), global_position + Vector3(0, 0.2, 0), color, 10, 3.0, 0.6, 0.22, 2.0, 30.0)
		_:
			_life = 0.3
	_update(0.0)


func _make_sphere(r: float, alpha: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ModelFactory.unit_sphere(10)
	mi.material_override = ModelFactory.additive_material(color, alpha)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * r
	add_child(mi)
	return mi


func _build_lightning() -> void:
	var from := global_position + Vector3(0, 1.2, 0)
	var to := end_pos + Vector3(0, 0.9, 0)
	var pts: Array[Vector3] = [from]
	var segs := 6
	for i in range(1, segs):
		var f := float(i) / float(segs)
		var p := from.lerp(to, f)
		p += Vector3(randf_range(-0.35, 0.35), randf_range(-0.3, 0.3), randf_range(-0.35, 0.35))
		pts.append(p)
	pts.append(to)
	var mat := ModelFactory.additive_material(color, 1.0)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := MeshInstance3D.new()
		seg.mesh = ModelFactory.unit_box()
		seg.material_override = mat
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(seg)
		var seg_len := a.distance_to(b)
		seg.global_transform = Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP) * Basis.from_scale(Vector3(0.08, 0.08, seg_len)), (a + b) * 0.5)
		_bolts.append(seg)


func _process(delta: float) -> void:
	_t += delta
	_update(clampf(_t / _life, 0.0, 1.0))
	if _t >= _life:
		queue_free()


func _update(k: float) -> void:
	var ease_out := 1.0 - pow(1.0 - k, 3.0)
	match style:
		"hit":
			if _core != null:
				_core.scale = Vector3.ONE * (0.25 + radius * 0.25) * (1.0 - k) * (0.6 + ease_out)
		"burst":
			Fx.ring_param(_ring, "progress", ease_out)
			_core.scale = Vector3.ONE * radius * 0.6 * (1.0 - k)
		"slash":
			Fx.ring_param(_ring, "progress", k)
		"nova":
			Fx.ring_param(_ring, "progress", ease_out)
			var r := radius * ease_out
			_shell.scale = Vector3(maxf(0.01, r * 2.0), 1.6 * (1.0 - k) + 0.05, maxf(0.01, r * 2.0))
			_shell.position.y = _shell.scale.y * 0.5
		"lightning":
			var vis := int(_t * 40.0) % 3 != 0
			for b in _bolts:
				b.visible = vis
		"line_slash":
			if _core != null:
				_core.scale.z = maxf(0.01, radius * 0.5 * (1.0 - k))
				_core.scale.y = maxf(0.01, 0.12 * (1.0 - k))
		"sky_beam":
			var w := radius * 0.7 * (1.0 - k * k)
			_shell.scale = Vector3(maxf(0.01, w), 14.0, maxf(0.01, w))
			Fx.ring_param(_ring, "progress", ease_out)
		"spawn":
			Fx.ring_param(_ring, "progress", ease_out)
			Fx.ring_param(_ring, "fade", 1.0 - k)
