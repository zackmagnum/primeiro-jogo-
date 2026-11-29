extends Control
## Tela de Seleção de Personagem moderna (paleta Obsidian Slate + destaque dinâmico
## por herói, barras de atributos visuais e cards de habilidades com ícones).

const PALETTE_BG_A := Color("#070B16")
const PALETTE_BG_B := Color("#102142")
const PALETTE_SURFACE := Color("#0E1629F0")
const PALETTE_SURFACE_ALT := Color("#151F38EB")
const PALETTE_LOCKED := Color("#101420DD")
const PALETTE_BORDER := Color("#2B3B5E")
const PALETTE_TEXT := Color("#F8FAFC")
const PALETTE_SUB := Color("#94A3B8")
const PALETTE_EMERALD := Color("#10B981")
const PALETTE_ROSE := Color("#F43F5E")
const PALETTE_SKY := Color("#38BDF8")
const PALETTE_AMBER := Color("#FBBF24")

const BASIC_ICON_COL := {
	"blaze_kun": 1,
	"shadow_blade": 2,
	"mystic_girl": 3,
	"iron_fist": 4,
	"cyber_cat": 5,
}

@onready var header_panel: PanelContainer = $Margin/RootVBox/HeaderPanel
@onready var coins_badge: PanelContainer = $Margin/RootVBox/HeaderPanel/HeaderBar/CoinsBadge
@onready var coins_lbl: Label = $Margin/RootVBox/HeaderPanel/HeaderBar/CoinsBadge/CoinsLbl
@onready var content_box: BoxContainer = $Margin/RootVBox/Content
@onready var left_panel: PanelContainer = $Margin/RootVBox/Content/LeftPanel
@onready var list_box: VBoxContainer = $Margin/RootVBox/Content/LeftPanel/Scroll/HeroList
@onready var detail_panel: PanelContainer = $Margin/RootVBox/Content/DetailPanel
@onready var hero_banner: PanelContainer = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/HeroBanner
@onready var stage_frame: PanelContainer = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/HeroBanner/TopRow/StageFrame
@onready var preview_sprite: AnimatedSprite2D = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/HeroBanner/TopRow/StageFrame/PreviewBox/PreviewSprite
@onready var name_lbl: Label = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/HeroBanner/TopRow/Info/NameLbl
@onready var badges_row: HFlowContainer = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/HeroBanner/TopRow/Info/BadgesRow
@onready var desc_lbl: Label = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/HeroBanner/TopRow/Info/DescLbl
@onready var stats_panel: PanelContainer = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/StatsPanel
@onready var stats_grid: HFlowContainer = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/StatsPanel/StatsGrid
@onready var powers_box: HFlowContainer = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/PowersBox

@onready var btn_back: Button = $Margin/RootVBox/Footer/BtnBack
@onready var btn_skins: Button = $Margin/RootVBox/Footer/BtnSkins
@onready var btn_confirm: Button = $Margin/RootVBox/Footer/BtnConfirm

var _focused_hero: String = "blaze_kun"
var _hover_phase: float = 0.0
var _base_sprite_pos: Vector2 = Vector2(56, 56)


func _ready() -> void:
	UITheme.attach_animated_bg(self, PALETTE_BG_A, PALETTE_BG_B)
	UITheme.bind_responsive_box(content_box, 900.0)
	_bind_responsive_panels()

	header_panel.add_theme_stylebox_override("panel", _make_card_box(PALETTE_SURFACE, PALETTE_BORDER, 1, 14, 14, 10))
	coins_badge.add_theme_stylebox_override("panel", _make_card_box(Color("#1A1826"), PALETTE_AMBER.darkened(0.15), 1, 999, 12, 6))
	left_panel.add_theme_stylebox_override("panel", _make_card_box(PALETTE_SURFACE, PALETTE_BORDER, 1, 16, 12, 12))
	stats_panel.add_theme_stylebox_override("panel", _make_card_box(Color("#0A1020EB"), PALETTE_BORDER, 1, 14, 14, 12))

	coins_lbl.text = "Moedas Anime: %d" % SaveManager.get_coins()
	_focused_hero = str(SaveManager.data.get("selected_hero", "blaze_kun"))

	UITheme.style_button(btn_back, Color("#64748B"), Color("#1E293B"))
	UITheme.style_button(btn_skins, PALETTE_SKY, Color("#0F2942"))

	btn_back.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/UI/TitleScreen.tscn"))
	btn_skins.pressed.connect(func():
		if SaveManager.is_hero_unlocked(_focused_hero):
			SaveManager.data["selected_hero"] = _focused_hero
			SaveManager.save_game()
		RunState.set_meta("skin_return", "res://Scenes/UI/CharacterSelect.tscn")
		get_tree().change_scene_to_file("res://Scenes/UI/SkinSelect.tscn")
	)
	btn_confirm.pressed.connect(_on_confirm)

	_rebuild_list()
	_show_hero_details(_focused_hero)


