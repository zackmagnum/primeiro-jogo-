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
		banner_lbl.text = "VITÓRIA! VOCÊ SALVOU A ACADEMIA!"
		banner_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
		btn_endless.visible = true
	else:
		banner_lbl.text = "GAME OVER — DERROTA NA ONDA %d" % RunState.wave
		banner_lbl.add_theme_color_override("font_color", Color("#FF5252"))
		btn_endless.visible = false

	var hero_name := str(GameData.HEROES[RunState.hero_id]["name"])
	var diff_name := str(GameData.DIFFICULTIES[RunState.difficulty_id]["name"])
	var waves_survived := RunState.max_waves if RunState.victory else maxi(0, RunState.wave - 1)

	stats_lbl.text = (
		"Herói: %s   |   Dificuldade: %s\n" % [hero_name, diff_name]
		+ "Ondas Sobrevividas: %d\n" % waves_survived
		+ "Inimigos Derrotados: %d   (Chefes: %d)\n" % [RunState.kills, RunState.bosses_killed]
		+ "Nível Alcançado: %d   |   XP Total Ganho: %d\n" % [RunState.level, RunState.total_xp_gained]
		+ "Moedas Anime Ganhas: +%d   (Saldo Total: %d)" % [RunState.run_coins, SaveManager.get_coins()]
	)

	if RunState.new_unlocks.is_empty():
		unlocks_lbl.text = "Progresso salvo offline automaticamente!"
		unlocks_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	else:
		unlocks_lbl.text = "NOVOS DESBLOQUEIOS:\n• " + "\n• ".join(PackedStringArray(RunState.new_unlocks))
		unlocks_lbl.add_theme_color_override("font_color", Color("#69F0AE"))

	UITheme.style_button(btn_retry, UITheme.BORDER_GOLD, Color("#512DA8"))
	UITheme.style_button(btn_endless, UITheme.BORDER_CYAN)
	UITheme.style_button(btn_menu, UITheme.BORDER_PINK)

	btn_retry.pressed.connect(func():
		RunState.start_new_run()
		get_tree().change_scene_to_file("res://Scenes/Gameplay/BattleArena.tscn")
	)
	btn_endless.pressed.connect(func():
		RunState.endless_mode = true
		RunState.wave += 1
		get_tree().change_scene_to_file("res://Scenes/Gameplay/BattleArena.tscn")
	)
	btn_menu.pressed.connect(func():
		get_tree().change_scene_to_file("res://Scenes/UI/TitleScreen.tscn")
	)
	btn_retry.grab_focus()
