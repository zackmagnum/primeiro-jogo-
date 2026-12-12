extends Control
## Tela de Preparação antes da run: resume Herói, Poderes, Skin, Dificuldade,
## permite escolher um Mapa desbloqueado e iniciar a Onda 1.

@onready var summary_panel: PanelContainer = $Margin/RootVBox/Content/SummaryPanel
var hero_preview: HeroPreview3D
@onready var hero_title: Label = $Margin/RootVBox/Content/SummaryPanel/VBox/Top/Info/HeroTitle
@onready var skin_lbl: Label = $Margin/RootVBox/Content/SummaryPanel/VBox/Top/Info/SkinLbl
@onready var diff_lbl: Label = $Margin/RootVBox/Content/SummaryPanel/VBox/Top/Info/DiffLbl
@onready var powers_lbl: Label = $Margin/RootVBox/Content/SummaryPanel/VBox/PowersScroll/PowersLbl

@onready var maps_box: VBoxContainer = $Margin/RootVBox/Content/MapPanel/VBox/Scroll/MapsList
@onready var btn_back: Button = $Margin/RootVBox/Footer/BtnBack
@onready var btn_skins: Button = $Margin/RootVBox/Footer/BtnSkins
@onready var btn_start: Button = $Margin/RootVBox/Footer/BtnStart

var _selected_map: String = "forest"


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	UITheme.bind_responsive_box($Margin/RootVBox/Content, 880.0)
	summary_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_CYAN, 2, 14))
	$Margin/RootVBox/Content/MapPanel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_PINK, 2, 14))

	_selected_map = str(SaveManager.data.get("selected_map", "forest"))
	if not GameData.MAPS.has(_selected_map) or not SaveManager.is_map_unlocked(_selected_map):
		_selected_map = "forest"

	UITheme.style_button(btn_back, UITheme.BORDER_PINK)
	UITheme.style_button(btn_skins, UITheme.BORDER_CYAN)
	UITheme.style_button(btn_start, UITheme.BORDER_GOLD, Color("#512DA8"))

	btn_back.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/UI/DifficultySelect.tscn"))
	btn_skins.pressed.connect(func():
		RunState.set_meta("skin_return", "res://Scenes/UI/PrepScreen.tscn")
		get_tree().change_scene_to_file("res://Scenes/UI/SkinSelect.tscn")
	)
	btn_start.pressed.connect(_start_run)

	_populate_summary()
	_rebuild_maps()
	btn_start.grab_focus()


func _populate_summary() -> void:
	var hid := str(SaveManager.data.get("selected_hero", "blaze_kun"))
	var h: Dictionary = GameData.HEROES[hid]
	var skin_id := SaveManager.get_equipped_skin(hid)
	var skin := GameData.get_skin_data(hid, skin_id)
	var diff_id := str(SaveManager.data.get("selected_difficulty", "normal"))
	var diff: Dictionary = GameData.DIFFICULTIES[diff_id]

	if hero_preview == null:
		hero_preview = HeroPreview3D.new()
		hero_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		$Margin/RootVBox/Content/SummaryPanel/VBox/Top/Stage.add_child(hero_preview)
		hero_preview.set_framing(4.6, 1.45, 0.95)
	hero_preview.set_hero(hid, skin_id)
	var aura := GameData.get_cosmetic_aura(str(SaveManager.data.get("equipped_aura", "aura_none")))
	hero_preview.set_aura(aura["color"])

	hero_title.text = "%s — %s" % [h["name"], h["title"]]
	hero_title.add_theme_color_override("font_color", h["color"])
	skin_lbl.text = "Skin Equipada: " + str(skin["name"])
	diff_lbl.text = "Dificuldade: %s (%s)" % [diff["name"], diff["subtitle"]]
	diff_lbl.add_theme_color_override("font_color", diff["color"])

	var lines := PackedStringArray(["• Básico: %s — %s" % [h["basic_name"], h["basic_desc"]]])
	for sid in h["skills"]:
		var sk: Dictionary = GameData.SKILLS[sid]
		lines.append("• %s: %s" % [sk["name"], sk["desc"]])
	var pas: Dictionary = GameData.SKILLS[str(h["passive_id"])]
	lines.append("• %s: %s" % [pas["name"], pas["desc"]])
	powers_lbl.text = "\n".join(lines)


func _rebuild_maps() -> void:
	for c in maps_box.get_children():
		c.queue_free()

	for mid in GameData.MAP_ORDER:
		var m: Dictionary = GameData.MAPS[mid]
		var unlocked: bool = SaveManager.is_map_unlocked(mid)
		var active: bool = (mid == _selected_map)
		var border := Color(m["border_color"]) if active else (UITheme.BORDER_CYAN if unlocked else Color("#5A5570"))
		var fill := Color("#332463") if active else (UITheme.CARD_BG if unlocked else UITheme.CARD_LOCKED)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(420, 96)
		btn.disabled = not unlocked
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
		frame.custom_minimum_size = Vector2(64, 64)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#120C22"), border, 2, 10))
		row.add_child(frame)

		var tile_preview := TextureRect.new()
		tile_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tile_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile_preview.texture = load(str(m["tile"])) as Texture2D
		tile_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tile_preview.modulate = Color.WHITE if unlocked else Color(0.45, 0.45, 0.55, 1.0)
		frame.add_child(tile_preview)

		var info := VBoxContainer.new()
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)

		var top_line := HBoxContainer.new()
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_theme_constant_override("separation", 8)
		info.add_child(top_line)

		var nm := Label.new()
		nm.text = str(m["name"])
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", Color(m["border_color"]) if unlocked else UITheme.TEXT_MUTED)
		top_line.add_child(nm)

		var badge_txt := "SELECIONADO ✔" if active else ("LIBERADO" if unlocked else ("BLOQUEADO • " + str(m["unlock_hint"])))
		var badge_col := UITheme.BORDER_GOLD if active else (Color("#69F0AE") if unlocked else Color("#FF5252"))
		var badge := UITheme.make_pill_badge(badge_txt, badge_col)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_child(badge)

		var desc := Label.new()
		desc.text = str(m["desc"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		info.add_child(desc)

		btn.pressed.connect(func():
			_selected_map = mid
			SaveManager.data["selected_map"] = mid
			SaveManager.save_game()
			_rebuild_maps()
		)
		maps_box.add_child(btn)


func _start_run() -> void:
	SaveManager.data["selected_map"] = _selected_map
	SaveManager.save_game()
	RunState.start_new_run()
	get_tree().change_scene_to_file("res://Scenes/Gameplay/BattleArena.tscn")