func _process(delta: float) -> void:
	_hover_phase += delta * 2.8
	if is_instance_valid(preview_sprite):
		preview_sprite.position = _base_sprite_pos + Vector2(0.0, sin(_hover_phase) * 3.0)


func _bind_responsive_panels() -> void:
	var ref: WeakRef = weakref(self)
	var vp: Viewport = get_viewport()
	var on_resize := func():
		var me := ref.get_ref() as Control
		if me == null or not is_instance_valid(me):
			return
		var sz: Vector2 = me.get_viewport_rect().size
		var stacked: bool = (sz.x < 900.0 or sz.x < sz.y)
		left_panel.custom_minimum_size = Vector2(0, 195) if stacked else Vector2(345, 0)
		left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if stacked else Control.SIZE_FILL
	vp.size_changed.connect(on_resize)
	tree_exiting.connect(func():
		if is_instance_valid(vp) and vp.size_changed.is_connected(on_resize):
			vp.size_changed.disconnect(on_resize)
	)
	on_resize.call()


func _make_card_box(bg: Color, border: Color, bw: int = 2, radius: int = 14, pad_h: int = 14, pad_v: int = 12, left_accent_w: int = -1, glow: Color = Color(0, 0, 0, 0.35)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	if left_accent_w > 0:
		sb.border_width_left = left_accent_w
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = glow
	sb.shadow_size = 10
	return sb


func _clear_container(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _rebuild_list() -> void:
	_clear_container(list_box)

	for hid in GameData.HERO_ORDER:
		var h: Dictionary = GameData.HEROES[hid]
		var unlocked: bool = SaveManager.is_hero_unlocked(hid)
		var is_sel: bool = (hid == _focused_hero)
		var hcol: Color = Color(h["color"])
		var border: Color = hcol if is_sel else (PALETTE_BORDER.lightened(0.15) if unlocked else Color("#283044"))
		var fill: Color = Color(hcol.r * 0.22 + 0.08, hcol.g * 0.22 + 0.11, hcol.b * 0.24 + 0.20, 0.96) if is_sel else (PALETTE_SURFACE_ALT if unlocked else PALETTE_LOCKED)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(250, 82)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var normal_sb := _make_card_box(fill, border, 2 if is_sel else 1, 14, 12, 8, 6 if is_sel else 2, Color(hcol.r, hcol.g, hcol.b, 0.28 if is_sel else 0.0))
		var hover_sb := _make_card_box(fill.lightened(0.08), hcol, 2, 14, 12, 8, 6, Color(hcol.r, hcol.g, hcol.b, 0.35))
		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("focus", hover_sb)
		btn.add_theme_stylebox_override("pressed", hover_sb)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_bottom", 6)
		btn.add_child(margin)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		margin.add_child(row)

		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(58, 58)
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", _make_card_box(Color("#090E1B"), hcol if (is_sel or unlocked) else Color("#334155"), 2, 12, 4, 4))
		row.add_child(frame)

		var portrait := TextureRect.new()
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.texture = SpriteFactory.get_portrait(str(GameData.get_skin_data(hid, SaveManager.get_equipped_skin(hid))["sprite"]), 32)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.modulate = Color.WHITE if unlocked else Color(0.45, 0.48, 0.58, 1.0)
		frame.add_child(portrait)

		var info := VBoxContainer.new()
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var top_line := HFlowContainer.new()
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_theme_constant_override("h_separation", 8)
		top_line.add_theme_constant_override("v_separation", 3)
		info.add_child(top_line)

		var nm := Label.new()
		nm.text = str(h["name"])
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.add_theme_color_override("font_color", PALETTE_TEXT if unlocked else PALETTE_SUB)
		nm.add_theme_font_size_override("font_size", 17)
		top_line.add_child(nm)

		var badge_txt := ("ATIVO" if is_sel and unlocked else ("PRONTO" if unlocked else str(h["unlock_hint"])))
		var badge_col := PALETTE_EMERALD if unlocked else PALETTE_ROSE
		var badge := UITheme.make_pill_badge(badge_txt, badge_col, Color("#0A1220"), 10)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_child(badge)

		var sub_nm := Label.new()
		sub_nm.text = str(h["title"])
		sub_nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_nm.add_theme_color_override("font_color", hcol.lightened(0.25) if unlocked else Color("#64748B"))
		sub_nm.add_theme_font_size_override("font_size", 12)
		info.add_child(sub_nm)

		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click", 0.04, -4.0)
			_focused_hero = hid
			_rebuild_list()
			_show_hero_details(hid)
		)
		list_box.add_child(btn)
		if is_sel:
			btn.grab_focus()


func _show_hero_details(hid: String) -> void:
	var h: Dictionary = GameData.HEROES[hid]
	var unlocked: bool = SaveManager.is_hero_unlocked(hid)
	var hcol: Color = Color(h["color"])
	var haccent: Color = Color(h["accent"])
	var skin: Dictionary = GameData.get_skin_data(hid, SaveManager.get_equipped_skin(hid))

	detail_panel.add_theme_stylebox_override("panel", _make_card_box(PALETTE_SURFACE, hcol.darkened(0.15), 2, 18, 16, 16, -1, Color(hcol.r, hcol.g, hcol.b, 0.22)))
	hero_banner.add_theme_stylebox_override("panel", _make_card_box(Color(hcol.r * 0.14 + 0.05, hcol.g * 0.14 + 0.07, hcol.b * 0.18 + 0.12, 0.92), hcol.darkened(0.2), 1, 16, 14, 14))
	stage_frame.add_theme_stylebox_override("panel", _make_card_box(Color("#080D1B"), haccent, 2, 20, 6, 6, -1, Color(hcol.r, hcol.g, hcol.b, 0.35)))

	var spr_path := str(skin["sprite"])
	var fsize := SpriteFactory.get_detected_frame_size(spr_path, 32, 4)
	preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_sprite.sprite_frames = SpriteFactory.get_character_frames(spr_path, fsize)
	var sc := 3.4 * (32.0 / float(fsize)) * 1.06
	preview_sprite.scale = Vector2(sc, sc)
	preview_sprite.play("idle")
	preview_sprite.modulate = Color.WHITE if unlocked else Color(0.42, 0.46, 0.56, 1.0)

	name_lbl.text = str(h["name"])
	name_lbl.add_theme_color_override("font_color", PALETTE_TEXT)

	_clear_container(badges_row)
	badges_row.add_child(UITheme.make_pill_badge(str(h["title"]), haccent, Color("#0C1324"), 11))
	badges_row.add_child(UITheme.make_pill_badge(str(h["role"]), PALETTE_SKY, Color("#0C1324"), 11))
	if unlocked:
		badges_row.add_child(UITheme.make_pill_badge("DESBLOQUEADO", PALETTE_EMERALD, Color("#08241C"), 11))
	else:
		badges_row.add_child(UITheme.make_pill_badge("BLOQUEADO • " + str(h["unlock_hint"]), PALETTE_ROSE, Color("#260D16"), 11))

	desc_lbl.text = str(h["description"])

	_clear_container(stats_grid)
	_add_stat_bar("VIDA BASE", float(h["base_hp"]), 180.0, str(int(h["base_hp"])), PALETTE_EMERALD)
	_add_stat_bar("DANO BASE", float(h["base_damage"]), 32.0, str(int(h["base_damage"])), PALETTE_ROSE)
	_add_stat_bar("VELOCIDADE", float(h["base_speed"]), 280.0, str(int(h["base_speed"])), PALETTE_SKY)
	_add_stat_bar("CRÍTICO", float(h["crit_chance"]) * 100.0, 30.0, "%d%%" % int(roundf(float(h["crit_chance"]) * 100.0)), PALETTE_AMBER)

	_clear_container(powers_box)

	var basic_tex: Texture2D = SpriteFactory.get_projectile_texture(int(BASIC_ICON_COL.get(hid, 0)), 0)
	_add_power_card("BÁSICO", str(h["basic_name"]), str(h["basic_desc"]), haccent, basic_tex)
	for i in h["skills"].size():
		var sid: String = str(h["skills"][i])
		var sk: Dictionary = GameData.SKILLS[sid]
		_add_power_card("SKILL %d" % (i + 1), str(sk["name"]), str(sk["desc"]), Color(sk["color"]), UITheme.get_upgrade_icon({"id": sid}))
	var pas_id: String = str(h["passive_id"])
	var pas: Dictionary = GameData.SKILLS[pas_id]
	_add_power_card("PASSIVA", str(pas["name"]), str(pas["desc"]), Color(pas["color"]), UITheme.get_upgrade_icon({"id": pas_id}))

	btn_confirm.disabled = not unlocked
	btn_skins.disabled = not unlocked
	if unlocked:
		UITheme.style_button(btn_confirm, PALETTE_EMERALD, Color("#065F46"))
	else:
		UITheme.style_button(btn_confirm, Color("#475569"), Color("#1E293B"))
	btn_confirm.text = "Confirmar e Jogar" if str(RunState.get_meta("flow_mode", "play")) == "play" else "Confirmar Herói"


func _add_stat_bar(title_txt: String, val: float, max_val: float, val_lbl: String, bar_col: Color) -> void:
	var cell := VBoxContainer.new()
	cell.custom_minimum_size = Vector2(150, 0)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 4)

	var top := HBoxContainer.new()
	var lbl_t := Label.new()
	lbl_t.text = title_txt
	lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_t.add_theme_color_override("font_color", PALETTE_SUB)
	lbl_t.add_theme_font_size_override("font_size", 11)
	top.add_child(lbl_t)

	var lbl_v := Label.new()
	lbl_v.text = val_lbl
	lbl_v.add_theme_color_override("font_color", bar_col.lightened(0.2))
	lbl_v.add_theme_font_size_override("font_size", 12)
	top.add_child(lbl_v)
	cell.add_child(top)

	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(0, 10)
	pb.show_percentage = false
	pb.max_value = max_val
	pb.value = clampf(val, 0.0, max_val)

	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color("#162038")
	bg_sb.set_corner_radius_all(6)
	pb.add_theme_stylebox_override("background", bg_sb)

	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = bar_col
	fill_sb.set_corner_radius_all(6)
	pb.add_theme_stylebox_override("fill", fill_sb)
	cell.add_child(pb)

	stats_grid.add_child(cell)


