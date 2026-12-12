class_name PowerList
extends ScrollContainer
## Poderes na escolha de herói, na preparação e entre ondas.

var _grid := GridContainer.new()
var _hero_id := ""
var _portrait := false


func _ready() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	follow_focus = true
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 6)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_grid)
	get_viewport().size_changed.connect(_resize)
	_resize()


func _resize() -> void:
	var vp := get_viewport_rect().size
	if _grid.get_child_count() > 0 and _portrait == (vp.y > vp.x):
		return
	_portrait = vp.y > vp.x
	populate(_hero_id)


func populate(starting_hero: String = "") -> void:
	_hero_id = starting_hero
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_grid.columns = 1 if _portrait or not _hero_id.is_empty() else 2
	if not _hero_id.is_empty():
		var hero: Dictionary = GameData.HEROES[_hero_id]
		_add_row("Básico", hero.basic_name, hero.basic_desc, _hero_id, hero.accent)
		for id in hero.skills:
			var skill: Dictionary = GameData.SKILLS[id]
			var tag := "Ao evoluir" if skill.slot == 3 else "Habilidade %d" % skill.slot
			_add_row(tag, skill.name, skill.desc, id, skill.color)
		var passive: Dictionary = GameData.SKILLS[hero.passive_id]
		_add_row("Passiva", passive.name, passive.desc, hero.passive_id, passive.color)
	else:
		for powers in [RunState.active_skills, RunState.passive_powers]:
			for id in powers:
				var skill: Dictionary = GameData.SKILLS[id]
				var level := int(powers[id])
				var tag := "Nv. %d" % level if level < 5 else "Máximo"
				var evolved: bool = level == 5 and skill.type != "passive"
				if skill.type != "passive":
					tag += "  •  %s s" % ("%.2f" % RunState.get_effective_cooldown(id)).replace(".", ",")
				_add_row(tag, skill.evolved_name if evolved else skill.name, skill.evolved_desc if evolved else skill.desc, id, skill.color)


func _add_row(tag: String, title: String, effect: String, id: String, color: Color) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.focus_mode = Control.FOCUS_ALL
	var normal := UITheme.make_panel_style(UITheme.CARD_BG, Color.TRANSPARENT, 0, 10)
	var active := UITheme.make_panel_style(UITheme.CARD_BG, UITheme.BORDER_CYAN, 2, 10)
	for style in [normal, active]:
		style.content_margin_top = 6 if _portrait else 3
		style.content_margin_bottom = style.content_margin_top
		style.shadow_size = 0
	panel.add_theme_stylebox_override("panel", normal)
	panel.focus_entered.connect(func(): panel.add_theme_stylebox_override("panel", active))
	panel.focus_exited.connect(func(): panel.add_theme_stylebox_override("panel", normal))
	_grid.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.custom_minimum_size = Vector2.ONE * (54 if _portrait else 38)
	icon.texture = UITheme.get_upgrade_icon({"id": id, "kind": "upgrade_skill"})
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 10)
	info.add_child(heading)
	var title_lbl := Label.new()
	title_lbl.text = title
	UITheme.strong(title_lbl)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 25 if _portrait else 16)
	heading.add_child(title_lbl)
	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.add_theme_color_override("font_color", color.lightened(0.3))
	tag_lbl.add_theme_font_size_override("font_size", 21 if _portrait else 14)
	heading.add_child(tag_lbl)
	var desc := Label.new()
	desc.text = effect
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 22 if _portrait else 14)
	desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	info.add_child(desc)
