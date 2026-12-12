extends Control
## Uma fileira de heróis, uma prévia e uma ação explícita. A lista permanece
## intacta ao mudar de seleção para manter o foco do teclado e do controle.

const STATS := [
	["Vida", "base_hp", 180.0, UITheme.MINT],
	["Dano", "base_damage", 32.0, Color("#FF92A7")],
	["Velocidade", "base_speed", 280.0, UITheme.BORDER_CYAN],
	["Crítico", "crit_chance", 0.30, UITheme.BORDER_GOLD],
]
const PowerSummary := preload("res://Scripts/UI/PowerList.gd")

var _selected: String
var _preview := HeroPreview3D.new()
var _skills := PowerSummary.new()
var _play := true


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	_play = str(RunState.get_meta("flow_mode", "play")) == "play"
	%Heading.text = "Escolha seu herói" if _play else "Seus heróis"
	%Coin.texture = UITheme.get_upgrade_icon({"id": "coin"})
	%Balance.text = str(SaveManager.get_coins())
	%Balance.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	%Description.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	%Unlock.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	for label in [%Heading, %HeroName, %Section]:
		UITheme.strong(label)
	UITheme.style_button(%Back)
	UITheme.style_button(%Looks)
	UITheme.style_primary(%Confirm)
	%Confirm.size_flags_stretch_ratio = 1.6
	%Back.pressed.connect(_back)
	%Looks.pressed.connect(_open_skins)
	%Confirm.pressed.connect(_confirm)
	_preview.auto_rotate = false
	%Stage.add_child(_preview)
	_preview.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_preview.set_framing(4.6, 1.45, 0.97)
	%Powers.add_child(_skills)
	_skills.size_flags_vertical = SIZE_EXPAND_FILL
	for id in GameData.HERO_ORDER:
		_add_hero(id)
	for stat in STATS:
		_add_stat(stat)
	var id := str(SaveManager.data.selected_hero)
	_select(id if id in GameData.HERO_ORDER else GameData.HERO_ORDER[0])
	resized.connect(_layout)
	_layout()
	if not SaveManager.should_show_touch_controls():
		%Roster.get_node(_selected).grab_focus()


func _add_hero(id: String) -> void:
	var hero: Dictionary = GameData.HEROES[id]
	var available := SaveManager.is_hero_unlocked(id)
	var btn := Button.new()
	btn.name = id
	btn.size_flags_horizontal = SIZE_EXPAND_FILL
	btn.accessibility_name = hero.name if available else hero.name + ". " + hero.unlock_hint
	btn.pressed.connect(_select.bind(id))
	%Roster.add_child(btn)
	var group := BoxContainer.new()
	group.name = "Face"
	group.mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	group.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	group.add_theme_constant_override("separation", 5)
	btn.add_child(group)
	var portrait := TextureRect.new()
	portrait.texture = Portraits.get_portrait(id, SaveManager.get_equipped_skin(id))
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not available:
		portrait.modulate = Color("#9EA7C4")
	group.add_child(portrait)
	var tag := Label.new()
	tag.text = hero.name
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	group.add_child(tag)
	var state := TextureRect.new()
	state.name = "State"
	state.texture = UITheme.get_upgrade_icon({"id": "check" if available else "lock"})
	state.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	state.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	state.mouse_filter = MOUSE_FILTER_IGNORE
	state.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	btn.add_child(state)


