class_name UITheme
extends RefCounted
## Utilitários de estilo visual estilo anime para menus, cards, badges e fundo animado.

const BG_DARK := Color("#080C1A")
const PANEL_BG := Color("#0E1629F2")
const CARD_BG := Color("#16203BEB")
const CARD_LOCKED := Color("#0F1422E0")
const BORDER_CYAN := Color("#38BDF8")
const BORDER_PINK := Color("#F43F5E")
const BORDER_GOLD := Color("#FBBF24")
const TEXT_LIGHT := Color("#F8FAFC")
const TEXT_MUTED := Color("#94A3B8")


static func make_panel_style(bg: Color = PANEL_BG, border: Color = BORDER_CYAN, border_w: int = 2, radius: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(border.r * 0.25, border.g * 0.25, border.b * 0.35, 0.36)
	sb.shadow_size = 9
	return sb


static func make_pill_badge(text_str: String, accent: Color, fill: Color = Color("#150F2BE8"), font_sz: int = 11) -> PanelContainer:
	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = accent
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", accent)
	lbl.add_theme_font_size_override("font_size", font_sz)
	pill.add_child(lbl)
	return pill


static func style_button(btn: Button, accent: Color = BORDER_CYAN, fill: Color = Color("#1B2847")) -> void:
	var normal := make_panel_style(fill, accent.darkened(0.2), 2, 10)
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := make_panel_style(fill.lightened(0.14), accent, 3, 10)
	hover.content_margin_top = 8
	hover.content_margin_bottom = 8
	var pressed := make_panel_style(fill.darkened(0.15), BORDER_GOLD, 3, 10)
	pressed.content_margin_top = 8
	pressed.content_margin_bottom = 8
	var disabled := make_panel_style(Color("#1A172B"), Color("#44405A"), 1, 10)
	disabled.content_margin_top = 8
	disabled.content_margin_bottom = 8

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", TEXT_LIGHT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color("#7C7A94"))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not btn.pressed.is_connected(_play_click):
		btn.pressed.connect(_play_click)


static func _play_click() -> void:
	if Engine.get_main_loop() != null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root.has_node("AudioManager"):
			tree.root.get_node("AudioManager").play_sfx("ui_click", 0.04, -4.0)


static func get_upgrade_icon(choice: Dictionary) -> Texture2D:
	var kind: String = str(choice.get("kind", ""))
	var cid: String = str(choice.get("id", ""))
	match kind:
		"stat_hp", "heal_only":
			return SpriteFactory.get_pickup_texture(3)
		"stat_damage":
			return SpriteFactory.get_projectile_texture(0, 0)
		"stat_speed":
			return SpriteFactory.get_projectile_texture(5, 0)

	match cid:
		"crimson_meteor", "solar_nova", "blaze_rush", "pyro_heart":
			return SpriteFactory.get_projectile_texture(0, 0)
		"phantom_shuriken", "shadow_step", "blade_tempest", "shinobi_reflex", "orbital_blades":
			return SpriteFactory.get_projectile_texture(2, 0)
		"arcane_sanctuary", "starfall", "aether_shield", "mana_resonance":
			return SpriteFactory.get_projectile_texture(3, 0)
		"meteor_slam", "hundred_punches", "titan_guard", "fighting_spirit":
			return SpriteFactory.get_projectile_texture(4, 0)
		"holo_drone":
			return SpriteFactory.get_projectile_texture(1, 1)
		"neon_dash", "emp_overdrive", "overclock_core":
			return SpriteFactory.get_projectile_texture(5, 0)
		"lightning_orb":
			return SpriteFactory.get_projectile_texture(3, 1)
		"vampiric_fang":
			return SpriteFactory.get_projectile_texture(7, 0)
		"magnet_aura":
			return SpriteFactory.get_pickup_texture(1)
		"critical_lens":
			return SpriteFactory.get_pickup_texture(2)
		"vitality_core":
			return SpriteFactory.get_pickup_texture(3)
	return SpriteFactory.get_pickup_texture(0)


## Usa apenas caracteres presentes na fonte padrão (a versão web não tem ★/→).
static func format_level_stars(cur_lv: int, next_lv: int, max_lv: int = 5) -> String:
	var out := ""
	for i in range(1, max_lv + 1):
		if i <= cur_lv:
			out += "|"
		elif i == next_lv:
			out += "+"
		else:
			out += "."
	return "[%s]  Nv.%d >> Nv.%d" % [out, cur_lv, next_lv]


static func build_upgrade_card(choice: Dictionary, current_lv: int, compact: bool, on_pick: Callable) -> Dictionary:
	var col: Color = choice.get("color", BORDER_CYAN)
	var kind: String = str(choice.get("kind", ""))
	var is_power := kind in ["unlock_skill", "upgrade_skill", "unlock_power", "upgrade_power"]

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(250, 260) if compact else Vector2(292, 315)
	panel.add_theme_stylebox_override("panel", make_panel_style(CARD_BG, col, 2, 14))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8 if compact else 10)
	panel.add_child(vb)

	# Faixa superior colorida de categoria
	var ribbon := make_pill_badge(str(choice.get("tag", "EVOLUÇÃO")), col, Color(col.r, col.g, col.b, 0.14), 12)
	vb.add_child(ribbon)

	# Caixa de ícone centralizada com moldura brilhante
	var icon_center := CenterContainer.new()
	vb.add_child(icon_center)
	var icon_frame := PanelContainer.new()
	var frame_sz := 54 if compact else 64
	icon_frame.custom_minimum_size = Vector2(frame_sz, frame_sz)
	icon_frame.add_theme_stylebox_override("panel", make_panel_style(Color("#150F2B"), col, 2, 12))
	icon_center.add_child(icon_frame)

	var icon_tex := TextureRect.new()
	icon_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_tex.texture = get_upgrade_icon(choice)
	icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_tex.custom_minimum_size = Vector2(frame_sz - 16, frame_sz - 16)
	icon_frame.add_child(icon_tex)

	# Título claro
	var title := Label.new()
	title.text = str(choice.get("title", ""))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 16 if compact else 18)
	title.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(title)

	# Estrelas de nível ou destaque do atributo
	var sub_lbl := Label.new()
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 12 if compact else 13)
	if is_power:
		var next_lv := mini(5, current_lv + 1)
		sub_lbl.text = "NOVO PODER!  [+....]  Nv.1" if current_lv == 0 else format_level_stars(current_lv, next_lv, 5)
		sub_lbl.add_theme_color_override("font_color", BORDER_GOLD)
	else:
		sub_lbl.text = "BÔNUS IMEDIATO"
		sub_lbl.add_theme_color_override("font_color", col)
	vb.add_child(sub_lbl)

	# Descrição legível
	var desc := Label.new()
	desc.text = str(choice.get("desc", ""))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.add_theme_color_override("font_color", TEXT_MUTED)
	desc.add_theme_font_size_override("font_size", 12 if compact else 13)
	vb.add_child(desc)

	var btn := Button.new()
	btn.text = "Escolher"
	var touch := SaveManager.should_show_touch_controls()
	btn.custom_minimum_size = Vector2(0, 64 if touch else (38 if compact else 42))
	style_button(btn, col, Color(col.r * 0.35, col.g * 0.35, col.b * 0.45, 0.95))
	btn.pressed.connect(on_pick)
	vb.add_child(btn)

	return {"panel": panel, "button": btn}


