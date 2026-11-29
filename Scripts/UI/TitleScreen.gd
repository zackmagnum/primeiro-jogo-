extends Control
## Tela de Título / Menu Principal com logo, animação sutil de fundo,
## vitrine do herói selecionado e botões obrigatórios.

@onready var logo_rect: TextureRect = $MainLayout/LogoBox/Logo
@onready var hero_preview: AnimatedSprite2D = $ShowcaseAnchor/HeroShowcase
@onready var stats_label: Label = $MainLayout/StatsBadge/StatsLabel

@onready var btn_play: Button = $MainLayout/MenuButtons/BtnPlay
@onready var btn_chars: Button = $MainLayout/MenuButtons/BtnChars
@onready var btn_skins: Button = $MainLayout/MenuButtons/BtnSkins
@onready var btn_options: Button = $MainLayout/MenuButtons/BtnOptions
@onready var btn_credits: Button = $MainLayout/MenuButtons/BtnCredits
@onready var btn_quit: Button = $MainLayout/MenuButtons/BtnQuit


func _ready() -> void:
	get_tree().paused = false
	AudioManager.play_music("menu")
	UITheme.attach_animated_bg(self)

	$MainLayout/StatsBadge.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_GOLD, 2, 10))
	stats_label.text = "Moedas Anime: %d   |   Melhor Onda: %d   |   Heróis: %d / %d" % [
		SaveManager.get_coins(),
		int(SaveManager.data.get("best_wave", 0)),
		SaveManager.data.get("unlocked_heroes", []).size(),
		GameData.HERO_ORDER.size(),
	]

	_animate_logo()
	_setup_showcase()
	get_viewport().size_changed.connect(_update_responsive_title)
	_update_responsive_title()

	UITheme.style_button(btn_play, UITheme.BORDER_GOLD, Color("#512DA8"))
	UITheme.style_button(btn_chars, UITheme.BORDER_CYAN)
	UITheme.style_button(btn_skins, UITheme.BORDER_PINK)
	UITheme.style_button(btn_options, UITheme.BORDER_CYAN)
	UITheme.style_button(btn_credits, UITheme.BORDER_CYAN)
	UITheme.style_button(btn_quit, Color("#FF5252"), Color("#3E1A2B"))

	btn_play.pressed.connect(func():
		RunState.set_meta("flow_mode", "play")
		get_tree().change_scene_to_file("res://Scenes/UI/CharacterSelect.tscn")
	)
	btn_chars.pressed.connect(func():
		RunState.set_meta("flow_mode", "browse")
		get_tree().change_scene_to_file("res://Scenes/UI/CharacterSelect.tscn")
	)
	btn_skins.pressed.connect(func():
		RunState.set_meta("skin_return", "res://Scenes/UI/TitleScreen.tscn")
		get_tree().change_scene_to_file("res://Scenes/UI/SkinSelect.tscn")
	)
	btn_options.pressed.connect(func():
		get_tree().change_scene_to_file("res://Scenes/UI/OptionsScreen.tscn")
	)
	btn_credits.pressed.connect(func():
		get_tree().change_scene_to_file("res://Scenes/UI/CreditsScreen.tscn")
	)
	btn_quit.visible = not OS.has_feature("web")
	btn_quit.pressed.connect(func():
		get_tree().quit()
	)
	btn_play.grab_focus()


func _animate_logo() -> void:
	logo_rect.modulate.a = 0.65
	var intro := create_tween().set_parallel()
	intro.tween_property(logo_rect, "modulate:a", 1.0, 0.32).set_trans(Tween.TRANS_SINE)
	intro.tween_property(logo_rect.material, "shader_parameter/sweep", 1.0, 0.6)
	intro.chain().tween_callback(func(): logo_rect.material = null)


func _setup_showcase() -> void:
	var hid := str(SaveManager.data.get("selected_hero", "blaze_kun"))
	var skin := GameData.get_skin_data(hid, SaveManager.get_equipped_skin(hid))
	var spr_path := str(skin["sprite"])
	var fsize := SpriteFactory.get_detected_frame_size(spr_path, 32, 4)
	hero_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hero_preview.sprite_frames = SpriteFactory.get_character_frames(spr_path, fsize)
	var sc := 5.5 * (32.0 / float(fsize)) * 1.06
	hero_preview.scale = Vector2(sc, sc)
	hero_preview.play("idle")

	# Flutuação sutil do personagem
	var tw := create_tween().set_loops()
	tw.tween_property(hero_preview, "position:y", -10.0, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(hero_preview, "position:y", 6.0, 1.4).set_trans(Tween.TRANS_SINE)


func _update_responsive_title() -> void:
	var vp := get_viewport_rect().size
	var mobile := SaveManager.is_mobile_platform() or SaveManager.should_show_touch_controls()
	var short := vp.y < 700.0 and vp.x > vp.y
	var menu: GridContainer = $MainLayout/MenuButtons
	menu.columns = 2 if short else 1
	var button_width := minf(320.0, (vp.x - 70.0) / 2.0 if short else vp.x - 64.0)
	for child in menu.get_children():
		if child is Button:
			child.custom_minimum_size = Vector2(button_width, 72.0 if mobile else 44.0)
	$MainLayout.add_theme_constant_override("separation", 8 if short else 14)
	$ShowcaseAnchor.visible = not short and not mobile and vp.x >= 960.0 and vp.x >= vp.y
	logo_rect.custom_minimum_size = Vector2(minf(540.0, vp.x - 48.0), 104.0 if short else (130.0 if vp.x < 700.0 else 168.0))