func _add_stat(stat: Array) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	%Stats.add_child(box)
	var label := Label.new()
	label.text = stat[0]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	box.add_child(label)
	var number := Label.new()
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_color_override("font_color", stat[3])
	UITheme.strong(number)
	box.add_child(number)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = stat[2]
	bar.step = 0.01
	bar.custom_minimum_size.y = 6
	for part in ["background", "fill"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.bg_color = stat[3] if part == "fill" else Color("#364968")
		bar.add_theme_stylebox_override(part, style)
	box.add_child(bar)


func _layout() -> void:
	var tall := size.y > size.x
	var margin := maxi(24, roundi((size.x - 1220) * 0.5))
	$Margin.add_theme_constant_override("margin_left", margin)
	$Margin.add_theme_constant_override("margin_right", margin)
	%Details.vertical = tall
	%Intro.vertical = not tall
	%Profile.custom_minimum_size = Vector2(0, 340) if tall else Vector2(minf(size.x * 0.4, 480), 0)
	%Stage.custom_minimum_size = Vector2(230, 220) if tall else Vector2(0, 112)
	%Coin.custom_minimum_size.x = 36 if tall else 28
	%HeroName.add_theme_font_size_override("font_size", 46 if tall else 28)
	%Job.add_theme_font_size_override("font_size", 26 if tall else 18)
	for label in [%Description, %Unlock]:
		label.add_theme_font_size_override("font_size", 23 if tall else 16)
	%Heading.add_theme_font_size_override("font_size", 40 if tall else 30)
	%Section.add_theme_font_size_override("font_size", 29 if tall else 21)
	%Balance.add_theme_font_size_override("font_size", 28 if tall else 21)
	for btn in %Roster.get_children():
		btn.custom_minimum_size.y = 132 if tall else 80
		var face: BoxContainer = btn.get_node("Face")
		face.vertical = tall
		face.get_child(0).custom_minimum_size = Vector2.ONE * (76 if tall else 48)
		face.get_child(1).add_theme_font_size_override("font_size", 23 if tall else 18)
		var mark: TextureRect = btn.get_node("State")
		var extent := 26 if tall else 19
		mark.offset_left = -extent - 7
		mark.offset_right = -7
		mark.offset_top = 6
		mark.offset_bottom = extent + 6
	for box in %Stats.get_children():
		box.get_child(0).add_theme_font_size_override("font_size", 21 if tall else 14)
		box.get_child(1).add_theme_font_size_override("font_size", 29 if tall else 20)
	for btn in %Footer.get_children():
		btn.custom_minimum_size.y = 104 if tall else (72 if SaveManager.should_show_touch_controls() else 60)
		btn.add_theme_font_size_override("font_size", 27 if tall else 20)


func _select(id: String) -> void:
	if id == _selected:
		return
	_selected = id
	var hero: Dictionary = GameData.HEROES[id]
	var available := SaveManager.is_hero_unlocked(id)
	for button in %Roster.get_children():
		var active: bool = button.name == id
		UITheme.style_button(button, UITheme.MINT if active else UITheme.LINE, Color("#154851") if active else UITheme.CARD_BG)
		button.get_node("State").visible = active or not SaveManager.is_hero_unlocked(button.name)
	%Profile.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color("#111D35").lerp(hero.color, 0.10), UITheme.LINE, 1, 18))
	_preview.set_hero(id, SaveManager.get_equipped_skin(id))
	%HeroName.text = hero.name
	%Job.text = hero.title
	%Job.add_theme_color_override("font_color", Color(hero.accent).lightened(0.32))
	%Description.text = hero.description if available else hero.role
	%Unlock.visible = not available
	%Unlock.text = hero.unlock_hint
	for i in STATS.size():
		var value: float = hero[STATS[i][1]]
		var box := %Stats.get_child(i)
		box.get_child(1).text = "%d%%" % roundi(value * 100) if STATS[i][1] == "crit_chance" else str(roundi(value))
		box.get_child(2).value = value
	_skills.populate(id)
	_skills.scroll_vertical = 0
	%Looks.disabled = not available
	%Confirm.disabled = not available
	%Confirm.text = ("Continuar" if _play else "Selecionar") if available else "Bloqueado"


func _open_skins() -> void:
	if not SaveManager.is_hero_unlocked(_selected):
		return
	SaveManager.data.selected_hero = _selected
	SaveManager.save_game()
	RunState.set_meta("skin_return", "res://Scenes/UI/CharacterSelect.tscn")
	get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/SkinSelect.tscn")


func _confirm() -> void:
	if not SaveManager.is_hero_unlocked(_selected):
		return
	SaveManager.data.selected_hero = _selected
	SaveManager.save_game()
	if _play:
		get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/DifficultySelect.tscn")
	else:
		_back()


func _back() -> void:
	get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/TitleScreen.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
