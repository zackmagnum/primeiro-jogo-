class_name TouchControls
extends Control
## Controles virtuais multi-touch para celulares e tablets:
## Joystick analógico à esquerda + botão de ataque contínuo + 3 botões de habilidade + esquiva.

var move_vector: Vector2 = Vector2.ZERO
var attack_held: bool = false
var dodge_cd: float = 0.0

var _skill_triggers: Array[bool] = [false, false, false]
var _dodge_trigger: bool = false
var _dodge_center: Vector2 = Vector2.ZERO
var _skill_meta: Array[Dictionary] = [
	{"label": "H1", "col": Color("#00E5FF"), "unlocked": true, "cd": 0.0},
	{"label": "H2", "col": Color("#FF4081"), "unlocked": true, "cd": 0.0},
	{"label": "H3", "col": Color("#FFD54F"), "unlocked": false, "cd": 0.0},
]

var _joy_finger: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_knob: Vector2 = Vector2.ZERO
var _btn_fingers: Dictionary = {}

var _joy_base: Vector2 = Vector2(130, 580)
var _joy_radius: float = 70.0
var _joy_max_drag: float = 58.0

var _atk_center: Vector2 = Vector2(1150, 585)
var _atk_radius: float = 52.0
var _skill_centers: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _skill_radius: float = 34.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(_recalculate_layout)
	_recalculate_layout()


func _recalculate_layout() -> void:
	var sz := get_viewport_rect().size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	# Existing finger coordinates are invalid after rotation/resizing.
	reset_state()
	var scale_f := clampf(minf(sz.x / 720.0, sz.y / 540.0), 0.70, 1.15)
	_joy_radius = 68.0 * scale_f
	_joy_max_drag = 56.0 * scale_f
	_atk_radius = 52.0 * scale_f
	_skill_radius = 38.0 * scale_f

	var pad_x := 118.0 * scale_f
	var pad_y := 126.0 * scale_f
	_joy_base = Vector2(pad_x, sz.y - pad_y)
	if _joy_finger == -1:
		_joy_origin = _joy_base
		_joy_knob = _joy_base

	_atk_center = Vector2(sz.x - pad_x, sz.y - pad_y)
	_skill_centers = [
		_atk_center + Vector2(-122.0 * scale_f, 28.0 * scale_f),
		_atk_center + Vector2(-94.0 * scale_f, -86.0 * scale_f),
		_atk_center + Vector2(12.0 * scale_f, -124.0 * scale_f),
	]
	_dodge_center = _atk_center + Vector2(-196.0 * scale_f, -36.0 * scale_f)
	queue_redraw()


func update_skill_state(slot: int, label_txt: String, col: Color, unlocked: bool, cd_remaining: float) -> void:
	if slot < 0 or slot >= _skill_meta.size():
		return
	_skill_meta[slot] = {
		"label": label_txt,
		"col": col,
		"unlocked": unlocked,
		"cd": cd_remaining,
	}
	if visible:
		queue_redraw()


func consume_skill(slot: int) -> bool:
	if slot < 0 or slot >= _skill_triggers.size():
		return false
	if _skill_triggers[slot]:
		_skill_triggers[slot] = false
		return true
	return false


func consume_dodge() -> bool:
	if _dodge_trigger:
		_dodge_trigger = false
		return true
	return false


func update_dodge_state(cd_remaining: float) -> void:
	if absf(cd_remaining - dodge_cd) > 0.05 or (cd_remaining <= 0.0 and dodge_cd > 0.0):
		dodge_cd = cd_remaining
		if visible:
			queue_redraw()


func reset_state() -> void:
	_joy_finger = -1
	_btn_fingers.clear()
	move_vector = Vector2.ZERO
	attack_held = false
	_skill_triggers = [false, false, false]
	_dodge_trigger = false
	_joy_origin = _joy_base
	_joy_knob = _joy_base
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		reset_state()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		var pos := ev.position
		if ev.pressed and not ev.canceled:
			var hit_id := _hit_test_button(pos)
			if not hit_id.is_empty():
				_btn_fingers[ev.index] = hit_id
				if hit_id == "attack":
					attack_held = true
				elif hit_id == "dodge":
					_dodge_trigger = true
				elif hit_id.begins_with("skill_"):
					var idx := int(hit_id.substr(6))
					_skill_triggers[idx] = true
				get_viewport().set_input_as_handled()
				queue_redraw()
				return

			var vp_sz := get_viewport_rect().size
			if _joy_finger == -1 and pos.x <= vp_sz.x * 0.46 and pos.y >= vp_sz.y * 0.50:
				_joy_finger = ev.index
				_joy_origin = Vector2(
					clampf(pos.x, _joy_radius + 14.0, vp_sz.x * 0.35),
					clampf(pos.y, vp_sz.y * 0.50, vp_sz.y - _joy_radius - 14.0)
				)
				_joy_knob = _joy_origin
				move_vector = Vector2.ZERO
				get_viewport().set_input_as_handled()
				queue_redraw()
		else:
			if ev.index == _joy_finger:
				_joy_finger = -1
				_joy_origin = _joy_base
				_joy_knob = _joy_base
				move_vector = Vector2.ZERO
				get_viewport().set_input_as_handled()
				queue_redraw()
			elif _btn_fingers.has(ev.index):
				var bid: String = str(_btn_fingers[ev.index])
				_btn_fingers.erase(ev.index)
				if bid == "attack":
					attack_held = _has_active_button("attack")
				get_viewport().set_input_as_handled()
				queue_redraw()

	elif event is InputEventScreenDrag:
		var dev := event as InputEventScreenDrag
		if dev.index == _joy_finger:
			var delta := dev.position - _joy_origin
			if delta.length() > _joy_max_drag:
				delta = delta.normalized() * _joy_max_drag
			_joy_knob = _joy_origin + delta
			var ratio := delta / maxf(1.0, _joy_max_drag)
			move_vector = Vector2.ZERO if ratio.length() < 0.12 else ratio
			get_viewport().set_input_as_handled()
			queue_redraw()


