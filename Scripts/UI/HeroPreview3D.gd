class_name HeroPreview3D
extends SubViewportContainer
## Vitrine 3D de herói para menus: mundo próprio, pedestal, luz de estúdio, giro automático
## e arrastar para girar. Anima idle / corrida / ataque e pode mostrar a aura cosmética.

var auto_rotate: bool = true
var camera_distance: float = 4.2
var camera_height: float = 1.35
var look_height: float = 0.95
var show_pedestal: bool = true

var _viewport: SubViewport
var _pivot: Node3D
var _rig: CharacterRig
var _camera: Camera3D
var _aura: CPUParticles3D
var _anim: String = "idle"
var _attack_t: float = 0.0
var _dragging: bool = false
var _yaw: float = 0.35
var _yaw_vel: float = 0.0
var _hero_key: String = ""
var _dimmed: bool = false
var _hero_id: String = ""
var _ready_done: bool = false
var _pending: Array = []


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X if SaveManager.is_high_quality() else Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.6, 0.78)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	_viewport.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 30, 0)
	key.light_energy = 1.25
	key.light_color = Color(1.0, 0.95, 0.88)
	_viewport.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 200, 0)
	rim.light_energy = 0.7
	rim.light_color = Color(0.55, 0.75, 1.0)
	_viewport.add_child(rim)

	_camera = Camera3D.new()
	_camera.fov = 32.0
	_viewport.add_child(_camera)
	_update_camera()

	_pivot = Node3D.new()
	_viewport.add_child(_pivot)

	if show_pedestal:
		var ped := MeshInstance3D.new()
		ped.mesh = ModelFactory.get_static("prop:pedestal")
		ped.position.y = -0.02
		_viewport.add_child(ped)
		var glow := Fx.ring(1.05, Color("#00E5FF"), 1)
		glow.position.y = 0.13
		_viewport.add_child(glow)

	_ready_done = true
	for call in _pending:
		callv(call[0], call[1])
	_pending.clear()


func _update_camera() -> void:
	if _camera == null:
		return
	_camera.position = Vector3(0, camera_height, camera_distance)
	_camera.look_at(Vector3(0, look_height, 0), Vector3.UP)


func set_framing(distance: float, height: float, look_y: float) -> void:
	camera_distance = distance
	camera_height = height
	look_height = look_y
	_update_camera()


func set_hero(hero_id: String, skin_id: String) -> void:
	if not _ready_done:
		_pending.append(["set_hero", [hero_id, skin_id]])
		return
	var key := ModelFactory.hero_key(hero_id, skin_id)
	if key == _hero_key and _rig != null:
		return
	_hero_key = key
	_hero_id = hero_id
	_yaw = 0.24
	_yaw_vel = 0.0
	if _rig != null:
		_rig.queue_free()
	_rig = ModelFactory.create_rig(key)
	_pivot.add_child(_rig)
	_rig.position.y = 0.12
	_rig.face(Vector3.BACK, true)
	_apply_dim()
	_apply_anim()
	# Pequeno "pulo" ao trocar.
	_rig.play_hop(0.25, 0.25)


func set_dimmed(on: bool) -> void:
	if not _ready_done:
		_pending.append(["set_dimmed", [on]])
		return
	_dimmed = on
	_apply_dim()


func _apply_dim() -> void:
	if _rig == null:
		return
	if _dimmed:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.08, 0.09, 0.16)
		for mi in _rig.meshes:
			mi.material_override = m
	else:
		for mi in _rig.meshes:
			mi.material_override = null


func set_anim(anim: String) -> void:
	if not _ready_done:
		_pending.append(["set_anim", [anim]])
		return
	_anim = anim
	_attack_t = 0.0
	_apply_anim()


func _apply_anim() -> void:
	if _rig == null:
		return
	_rig.move_amount = 1.0 if _anim == "run" else 0.0


func set_aura(col: Color) -> void:
	if not _ready_done:
		_pending.append(["set_aura", [col]])
		return
	if col.a <= 0.01:
		if _aura != null:
			_aura.emitting = false
		return
	if _aura == null:
		_aura = Fx.emitter(col, 26, 0.9, Vector3(0.38, 0.1, 0.38), Vector3(0, 1.5, 0), 0.18)
		_aura.position.y = 0.25
		_pivot.add_child(_aura)
	_aura.color = col
	_aura.emitting = true


func play_attack_once() -> void:
	if _rig == null:
		return
	var style := "swing"
	match _hero_id:
		"mystic_girl":
			style = "cast"
		"iron_fist":
			style = "punch"
		"cyber_cat":
			style = "throw"
	_rig.play_attack(style, 0.32)


func _process(delta: float) -> void:
	if _rig == null:
		return
	if not _dragging:
		if auto_rotate:
			_yaw_vel = lerpf(_yaw_vel, 0.45, delta * 2.0)
		else:
			_yaw_vel = lerpf(_yaw_vel, 0.0, delta * 3.0)
	_yaw += _yaw_vel * delta
	_pivot.rotation.y = _yaw
	if _anim == "attack":
		_attack_t -= delta
		if _attack_t <= 0.0:
			_attack_t = 0.75
			play_attack_once()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
	elif event is InputEventScreenTouch:
		_dragging = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseMotion and _dragging:
		_yaw_vel = 0.0
		_yaw += (event as InputEventMouseMotion).relative.x * 0.012
	elif event is InputEventScreenDrag:
		_yaw_vel = 0.0
		_yaw += (event as InputEventScreenDrag).relative.x * 0.012
