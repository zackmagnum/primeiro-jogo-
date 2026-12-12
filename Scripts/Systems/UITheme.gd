class_name UITheme
extends RefCounted
## Identidade visual compartilhada pelos menus e pelo combate.

const PANEL_BG := Color("#101C34F5")
const CARD_BG := Color("#192945F5")
const BORDER_CYAN := Color("#62E4EA")
const BORDER_PINK := Color("#FF86AD")
const BORDER_GOLD := Color("#FFD372")
const TEXT_LIGHT := Color("#F8FAFC")
const TEXT_MUTED := Color("#B6C6E0")
const MINT := Color("#5BF0CA")
const LINE := Color("#3C5271")
static var _strong: FontVariation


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
	sb.shadow_color = Color("#03091A50")
	sb.shadow_offset = Vector2(0, 3)
	sb.shadow_size = 3
	return sb


static func strong(label: Control) -> void:
	if _strong == null:
		_strong = FontVariation.new()
		_strong.base_font = ThemeDB.fallback_font
		_strong.variation_embolden = 0.75
	label.add_theme_font_override("font", _strong)


static func style_button(btn: Button, accent: Color = LINE, fill: Color = Color("#192C4B")) -> void:
	var normal := make_panel_style(fill, accent, 2, 14)
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.1)
	hover.border_color = accent.lightened(0.28)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = fill.darkened(0.16)
	pressed.border_color = accent.lightened(0.4)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("#162238")
	disabled.border_color = Color("#263853")
	# A moldura de foco é transparente para preservar a cor da seleção.
	var focus := make_panel_style(Color.TRANSPARENT, Color("#FFE3A0"), 2, 16)
	focus.set_expand_margin_all(3.0)
	focus.shadow_size = 0
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(state, TEXT_LIGHT)
	btn.add_theme_color_override("font_disabled_color", Color("#95A6C1"))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not btn.pressed.is_connected(_play_click):
		btn.pressed.connect(_play_click)


static func style_primary(btn: Button) -> void:
	style_button(btn, MINT, MINT)
	strong(btn)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(state, Color("#06232C"))


static func _play_click() -> void:
	if Engine.get_main_loop() != null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root.has_node("AudioManager"):
			tree.root.get_node("AudioManager").play_sfx("ui_click", 0.04, -4.0)


# Mesma ordem das células em skills.svg (8 colunas de 96 px).
const GLYPHS := [
	"blaze_kun", "crimson_meteor", "solar_nova", "blaze_rush", "pyro_heart",
	"shadow_blade", "phantom_shuriken", "shadow_step", "blade_tempest", "shinobi_reflex",
	"mystic_girl", "arcane_sanctuary", "starfall", "aether_shield", "mana_resonance",
	"iron_fist", "meteor_slam", "hundred_punches", "titan_guard", "fighting_spirit",
	"cyber_cat", "holo_drone", "neon_dash", "emp_overdrive", "overclock_core",
	"lightning_orb", "orbital_blades", "vampiric_fang", "magnet_aura", "critical_lens",
	"vitality_core", "stat_hp", "stat_damage", "stat_speed", "heal_only",
	"lock", "coin", "trophy", "group", "check",
	"wind_step", "frost_echo",
]
static var _icons := {}


static func get_upgrade_icon(choice: Dictionary) -> Texture2D:
	var id := str(choice.get("id", choice.get("kind", "")))
	if not _icons.has(id):
		var i := GLYPHS.find(id)
		if i == -1:
			return SpriteFactory.get_pickup_texture(0)
		var icon := AtlasTexture.new()
		icon.atlas = preload("res://Sprites/UI/skills.svg")
		icon.region = Rect2((i % 8) * 96, floori(i / 8.0) * 96, 96, 96)
		icon.filter_clip = true
		_icons[id] = icon
	return _icons[id]


static func attach_animated_bg(parent: Control, showcase: bool = false) -> void:
	var bg := preload("res://Scripts/UI/MenuBackdrop.gd").new()
	bg.showcase = showcase
	bg.z_index = -10
	parent.add_child(bg)
	parent.move_child(bg, 0)
	var lights := CPUParticles2D.new()
	lights.amount = 26
	lights.lifetime = 9.0
	lights.preprocess = 4.0
	lights.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	lights.direction = Vector2(0.6, -1)
	lights.spread = 25
	lights.gravity = Vector2.ZERO
	lights.initial_velocity_min = 20
	lights.initial_velocity_max = 46
	lights.scale_amount_min = 2.0
	lights.scale_amount_max = 5.0
	lights.color = Color("#FFDA9999")
	lights.z_index = -8
	parent.add_child(lights)
	var place := func():
		lights.position = parent.size * Vector2(0.45, 0.74)
		lights.emission_rect_extents = parent.size * Vector2(0.58, 0.35)
	parent.resized.connect(place)
	place.call()