func _has_active_button(target_id: String) -> bool:
	for k in _btn_fingers.keys():
		if str(_btn_fingers[k]) == target_id:
			return true
	return false


func _hit_test_button(pos: Vector2) -> String:
	if pos.distance_to(_atk_center) <= _atk_radius + 12.0:
		return "attack"
	for i in 3:
		if pos.distance_to(_skill_centers[i]) <= _skill_radius + 10.0:
			return "skill_%d" % i
	if pos.distance_to(_dodge_center) <= _skill_radius * 0.85 + 10.0:
		return "dodge"
	return ""


func _draw() -> void:
	var font := ThemeDB.fallback_font

	# Joystick analógico virtual
	var jc := _joy_origin if _joy_finger != -1 else _joy_base
	var jk := _joy_knob if _joy_finger != -1 else _joy_base
	draw_circle(jc, _joy_radius, Color(0.11, 0.08, 0.22, 0.48))
	draw_arc(jc, _joy_radius, 0.0, TAU, 36, Color(0.0, 0.90, 1.0, 0.75 if _joy_finger != -1 else 0.45), 2.5)
	draw_circle(jk, _joy_radius * 0.42, Color(0.0, 0.90, 1.0, 0.72 if _joy_finger != -1 else 0.48))
	draw_arc(jk, _joy_radius * 0.42, 0.0, TAU, 24, Color.WHITE, 2.0)

	# Botão de Ataque principal
	var atk_col := Color("#FF5252")
	var atk_fill := Color(1.0, 0.28, 0.36, 0.72) if attack_held else Color(0.24, 0.10, 0.22, 0.62)
	draw_circle(_atk_center, _atk_radius, atk_fill)
	draw_arc(_atk_center, _atk_radius, 0.0, TAU, 36, atk_col, 3.0)
	if font != null:
		draw_string(font, _atk_center + Vector2(-30, 5), "ATACAR", HORIZONTAL_ALIGNMENT_CENTER, 60, 14, Color.WHITE)

	# 3 Botões de Habilidade
	for i in 3:
		var meta: Dictionary = _skill_meta[i]
		var center := _skill_centers[i]
		var unlocked := bool(meta["unlocked"])
		var cd := float(meta["cd"])
		var col: Color = meta["col"] if unlocked else Color("#6D6982")
		var active := _has_active_button("skill_%d" % i)
		var fill := Color(col.r, col.g, col.b, 0.55 if active else 0.24)
		if not unlocked or cd > 0.05:
			fill = Color(0.10, 0.08, 0.18, 0.62)
		draw_circle(center, _skill_radius, fill)
		draw_arc(center, _skill_radius, 0.0, TAU, 30, col, 2.5)

		if font != null:
			var txt := "BLOQ"
			var tcol := Color("#9E9E9E")
			if unlocked:
				if cd > 0.05:
					txt = "%.1fs" % cd
					tcol = Color("#FFAB40")
				else:
					txt = str(meta["label"])
					tcol = Color.WHITE
			draw_string(font, center + Vector2(-28, 5), txt, HORIZONTAL_ALIGNMENT_CENTER, 56, 12, tcol)

	# Botão de Esquiva
	var d_r := _skill_radius * 0.85
	var d_ready := dodge_cd <= 0.05
	var d_active := _has_active_button("dodge")
	draw_circle(_dodge_center, d_r, Color(0.7, 0.9, 1.0, 0.5 if d_active else 0.22) if d_ready else Color(0.10, 0.08, 0.18, 0.62))
	draw_arc(_dodge_center, d_r, 0.0, TAU, 28, Color("#B3E5FC"), 2.5)
	if font != null:
		var d_txt := "ESQUIVA" if d_ready else "%.1fs" % dodge_cd
		draw_string(font, _dodge_center + Vector2(-30, 4), d_txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 10, Color.WHITE if d_ready else Color("#FFAB40"))
