class_name CharacterRig
extends Node3D
## Modelo 3D articulado montado pelo ModelFactory, com animação procedural:
## parado, corrida, ataque, dano (piscar), atordoamento, morte, flutuação, asas e serpente.

signal death_finished

var anim_type: String = "biped"
var radius: float = 0.4
var height: float = 1.7
var hover: float = 0.0

var visual: Node3D
var body: Node3D
var parts: Dictionary = {} # nome do grupo -> Node3D
var meshes: Array[MeshInstance3D] = []
var shadow: MeshInstance3D

var move_amount: float = 0.0 # 0..1
var anim_speed: float = 1.0
var spin_attack: bool = false

var _yaw: float = 0.0
var _target_yaw: float = 0.0
var _phase: float = 0.0
var _attack_t: float = 0.0
var _attack_len: float = 0.3
var _attack_style: String = "swing"
var _hit_t: float = 0.0
var _flash_t: float = 0.0
var _persistent_overlay: Material = null
var _dead: bool = false
var _death_t: float = 0.0
var _roll_t: float = 0.0
var _roll_len: float = 0.3
var _hop_t: float = 0.0
var _hop_len: float = 0.4
var _hop_h: float = 1.0
var _base_scale: Vector3 = Vector3.ONE
var _cast_shadows: bool = false

# Serpente (dragão): segmentos que seguem o rastro da cabeça.
var _segments: Array[Node3D] = []
var _trail: PackedVector3Array = PackedVector3Array()
var _trail_spacing: float = 0.55