static func attach_animated_bg(parent: Control, tint_a: Color = Color("#070B16"), tint_b: Color = Color("#132245")) -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = tint_a
	bg.z_index = -10
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	parent.move_child(bg, 0)

	var grad_rect := ColorRect.new()
	grad_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	grad_rect.color = Color(tint_b.r, tint_b.g, tint_b.b, 0.35)
	grad_rect.z_index = -9
	grad_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(grad_rect)
	parent.move_child(grad_rect, 1)

	var particles := CPUParticles2D.new()
	particles.position = Vector2(640, -20)
	particles.amount = 36
	particles.lifetime = 8.0
	particles.preprocess = 5.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(680, 20)
	particles.direction = Vector2(-0.25, 1.0)
	particles.spread = 18.0
	particles.gravity = Vector2(10, 12)
	particles.initial_velocity_min = 38.0
	particles.initial_velocity_max = 88.0
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 7.0
	particles.color = Color(1.0, 0.55, 0.80, 0.38)
	particles.z_index = -8
	parent.add_child(particles)
	parent.move_child(particles, 2)


static func bind_responsive_box(box: BoxContainer, min_horizontal_width: float = 880.0) -> void:
	var box_ref: WeakRef = weakref(box)
	var vp: Viewport = box.get_viewport()
	var update_fn := func():
		var target := box_ref.get_ref() as BoxContainer
		if target == null or not is_instance_valid(target):
			return
		var rect := target.get_viewport_rect().size
		target.vertical = (rect.x < min_horizontal_width or rect.x < rect.y)
	vp.size_changed.connect(update_fn)
	box.tree_exiting.connect(func():
		if is_instance_valid(vp) and vp.size_changed.is_connected(update_fn):
			vp.size_changed.disconnect(update_fn)
	)
	update_fn.call()
