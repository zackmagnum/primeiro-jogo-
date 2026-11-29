extends Control
## Tela de Seleção de Dificuldade: Fácil, Normal, Difícil e Modo Escola.

@onready var cards_box: Container = $Margin/RootVBox/Scroll/CardsRow
@onready var btn_back: Button = $Margin/RootVBox/Footer/BtnBack
@onready var btn_confirm: Button = $Margin/RootVBox/Footer/BtnConfirm

var _selected_diff: String = "normal"


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	_selected_diff = str(SaveManager.data.get("selected_difficulty", "normal"))

	UITheme.style_button(btn_back, UITheme.BORDER_PINK)
	UITheme.style_button(btn_confirm, UITheme.BORDER_GOLD, Color("#4A258C"))
	btn_back.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/UI/CharacterSelect.tscn"))
	btn_confirm.pressed.connect(func():
		SaveManager.data["selected_difficulty"] = _selected_diff
		SaveManager.save_game()
		get_tree().change_scene_to_file("res://Scenes/UI/PrepScreen.tscn")
	)
	_build_cards()


func _build_cards() -> void:
	for c in cards_box.get_children():
		c.queue_free()

	for did in GameData.DIFFICULTY_ORDER:
		var d: Dictionary = GameData.DIFFICULTIES[did]
		var active: bool = (did == _selected_diff)
		var col: Color = d["color"]

		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(260, 340)
		panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#322263") if active else UITheme.CARD_BG, col if active else col.darkened(0.45), 3 if active else 2, 14))
		cards_box.add_child(panel)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 12)
		panel.add_child(vb)

		var title := Label.new()
		title.text = d["name"]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_color", col)
		title.add_theme_font_size_override("font_size", 24)
		vb.add_child(title)

		var sub := Label.new()
		sub.text = d["subtitle"]
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_color_override("font_color", UITheme.BORDER_GOLD if did == "school" else UITheme.TEXT_LIGHT)
		sub.add_theme_font_size_override("font_size", 13)
		vb.add_child(sub)

		var desc := Label.new()
		desc.text = d["desc"]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		desc.add_theme_font_size_override("font_size", 14)
		vb.add_child(desc)

		var mults := Label.new()
		mults.text = "HP Inimigos: x%.2f  |  Dano: x%.2f\nHordas: x%.2f  |  Moedas: x%.2f" % [float(d["hp_mult"]), float(d["dmg_mult"]), float(d["count_mult"]), float(d["coin_mult"])]
		mults.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mults.add_theme_font_size_override("font_size", 13)
		vb.add_child(mults)

		var btn := Button.new()
		btn.text = "SELECIONADA" if active else "Escolher"
		UITheme.style_button(btn, col)
		btn.pressed.connect(func():
			_selected_diff = did
			_build_cards()
		)
		vb.add_child(btn)
		if active:
			btn.grab_focus()