func build(model: Dictionary) -> void:
	var meta: Dictionary = model["meta"]
	anim_type = str(meta.get("anim", "biped"))
	radius = float(meta.get("radius", 0.4))
	height = float(meta.get("height", 1.7))
	hover = float(meta.get("hover", 0.0))

	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	body = Node3D.new()
	body.name = "Body"
	visual.add_child(body)

	for g in model["groups"]:
		var gname: String = g["name"]
		var pivot: Vector3 = g["pivot"]
		var holder: Node3D
		if gname == "body":
			holder = body
		else:
			holder = Node3D.new()
			holder.name = gname
			holder.position = pivot
			if gname.begins_with("leg") or gname.begins_with("seg"):
				visual.add_child(holder)
			else:
				body.add_child(holder)
		var mi := MeshInstance3D.new()
		mi.mesh = g["mesh"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		meshes.append(mi)
		parts[gname] = holder
		if gname.begins_with("seg"):
			holder.top_level = true
			_segments.append(holder)

	shadow = MeshInstance3D.new()
	shadow.mesh = ModelFactory.ground_quad()
	shadow.material_override = ModelFactory.blob_shadow_material()
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sr := radius * 2.4
	shadow.scale = Vector3(sr, 1.0, sr)
	shadow.position.y = 0.03
	add_child(shadow)
	_phase = randf() * TAU


func set_cast_shadows(on: bool) -> void:
	_cast_shadows = on
	for mi in meshes:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shadow != null:
		shadow.visible = not on or anim_type == "hover"


func set_base_scale(s: float) -> void:
	_base_scale = Vector3(s, s, s)
	scale = _base_scale


func face(dir: Vector3, instant: bool = false) -> void:
	if dir.length_squared() < 0.0001:
		return
	_target_yaw = atan2(dir.x, dir.z)
	if instant:
		_yaw = _target_yaw
		if visual != null:
			visual.rotation.y = _yaw


func get_facing() -> Vector3:
	return Vector3(sin(_yaw), 0.0, cos(_yaw))


func play_attack(style: String = "swing", duration: float = 0.28) -> void:
	_attack_style = style
	_attack_len = maxf(0.08, duration)
	_attack_t = _attack_len


func play_roll(duration: float) -> void:
	_roll_len = maxf(0.1, duration)
	_roll_t = _roll_len


func play_hop(h: float, duration: float) -> void:
	_hop_h = h
	_hop_len = maxf(0.1, duration)
	_hop_t = _hop_len


func play_hit() -> void:
	_hit_t = 0.18
	flash(0.1)


func flash(duration: float = 0.1, col: Color = Color(1.0, 1.0, 1.0, 0.7)) -> void:
	_flash_t = duration
	var m := ModelFactory.overlay_material(col)
	for mi in meshes:
		mi.material_overlay = m


func set_overlay(mat: Material) -> void:
	_persistent_overlay = mat
	if _flash_t <= 0.0:
		for mi in meshes:
			mi.material_overlay = mat


func play_death() -> void:
	if _dead:
		return
	_dead = true
	_death_t = 0.0
	_attack_t = 0.0


func is_dying() -> bool:
	return _dead


func _process(delta: float) -> void:
	if visual == null:
		return
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			for mi in meshes:
				mi.material_overlay = _persistent_overlay

	if _dead:
		_animate_death(delta)
		return

	_phase += delta * anim_speed
	_yaw = lerp_angle(_yaw, _target_yaw, minf(1.0, delta * 14.0))
	visual.rotation.y = _yaw
	if _attack_t > 0.0:
		_attack_t = maxf(0.0, _attack_t - delta)
	if _hit_t > 0.0:
		_hit_t = maxf(0.0, _hit_t - delta)

	match anim_type:
		"slime":
			_animate_slime()
		"hover":
			_animate_hover()
		"quad":
			_animate_quad()
		"serpent":
			_animate_serpent()
		_:
			_animate_biped()

	if _roll_t > 0.0:
		_roll_t = maxf(0.0, _roll_t - delta)
		var rp := 1.0 - _roll_t / _roll_len
		visual.rotation.x = rp * TAU
		var pivot := Vector3(0, height * 0.45, 0)
		visual.position = pivot - Basis.from_euler(visual.rotation) * pivot + Vector3(0, sin(rp * PI) * 0.15, 0)
	elif _hop_t > 0.0:
		_hop_t = maxf(0.0, _hop_t - delta)
		var hp := 1.0 - _hop_t / _hop_len
		visual.rotation.x = 0.0
		visual.position.y = sin(hp * PI) * _hop_h
	else:
		visual.rotation.x = 0.0
		visual.position = Vector3.ZERO

	if spin_attack:
		visual.rotation.y = _phase * 18.0

	var spin_part: Node3D = parts.get("orbit")
	if spin_part != null:
		spin_part.rotation.y += delta * 2.6


func _attack_curve() -> float:
	if _attack_t <= 0.0:
		return 0.0
	var p := 1.0 - _attack_t / _attack_len
	# Antecipação curta e golpe rápido.
	if p < 0.25:
		return -p / 0.25 * 0.35
	return sin((p - 0.25) / 0.75 * PI)


func _animate_biped() -> void:
	var run := move_amount
	var t := _phase * 11.0
	var swing := sin(t) * 0.75 * run
	var bob := absf(sin(t)) * 0.07 * run + sin(_phase * 2.2) * 0.012 * (1.0 - run)
	body.position.y = bob + hover + (sin(_phase * 2.4) * 0.08 if hover > 0.0 else 0.0)
	body.rotation.x = 0.14 * run
	body.rotation.z = 0.0
	var hit_k := _hit_t / 0.18
	if hit_k > 0.0:
		body.rotation.x = -0.35 * hit_k

	var leg_l: Node3D = parts.get("leg_l")
	var leg_r: Node3D = parts.get("leg_r")
	if leg_l != null:
		leg_l.rotation.x = swing
	if leg_r != null:
		leg_r.rotation.x = -swing

	var arm_l: Node3D = parts.get("arm_l")
	var arm_r: Node3D = parts.get("arm_r")
	var a := _attack_curve()
	if arm_l != null:
		arm_l.rotation.x = -swing * 0.8
		arm_l.rotation.z = 0.12
	if arm_r != null:
		arm_r.rotation.z = -0.12
		if a != 0.0:
			match _attack_style:
				"punch":
					arm_r.rotation.x = -1.55 * a
					if arm_l != null:
						arm_l.rotation.x = -1.2 * maxf(0.0, -a + 0.4)
				"cast":
					arm_r.rotation.x = -2.2 * a
					if arm_l != null:
						arm_l.rotation.x = -1.6 * a
				"throw":
					arm_r.rotation.x = -2.4 * a
					arm_r.rotation.z = -0.4 * a
				_:
					arm_r.rotation.x = -1.9 * a
					arm_r.rotation.z = -0.12 - 0.6 * a
			body.rotation.y = 0.35 * a
		else:
			arm_r.rotation.x = swing * 0.8
			body.rotation.y = 0.0
	var wing_l: Node3D = parts.get("wing_l")
	var wing_r: Node3D = parts.get("wing_r")
	if wing_l != null:
		var flap := sin(_phase * 5.0) * 0.35
		wing_l.rotation.y = -0.3 - flap
		if wing_r != null:
			wing_r.rotation.y = 0.3 + flap


func _animate_slime() -> void:
	var t := _phase * (9.0 if move_amount > 0.1 else 3.5)
	var squash := sin(t) * (0.14 if move_amount > 0.1 else 0.06)
	var a := _attack_curve()
	body.scale = Vector3(1.0 - squash * 0.6 + a * 0.15, 1.0 + squash - a * 0.2, 1.0 - squash * 0.6 + a * 0.15)
	body.position.y = maxf(0.0, sin(t)) * 0.18 * move_amount
	body.position.z = a * 0.25
	body.rotation.x = 0.1 * move_amount
	if _hit_t > 0.0:
		body.scale = Vector3(1.2, 0.75, 1.2)


func _animate_hover() -> void:
	var t := _phase
	body.position.y = hover + sin(t * 2.4) * 0.12
	body.rotation.x = 0.22 * move_amount
	var a := _attack_curve()
	body.position.z = a * 0.3
	if _hit_t > 0.0:
		body.rotation.x = -0.4
	var flap := sin(t * 14.0) * 0.55
	var wing_l: Node3D = parts.get("wing_l")
	var wing_r: Node3D = parts.get("wing_r")
	if wing_l != null:
		wing_l.rotation.y = -0.2 - flap
	if wing_r != null:
		wing_r.rotation.y = 0.2 + flap
	var arm_r: Node3D = parts.get("arm_r")
	if arm_r != null:
		arm_r.rotation.x = -1.8 * a + sin(t * 1.7) * 0.08
	var arm_l: Node3D = parts.get("arm_l")
	if arm_l != null:
		arm_l.rotation.x = -1.2 * a


func _animate_quad() -> void:
	var run := move_amount
	var t := _phase * 13.0
	var swing := sin(t) * 0.7 * run
	body.position.y = absf(sin(t)) * 0.06 * run
	var a := _attack_curve()
	body.rotation.x = -0.3 * a + 0.05 * run
	body.position.z = a * 0.35
	var fl: Node3D = parts.get("leg_fl")
	var fr: Node3D = parts.get("leg_fr")
	var bl: Node3D = parts.get("leg_bl")
	var br: Node3D = parts.get("leg_br")
	if fl != null:
		fl.rotation.x = swing
	if br != null:
		br.rotation.x = swing
	if fr != null:
		fr.rotation.x = -swing
	if bl != null:
		bl.rotation.x = -swing


func _animate_serpent() -> void:
	var t := _phase
	body.position.y = hover + sin(t * 2.0) * 0.25
	body.rotation.z = sin(t * 2.0) * 0.08
	var a := _attack_curve()
	body.rotation.x = -0.5 * a
	var jaw: Node3D = parts.get("jaw")
	if jaw != null:
		jaw.rotation.x = 0.15 + 0.5 * a + sin(t * 3.0) * 0.05
	if _segments.is_empty():
		return
	var head_pos := global_position + Vector3(0.0, body.position.y, 0.0)
	if _trail.is_empty() or _trail[0].distance_to(head_pos) > 0.08:
		_trail.insert(0, head_pos)
		var max_len := (_segments.size() + 2) * int(ceilf(_trail_spacing / 0.08)) + 4
		if _trail.size() > max_len:
			_trail.resize(max_len)
	var s := scale.x
	for i in _segments.size():
		var seg := _segments[i]
		var target := head_pos - visual.global_transform.basis.z * (float(i + 1) * _trail_spacing * s)
		var d_target := float(i + 1) * _trail_spacing * s
		var acc := 0.0
		for k in range(1, _trail.size()):
			var step := _trail[k - 1].distance_to(_trail[k])
			if acc + step >= d_target:
				var f := (d_target - acc) / maxf(0.0001, step)
				target = _trail[k - 1].lerp(_trail[k], f)
				break
			acc += step
		target.y += sin(t * 2.0 - float(i) * 0.6) * 0.18 * s
		var prev: Vector3 = head_pos if i == 0 else _segments[i - 1].global_position
		seg.global_position = target
		var look := prev - target
		if look.length_squared() > 0.0001:
			seg.global_basis = Basis.looking_at(-look.normalized(), Vector3.UP).scaled(Vector3(s, s, s))


func _animate_death(delta: float) -> void:
	_death_t += delta
	var k := clampf(_death_t / 0.5, 0.0, 1.0)
	visual.rotation.x = lerpf(visual.rotation.x, -1.35 if anim_type == "biped" else 0.0, delta * 10.0)
	var s := lerpf(1.0, 0.05, k * k)
	visual.scale = Vector3(1.0 + k * 0.3, s, 1.0 + k * 0.3) if anim_type == "slime" else Vector3(s, s, s)
	visual.position.y = -k * 0.2
	for seg in _segments:
		seg.scale = seg.scale.lerp(Vector3.ONE * 0.01, delta * 6.0)
	if shadow != null:
		shadow.scale = shadow.scale.lerp(Vector3(0.01, 1.0, 0.01), delta * 6.0)
	if k >= 1.0:
		_dead = false
		set_process(false)
		death_finished.emit()
