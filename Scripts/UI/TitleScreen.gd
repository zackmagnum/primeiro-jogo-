extends Control
## Menu principal. A vitrine é reposicionada ao girar o aparelho, sem recriar o modelo.

@onready var layout: VBoxContainer = $MainLayout
@onready var logo: TextureRect = $MainLayout/LogoBox/Logo
@onready var stage: Control = $ShowcaseAnchor
@onready var play: Button = $MainLayout/Play
@onready var menu: GridContainer = $MainLayout/MenuButtons
@onready var exit_button: Button = $MainLayout/BtnQuit


func _ready() -> void:
	get_tree().paused = false
	AudioManager.play_music("menu")
	UITheme.attach_animated_bg(self, true)
	_add_stat("coin", str(SaveManager.get_coins()), "Moedas", UITheme.BORDER_GOLD)
	_add_stat("trophy", str(SaveManager.data.get("best_wave", 0)), "Melhor onda", UITheme.BORDER_CYAN)
	_add_stat("group", "%d / %d" % [SaveManager.data.unlocked_heroes.size(), GameData.HERO_ORDER.size()], "Heróis", Color("#C9B5FF"))

	UITheme.style_primary(play)
	for button in menu.get_children():
		UITheme.style_button(button)
	UITheme.style_button(exit_button)
	exit_button.visible = not OS.has_feature("web")
	play.pressed.connect(_heroes.bind("play"))
	menu.get_node("BtnChars").pressed.connect(_heroes.bind("browse"))
	menu.get_node("BtnSkins").pressed.connect(func():
		RunState.set_meta("skin_return", "res://Scenes/UI/TitleScreen.tscn")
		get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/SkinSelect.tscn")
	)
	menu.get_node("BtnOptions").pressed.connect(func(): get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/OptionsScreen.tscn"))
	menu.get_node("BtnCredits").pressed.connect(func(): get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/CreditsScreen.tscn"))
	exit_button.pressed.connect(get_tree().quit)

	var hero := str(SaveManager.data.selected_hero)
	var preview := HeroPreview3D.new()
	preview.auto_rotate = false
	stage.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.set_framing(4.8, 1.5, 0.98)
	preview.set_hero(hero, SaveManager.get_equipped_skin(hero))
	preview.set_aura(GameData.get_cosmetic_aura(SaveManager.data.equipped_aura).color)
	var intro := create_tween()
	intro.tween_property(logo.material, "shader_parameter/sweep", 1.0, 0.72)
	intro.tween_callback(func(): logo.material = null)
	resized.connect(_layout)
	layout.sort_children.connect(_place_hero)
	logo.resized.connect(_place_hero)
	_layout()
	if not SaveManager.should_show_touch_controls():
		play.grab_focus()


func _heroes(flow: String) -> void:
	RunState.set_meta("flow_mode", flow)
	get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/CharacterSelect.tscn")


func _add_stat(id: String, value: String, title: String, color: Color) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.LINE, 1, 14))
	$MainLayout/Stats.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	panel.add_child(stack)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 8)
	stack.add_child(top)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.texture = UITheme.get_upgrade_icon({"id": id})
	top.add_child(icon)
	var number := Label.new()
	number.text = value
	number.add_theme_color_override("font_color", color)
	UITheme.strong(number)
	top.add_child(number)
	var caption := Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	caption.text = title
	stack.add_child(caption)


func _layout() -> void:
	var tall := size.y > size.x
	var wide := minf(size.x - 72, 700) if tall else minf(510, size.x * 0.43)
	var gap := 18 if tall else 12
	layout.add_theme_constant_override("separation", gap)
	for panel in $MainLayout/Stats.get_children():
		var stack: VBoxContainer = panel.get_child(0)
		stack.get_child(0).get_child(0).custom_minimum_size = Vector2.ONE * (36 if tall else 25)
		stack.get_child(0).get_child(1).add_theme_font_size_override("font_size", 30 if tall else 21)
		stack.get_child(1).add_theme_font_size_override("font_size", 22 if tall else 15)
	for btn in menu.get_children() + [exit_button]:
		btn.custom_minimum_size.y = 94 if tall else 58
		btn.add_theme_font_size_override("font_size", 28 if tall else 20)
	play.custom_minimum_size.y = 108 if tall else 74
	play.add_theme_font_size_override("font_size", 38 if tall else 28)
	logo.custom_minimum_size = Vector2(wide, wide * 0.30)
	# Em pé a vitrine ocupa o espaço entre a marca e os comandos.
	var side := (size.x - wide) * 0.5 if tall else size.x * 0.275 - wide * 0.5
	layout.offset_left = side
	layout.offset_right = side + wide - size.x
	$MainLayout/LogoBox.size_flags_vertical = SIZE_EXPAND_FILL if tall else SIZE_FILL
	layout.offset_top = 22
	layout.offset_bottom = -48
	_place_hero.call_deferred()


func _place_hero() -> void:
	var span := minf(size.y * 0.72, size.x * 0.51)
	var center := size * Vector2(0.72, 0.47)
	if size.y > size.x:
		var top := logo.get_global_rect().end.y
		var bottom: float = $MainLayout/Stats.get_global_rect().position.y
		span = minf(size.x * 0.82, maxf(1, bottom - top - 8))
		center = Vector2(size.x * 0.5, (top + bottom) * 0.5)
	stage.size = Vector2.ONE * span
	stage.position = center - stage.size * 0.5
