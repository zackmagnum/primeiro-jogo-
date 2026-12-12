extends Control
## Quatro níveis sempre visíveis. A escolha só é salva ao continuar.

const STATS := {
	"hp_mult": "Vida dos inimigos",
	"dmg_mult": "Dano dos inimigos",
	"speed_mult": "Velocidade dos inimigos",
	"count_mult": "Tamanho das hordas",
	"xp_mult": "Experiência",
	"coin_mult": "Moedas",
}
const EDGE := UITheme.LINE
const MINT := UITheme.MINT

var _selected_diff: String
var _values := {}


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	var hero_id := str(SaveManager.data.get("selected_hero", "blaze_kun"))
	%HeroName.text = GameData.HEROES[hero_id]["name"]
	%Portrait.texture = Portraits.get_portrait(hero_id, SaveManager.get_equipped_skin(hero_id))
	%Detail.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, EDGE, 1, 18))
	%Selected.add_theme_color_override("font_color", MINT)
	%Description.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	UITheme.strong(%Title)
	UITheme.strong(%Heading)
	UITheme.style_button(%Back)
	UITheme.style_primary(%Continue)
	%Back.pressed.connect(_back)
	%Continue.pressed.connect(_continue)
	for i in GameData.DIFFICULTY_ORDER.size():
		_add_mode(GameData.DIFFICULTY_ORDER[i], i + 1)
	for key in STATS:
		var stat := Label.new()
		stat.text = STATS[key]
		stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stat.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		%Stats.add_child(stat)
		var value := Label.new()
		UITheme.strong(value)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if key == "coin_mult":
			value.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
		elif key == "xp_mult":
			value.add_theme_color_override("font_color", MINT)
		%Stats.add_child(value)
		_values[key] = value

	_select(str(SaveManager.data.get("selected_difficulty", "normal")))
	get_viewport().size_changed.connect(_layout)
	_layout()
	if not SaveManager.should_show_touch_controls():
		%Modes.get_node(_selected_diff).grab_focus()


func _add_mode(id: String, rank: int) -> void:
	var data: Dictionary = GameData.DIFFICULTIES[id]
	var button := Button.new()
	button.name = id
	button.accessibility_name = "%s. %s." % [data["name"], data["subtitle"]]
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_select.bind(id))
	%Modes.add_child(button)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	row.offset_left = 20
	row.offset_right = -16
	row.add_theme_constant_override("separation", 18)
	button.add_child(row)
	var meter := Control.new()
	meter.name = "Meter"
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meter.draw.connect(_draw_rank.bind(meter, rank, data["color"]))
	row.add_child(meter)
	var info := VBoxContainer.new()
	info.name = "Info"
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	var title := Label.new()
	title.name = "Title"
	UITheme.strong(title)
	title.text = data["name"]
	info.add_child(title)
	var subtitle := Label.new()
	subtitle.name = "Subtitle"
	subtitle.text = data["subtitle"]
	subtitle.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	info.add_child(subtitle)
	var coins := Label.new()
	coins.name = "Coins"
	coins.text = ("%.2fx" % data["coin_mult"]).replace(".", ",") + " moedas"
	coins.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	row.add_child(coins)


func _draw_rank(meter: Control, rank: int, color: Color) -> void:
	var step := meter.size.x / 4.0
	for i in 4:
		var height := meter.size.y * (0.4 + 0.2 * i)
		var rect := Rect2(step * i, meter.size.y - height, step * 0.72, height)
		meter.draw_rect(rect, color if i < rank else EDGE)


func _select(id: String) -> void:
	_selected_diff = id if GameData.DIFFICULTIES.has(id) else "normal"
	var data: Dictionary = GameData.DIFFICULTIES[_selected_diff]
	%Heading.text = data["name"]
	%Heading.add_theme_color_override("font_color", Color(data["color"]).lightened(0.24))
	%Description.text = data["desc"]
	for key in STATS:
		_values[key].text = ("%.2fx" % data[key]).replace(".", ",")
	for button in %Modes.get_children():
		var active: bool = button.name == _selected_diff
		UITheme.style_button(button, MINT if active else EDGE, Color("#154851") if active else UITheme.CARD_BG)


func _layout() -> void:
	var vp := get_viewport_rect().size
	var portrait := vp.y > vp.x
	var side := maxi(24, roundi((vp.x - 1180.0) / 2.0))
	$Margin.add_theme_constant_override("margin_left", side)
	$Margin.add_theme_constant_override("margin_right", side)
	%Content.vertical = portrait
	%Title.add_theme_font_size_override("font_size", 42 if portrait else 32)
	%HeroName.add_theme_font_size_override("font_size", 28 if portrait else 21)
	%Portrait.custom_minimum_size = Vector2.ONE * (72 if portrait else 54)
	%Heading.add_theme_font_size_override("font_size", 36 if portrait else 28)
	%Selected.add_theme_font_size_override("font_size", 23 if portrait else 16)
	%Description.add_theme_font_size_override("font_size", 24 if portrait else 17)
	for button in %Modes.get_children():
		button.custom_minimum_size.y = 100 if portrait else 76
		button.get_node("Row/Meter").custom_minimum_size = Vector2.ONE * (52 if portrait else 38)
		button.get_node("Row/Info/Title").add_theme_font_size_override("font_size", 29 if portrait else 22)
		button.get_node("Row/Info/Subtitle").add_theme_font_size_override("font_size", 22 if portrait else 15)
		button.get_node("Row/Coins").add_theme_font_size_override("font_size", 23 if portrait else 16)
		button.get_node("Row/Coins").visible = portrait or vp.x > 1130
	for label in %Stats.get_children():
		label.add_theme_font_size_override("font_size", 24 if portrait else 18)
	for button in [%Back, %Continue]:
		button.custom_minimum_size.y = 102 if portrait else 64
		button.add_theme_font_size_override("font_size", 26 if portrait else 19)


func _back() -> void:
	get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/CharacterSelect.tscn")


func _continue() -> void:
	SaveManager.data["selected_difficulty"] = _selected_diff
	SaveManager.save_game()
	get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/PrepScreen.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