func _add_power_card(tag_txt: String, ptitle: String, pdesc: String, col: Color, icon_tex: Texture2D) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(265, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _make_card_box(Color("#111A30EB"), col.darkened(0.3), 1, 12, 10, 10))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(40, 40)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.add_theme_stylebox_override("panel", _make_card_box(Color("#090E1B"), col, 1, 10, 4, 4))
	row.add_child(icon_box)

	var tr := TextureRect.new()
	tr.texture = icon_tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_box.add_child(tr)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	row.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	vb.add_child(head)

	var pill := UITheme.make_pill_badge(tag_txt, col, Color("#0A1020"), 9)
	head.add_child(pill)

	var l1 := Label.new()
	l1.text = ptitle
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l1.add_theme_color_override("font_color", PALETTE_TEXT)
	l1.add_theme_font_size_override("font_size", 13)
	l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(l1)

	var l2 := Label.new()
	l2.text = pdesc
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.add_theme_color_override("font_color", PALETTE_SUB)
	l2.add_theme_font_size_override("font_size", 11)
	vb.add_child(l2)

	powers_box.add_child(card)


func _on_confirm() -> void:
	if not SaveManager.is_hero_unlocked(_focused_hero):
		return
	SaveManager.data["selected_hero"] = _focused_hero
	SaveManager.save_game()
	if str(RunState.get_meta("flow_mode", "play")) == "play":
		get_tree().change_scene_to_file("res://Scenes/UI/DifficultySelect.tscn")
	else:
		get_tree().change_scene_to_file("res://Scenes/UI/TitleScreen.tscn")
