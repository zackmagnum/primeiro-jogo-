class_name CombatOverlay
extends Control
## Camada 2D desenhada sobre o mundo 3D: números de dano estilo anime, barras de vida
## dos monstros feridos/elite e indicador de chefe fora da tela.

const MAX_TEXTS := 48

var arena: Node3D
var boss: Node3D = null

var _texts: Array[Dictionary] = []
var _font: Font
var _boss_pulse: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font


func add_text(world_pos: Vector3, text_str: String, col: Color, is_big: bool) -> void:
	if _texts.size() >= MAX_TEXTS:
		if not is_big:
			return
		_texts.remove_at(0)
	_texts.append({
		"pos": world_pos + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.15, 0.15)),
		"text": text_str,
		"col": col,
		"big": is_big,
		"life": 0.95 if is_big else 0.7,
		"max": 0.95 if is_big else 0.7,
		"vx": randf_range(-18.0, 18.0),
	})


func _process(delta: float) -> void:
	_boss_pulse += delta * 6.0
	var i := 0
	while i < _texts.size():
		var t: Dictionary = _texts[i]
		t["life"] = float(t["life"]) - delta
		if float(t["life"]) <= 0.0:
			_texts.remove_at(i)
		else:
			i += 1
	queue_redraw()


func _draw() -> void:
	if arena == null or arena.camera == null:
		return
	var cam: Camera3D = arena.camera
	var vp := get_viewport_rect().size

	# Barras de vida dos monstros
	for e in arena.get_all_enemies():
		if not is_instance_valid(e) or e.is_boss:
			continue
		if not (e.is_elite or e.bar_timer > 0.0):
			continue
		var top: Vector3 = e.global_position + Vector3(0, e.bar_height, 0)
		if cam.is_position_behind(top):
			continue
		var sp := cam.unproject_position(top)
		if sp.x < -40 or sp.y < -40 or sp.x > vp.x + 40 or sp.y > vp.y + 40:
			continue
		var w := 46.0 if e.is_elite else 34.0
		var frac := clampf(float(e.hp) / maxf(1.0, float(e.max_hp)), 0.0, 1.0)
		var r := Rect2(sp.x - w * 0.5, sp.y, w, 5.0)
		draw_rect(r.grow(1.5), Color(0.04, 0.02, 0.1, 0.85))
		draw_rect(Rect2(r.position, Vector2(w * frac, 5.0)), Color("#FFD740") if e.is_elite else Color("#FF4D6D"))

	# Números flutuantes
	for t in _texts:
		var life: float = t["life"]
		var maxl: float = t["max"]
		var age := maxl - life
		var rise := age * (2.2 if t["big"] else 1.7)
		var wp: Vector3 = (t["pos"] as Vector3) + Vector3(0, rise, 0)
		if cam.is_position_behind(wp):
			continue
		var sp2 := cam.unproject_position(wp) + Vector2(float(t["vx"]) * age, 0)
		var pop := 1.0 + maxf(0.0, 0.18 - age) * 3.2
		var font_sz := int((26.0 if t["big"] else 19.0) * pop)
		var alpha := clampf(life / (maxl * 0.45), 0.0, 1.0)
		var col: Color = t["col"]
		col.a = alpha
		var txt: String = t["text"]
		var tw := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		var at := sp2 - Vector2(tw * 0.5, 0)
		draw_string_outline(_font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, 6 if t["big"] else 5, Color(0.06, 0.02, 0.12, alpha))
		draw_string(_font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, col)

	# Indicador do chefe fora da tela
	if is_instance_valid(boss) and not boss.is_queued_for_deletion():
		var bp: Vector3 = boss.global_position + Vector3(0, 1.5, 0)
		var on_screen := false
		var sp3 := Vector2.ZERO
		if not cam.is_position_behind(bp):
			sp3 = cam.unproject_position(bp)
			on_screen = sp3.x > 30 and sp3.y > 30 and sp3.x < vp.x - 30 and sp3.y < vp.y - 30
		if not on_screen:
			var center := vp * 0.5
			var dir := (sp3 - center).normalized() if sp3 != Vector2.ZERO else Vector2.UP
			var edge := center + dir * (minf(vp.x, vp.y) * 0.44)
			var pulse := 0.7 + 0.3 * sin(_boss_pulse)
			var ang := dir.angle()
			var pts := PackedVector2Array([
				edge + Vector2(22, 0).rotated(ang),
				edge + Vector2(-10, 13).rotated(ang),
				edge + Vector2(-10, -13).rotated(ang),
			])
			draw_colored_polygon(pts, Color(1.0, 0.25, 0.35, pulse))
			draw_string_outline(_font, edge + Vector2(-22, -20), "CHEFE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.05, 0.02, 0.1, pulse))
			draw_string(_font, edge + Vector2(-22, -20), "CHEFE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.5, 0.55, pulse))
