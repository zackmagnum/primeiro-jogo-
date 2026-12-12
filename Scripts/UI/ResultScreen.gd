extends Control
## Tela de Game Over / Vitória: exibe estatísticas completas da run,
## desbloqueios conquistados e botões de Jogar Novamente / Menu Principal.

@onready var banner_lbl: Label = $Margin/RootVBox/BannerLbl
@onready var stats_panel: PanelContainer = $Margin/RootVBox/StatsPanel
@onready var stats_lbl: Label = $Margin/RootVBox/StatsPanel/VBox/StatsLbl
@onready var unlocks_lbl: Label = $Margin/RootVBox/StatsPanel/VBox/UnlocksLbl
@onready var btn_retry: Button = $Margin/RootVBox/Buttons/BtnRetry
@onready var btn_endless: Button = $Margin/RootVBox/Buttons/BtnEndless
@onready var btn_menu: Button = $Margin/RootVBox/Buttons/BtnMenu


func _ready() -> void:
	get_tree().paused = false
	UITheme.attach_animated_bg(self)
	stats_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_GOLD if RunState.victory else UITheme.BORDER_PINK, 3, 16))

	if RunState.victory:
		AudioManager.play_sfx("victory", 0.0, 0.0)
		banner_lbl.text = "Vitória! Você salvou a academia"
		banner_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
		btn_endless.visible = true
	else:
		banner_lbl.text = "Fim de jogo na onda %d" % RunState.wave
		banner_lbl.add_theme_color_override("font_color", Color("#FF5252"))
		btn_endless.visible = false

	var hero_name := str(GameData.HEROES[RunState.hero_id]["name"])
	var diff_name := str(GameData.DIFFICULTIES[RunState.difficulty_id]["name"])
	var waves_survived := RunState.max_waves if RunState.victory else maxi(0, RunState.wave - 1)

	stats_lbl.text = (
		"%s   •   %s\n" % [hero_name, diff_name]
		+ "%d ondas concluídas\n" % waves_survived
		+ "%d inimigos derrotados   •   %d chefes\n" % [RunState.kills, RunState.bosses_killed]
		+ "Nível %d   •   %d XP\n" % [RunState.level, RunState.total_xp_gained]
		+ "+%d moedas   •   Saldo de %d moedas" % [RunState.run_coins, SaveManager.get_coins()]
	)

	if RunState.new_unlocks.is_empty():
		unlocks_lbl.text = "Progresso salvo neste dispositivo."
		unlocks_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	else:
		unlocks_lbl.text = "Novos desbloqueios\n• " + "\n• ".join(PackedStringArray(RunState.new_unlocks))
		unlocks_lbl.add_theme_color_override("font_color", Color("#69F0AE"))

	UITheme.style_primary(btn_retry)
	UITheme.style_button(btn_endless, UITheme.BORDER_CYAN)
	UITheme.style_button(btn_menu)

	btn_retry.pressed.connect(func():
		RunState.start_new_run()
		get_tree().change_scene_to_file.call_deferred("res://Scenes/Gameplay/BattleArena.tscn")
	)
	btn_endless.pressed.connect(func():
		RunState.endless_mode = true
		RunState.wave += 1
		get_tree().change_scene_to_file.call_deferred("res://Scenes/Gameplay/BattleArena.tscn")
	)
	btn_menu.pressed.connect(func():
		get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/TitleScreen.tscn")
	)
	$Margin.add_theme_constant_override("margin_bottom", 38)
	UITheme.strong(banner_lbl)
	resized.connect(_layout)
	_layout()
	btn_retry.grab_focus()


func _layout() -> void:
	var tall := size.y > size.x
	var compact := size.y < 700
	var side := maxi(22, roundi((size.x - 980) / 2.0))
	$Margin.add_theme_constant_override("margin_left", side)
	$Margin.add_theme_constant_override("margin_right", side)
	$Margin/RootVBox.add_theme_constant_override("separation", 12 if compact else 22)
	banner_lbl.add_theme_font_size_override("font_size", 40 if tall else 30)
	stats_lbl.add_theme_font_size_override("font_size", 24 if tall else 17)
	unlocks_lbl.add_theme_font_size_override("font_size", 22 if tall else 15)
	for button in [btn_retry, btn_endless, btn_menu]:
		button.custom_minimum_size = Vector2(480, 94) if tall else Vector2(238, 58)
		button.add_theme_font_size_override("font_size", 25 if tall else 18)
