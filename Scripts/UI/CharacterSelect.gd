extends Control
## Tela de Seleção de Personagem: lista os 5 heróis originais com retrato,
## descrição, poderes principais, indicação de bloqueio e botão confirmar.

@onready var list_box: VBoxContainer = $Margin/RootVBox/Content/LeftList/Scroll/HeroList
@onready var detail_panel: PanelContainer = $Margin/RootVBox/Content/DetailPanel
@onready var preview_sprite: AnimatedSprite2D = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/TopRow/PreviewBox/PreviewSprite
@onready var name_lbl: Label = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/TopRow/Info/NameLbl
@onready var title_lbl: Label = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/TopRow/Info/TitleLbl
@onready var status_lbl: Label = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/TopRow/Info/StatusLbl
@onready var desc_lbl: Label = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/DescLbl
@onready var stats_lbl: Label = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/StatsLbl
@onready var powers_box: VBoxContainer = $Margin/RootVBox/Content/DetailPanel/DetailScroll/VBox/PowersBox

@onready var btn_back: Button = $Margin/RootVBox/Footer/BtnBack
@onready var btn_skins: Button = $Margin/RootVBox/Footer/BtnSkins
@onready var btn_confirm: Button = $Margin/RootVBox/Footer/BtnConfirm

var _focused_hero: String = "blaze_kun"


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	UITheme.bind_responsive_box($Margin/RootVBox/Content, 880.0)
	detail_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_CYAN, 2, 14))

	_focused_hero = str(SaveManager.data.get("selected_hero", "blaze_kun"))
	UITheme.style_button(btn_back, UITheme.BORDER_PINK)
	UITheme.style_button(btn_skins, UITheme.BORDER_CYAN)
	UITheme.style_button(btn_confirm, UITheme.BORDER_GOLD, Color("#4A258C"))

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


func _rebuild_list() -> void:
	for c in list_box.get_children():
		c.queue_free()

	for hid in GameData.HERO_ORDER:
		var h: Dictionary = GameData.HEROES[hid]
		var unlocked: bool = SaveManager.is_hero_unlocked(hid)
		var is_sel: bool = (hid == _focused_hero)
		var border := Color(h["color"]) if is_sel else (UITheme.BORDER_CYAN if unlocked else Color("#5A5570"))
		var fill := Color("#332463") if is_sel else (UITheme.CARD_BG if unlocked else UITheme.CARD_LOCKED)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(360, 86)
		UITheme.style_button(btn, border, fill)

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(margin)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		margin.add_child(row)

		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(58, 58)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#150F2B"), border, 2, 10))
		row.add_child(frame)

		var portrait := TextureRect.new()
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.texture = SpriteFactory.get_portrait(str(GameData.get_skin_data(hid, SaveManager.get_equipped_skin(hid))["sprite"]), 32)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.modulate = Color.WHITE if unlocked else Color(0.45, 0.45, 0.55, 1.0)
		frame.add_child(portrait)

		var info := VBoxContainer.new()
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)

		var nm := Label.new()
		nm.text = "%s — %s" % [h["name"], h["title"]]
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.add_theme_color_override("font_color", h["color"] if unlocked else UITheme.TEXT_MUTED)
		nm.add_theme_font_size_override("font_size", 15)
		info.add_child(nm)

		var badge_txt := ("✔ DESBLOQUEADO" if unlocked else ("🔒 " + str(h["unlock_hint"])))
		var badge := UITheme.make_pill_badge(badge_txt, Color("#69F0AE") if unlocked else Color("#FF5252"))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		info.add_child(badge)

		btn.pressed.connect(func():
			_focused_hero = hid
			_rebuild_list()
			_show_hero_details(hid)
		)
		list_box.add_child(btn)
		if is_sel:
			btn.grab_focus()


func _show_hero_details(hid: String) -> void:
	var h: Dictionary = GameData.HEROES[hid]
	var unlocked := SaveManager.is_hero_unlocked(hid)
	var skin := GameData.get_skin_data(hid, SaveManager.get_equipped_skin(hid))

	preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_sprite.sprite_frames = SpriteFactory.get_character_frames(str(skin["sprite"]), 32)
	preview_sprite.scale = Vector2(3.6, 3.6)
	preview_sprite.play("idle")
	preview_sprite.modulate = Color.WHITE if unlocked else Color(0.45, 0.45, 0.55, 1.0)

	name_lbl.text = h["name"]
	name_lbl.add_theme_color_override("font_color", h["color"])
	title_lbl.text = "%s  •  %s" % [h["title"], h["role"]]
	if unlocked:
		status_lbl.text = "PERSONAGEM DESBLOQUEADO"
		status_lbl.add_theme_color_override("font_color", Color("#69F0AE"))
	else:
		status_lbl.text = "BLOQUEADO — " + str(h["unlock_hint"])
		status_lbl.add_theme_color_override("font_color", Color("#FF5252"))

	desc_lbl.text = h["description"]
	stats_lbl.text = "Vida Base: %d   |   Dano Base: %d   |   Velocidade: %d   |   Crítico: %d%%" % [
		int(h["base_hp"]), int(h["base_damage"]), int(h["base_speed"]), int(roundf(float(h["crit_chance"]) * 100.0))
	]

	for c in powers_box.get_children():
		c.queue_free()

	_add_power_line("Ataque Básico: " + str(h["basic_name"]), str(h["basic_desc"]), Color(h["accent"]))
	for sid in h["skills"]:
		var sk: Dictionary = GameData.SKILLS[sid]
		_add_power_line("Habilidade: " + str(sk["name"]), str(sk["desc"]), Color(sk["color"]))
	var pas: Dictionary = GameData.SKILLS[str(h["passive_id"])]
	_add_power_line(str(pas["name"]), str(pas["desc"]), Color(pas["color"]))

	btn_confirm.disabled = not unlocked
	btn_skins.disabled = not unlocked
	btn_confirm.text = "Confirmar e Continuar" if str(RunState.get_meta("flow_mode", "play")) == "play" else "Confirmar Herói"


func _add_power_line(ptitle: String, pdesc: String, col: Color) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1A1333CC"), col.darkened(0.25), 1, 8))
	var vb := VBoxContainer.new()
	row.add_child(vb)
	var l1 := Label.new()
	l1.text = ptitle
	l1.add_theme_color_override("font_color", col)
	l1.add_theme_font_size_override("font_size", 14)
	vb.add_child(l1)
	var l2 := Label.new()
	l2.text = pdesc
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	l2.add_theme_font_size_override("font_size", 12)
	vb.add_child(l2)
	powers_box.add_child(row)


func _on_confirm() -> void:
	if not SaveManager.is_hero_unlocked(_focused_hero):
		return
	SaveManager.data["selected_hero"] = _focused_hero
	SaveManager.save_game()
	if str(RunState.get_meta("flow_mode", "play")) == "play":
		get_tree().change_scene_to_file("res://Scenes/UI/DifficultySelect.tscn")
	else:
		get_tree().change_scene_to_file("res://Scenes/UI/TitleScreen.tscn")
