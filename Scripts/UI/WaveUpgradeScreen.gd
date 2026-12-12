extends Control
## A escolha, a compra e a troca de onda são ações distintas. O rodapé
## permanece visível durante a rolagem das opções e do inventário.

const HEAL_COST := 12
const REROLL_COST := 10
enum Shop { NONE, HEAL, REROLL }

@onready var title_lbl: Label = $Margin/RootVBox/TitleLbl
@onready var subtitle_lbl: Label = $Margin/RootVBox/SubtitleLbl
@onready var stats_lbl: Label = $Margin/RootVBox/StatsPanel/Row/StatsLbl
@onready var btn_powers: Button = $Margin/RootVBox/StatsPanel/Row/BtnPowers
@onready var picker: UpgradePicker = $Margin/RootVBox/Picker
@onready var powers: PowerList = $Margin/RootVBox/Powers
@onready var footer: BoxContainer = $Margin/RootVBox/Footer
@onready var btn_heal: Button = $Margin/RootVBox/Footer/Shop/BtnHeal
@onready var btn_reroll: Button = $Margin/RootVBox/Footer/Shop/BtnReroll
@onready var btn_next: Button = $Margin/RootVBox/Footer/BtnNext

var _picks_remaining := 1
var _purchase := Shop.NONE
var _last_reward := ""
var _ready_at := 0


func _ready() -> void:
	get_tree().paused = false
	_picks_remaining += RunState.pending_level_ups
	RunState.pending_level_ups = 0
	UITheme.attach_animated_bg(self)
	UITheme.strong(title_lbl)
	$Margin/RootVBox/StatsPanel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, Color("#2F425B"), 1, 12))
	UITheme.style_button(btn_powers)
	UITheme.style_button(btn_heal)
	UITheme.style_button(btn_reroll)
	UITheme.style_primary(btn_next)
	picker.selected.connect(func(_choice: Dictionary):
		_purchase = Shop.NONE
		_refresh()
		if not SaveManager.should_show_touch_controls():
			btn_next.grab_focus()
	)
	btn_powers.pressed.connect(_toggle_powers)
	btn_heal.pressed.connect(_preview_purchase.bind(Shop.HEAL))
	btn_reroll.pressed.connect(_preview_purchase.bind(Shop.REROLL))
	btn_next.pressed.connect(_confirm)
	get_viewport().size_changed.connect(_resize)
	_resize()
	picker.offer(UpgradeGenerator.generate_choices(3, true))
	_refresh()


func _resize() -> void:
	var vp := get_viewport_rect().size
	var vertical := vp.y > vp.x
	var compact := vp.y <= 660
	var side := maxi(20, int((vp.x - 1220) / 2))
	$Margin.add_theme_constant_override("margin_left", side)
	$Margin.add_theme_constant_override("margin_right", side)
	$Margin/RootVBox.add_theme_constant_override("separation", 10 if compact else 15)
	title_lbl.add_theme_font_size_override("font_size", 39 if vertical else 30)
	subtitle_lbl.add_theme_font_size_override("font_size", 23 if vertical else 19)
	stats_lbl.add_theme_font_size_override("font_size", 23 if vertical else 18)
	footer.vertical = vertical
	for btn in [btn_heal, btn_reroll, btn_powers]:
		btn.custom_minimum_size = Vector2(200, 86) if vertical else Vector2(208, 66 if compact else 54)
		btn.add_theme_font_size_override("font_size", 23 if vertical else 17)
	btn_next.custom_minimum_size = Vector2(0, 102) if vertical else Vector2(400, 66 if compact else 54)
	btn_next.add_theme_font_size_override("font_size", 26 if vertical else 19)
	_refresh_stats()


func _refresh_stats() -> void:
	var status := "Nv. %d    Vida %d/%d    %d moedas" % [
		RunState.level, ceili(RunState.hp), roundi(RunState.max_hp), RunState.run_coins
	]
	var attributes := "Dano x%s    Velocidade %d" % [
		("%.2f" % RunState.damage_mult).replace(".", ","), roundi(RunState.move_speed)
	]
	stats_lbl.text = status + ("\n" if footer.vertical else "    ") + attributes


func _refresh() -> void:
	var finished := _picks_remaining == 0
	var boss := RunState.wave % 5 == 0
	title_lbl.text = "Meus poderes" if powers.visible else "Escolha uma evolução"
	var wave_info := "Chefe na onda %d" % RunState.wave if boss else "Onda %d concluída" % maxi(1, RunState.wave - 1)
	var remaining := "1 escolha" if _picks_remaining == 1 else "%d escolhas" % _picks_remaining
	subtitle_lbl.text = "%s   •   %s" % [wave_info, remaining]
	if finished:
		title_lbl.text = "Evolução aplicada"
		subtitle_lbl.text = "%s   •   %s" % [_last_reward, wave_info]
	subtitle_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD if boss else UITheme.BORDER_CYAN)
	_refresh_stats()
	btn_powers.visible = not finished
	btn_powers.text = "Ver cartas" if powers.visible else "Meus poderes"
	footer.visible = not powers.visible or finished
	btn_heal.text = "Cancelar cura" if _purchase == Shop.HEAL else "Curar 35%%  •  %d moedas" % HEAL_COST
	btn_heal.disabled = RunState.run_coins < HEAL_COST or RunState.hp >= RunState.max_hp
	btn_reroll.visible = not finished
	btn_reroll.text = "Cancelar sorteio" if _purchase == Shop.REROLL else "Sortear  •  %d moedas" % REROLL_COST
	btn_reroll.disabled = finished or RunState.run_coins < REROLL_COST or not UpgradeGenerator.can_reroll(picker.choices)
	btn_next.disabled = false
	if _purchase == Shop.HEAL:
		btn_next.text = "Curar por %d moedas" % HEAL_COST
	elif _purchase == Shop.REROLL:
		btn_next.text = "Sortear por %d moedas" % REROLL_COST
	elif finished:
		btn_next.text = "Iniciar onda %d" % RunState.wave
	elif not picker.current.is_empty():
		btn_next.text = "Aplicar %s" % picker.current.title
	else:
		btn_next.text = "Selecione uma carta"
		btn_next.disabled = true


func _toggle_powers() -> void:
	_purchase = Shop.NONE
	powers.visible = not powers.visible
	picker.visible = not powers.visible
	_refresh()
	if picker.visible:
		picker.focus_choice()


func _preview_purchase(action: Shop) -> void:
	_purchase = Shop.NONE if _purchase == action else action
	_refresh()
	if _purchase != Shop.NONE and not SaveManager.should_show_touch_controls():
		btn_next.grab_focus()


func _confirm() -> void:
	if btn_next.disabled or not footer.visible:
		return
	if _purchase == Shop.HEAL and not btn_heal.disabled:
		RunState.run_coins -= HEAL_COST
		RunState.heal(RunState.max_hp * 0.35)
		AudioManager.play_sfx("heal", 0.05, 0.0)
		if _picks_remaining > 0:
			picker.clear_selection()
			# Revalida somente a cura, preservando todas as outras cartas.
			for i in picker.choices.size():
				if picker.choices[i].kind == "heal_only":
					var options := picker.choices.duplicate()
					options[i] = UpgradeGenerator.generate_choices(1, true, options)[0]
					picker.offer(options)
					break
	elif _purchase == Shop.REROLL and not btn_reroll.disabled:
		RunState.run_coins -= REROLL_COST
		picker.offer(UpgradeGenerator.generate_choices(3, true, picker.choices))
	elif _picks_remaining > 0 and not picker.current.is_empty():
		RunState.apply_upgrade(picker.current)
		AudioManager.play_sfx("level_up", 0.04, -2.0)
		_picks_remaining -= 1
		_last_reward = picker.current.title
		powers.populate()
		if _picks_remaining > 0:
			picker.offer(UpgradeGenerator.generate_choices(3, true))
		else:
			picker.hide()
			powers.show()
	elif _picks_remaining == 0:
		if Time.get_ticks_msec() >= _ready_at:
			btn_next.disabled = true
			get_tree().change_scene_to_file.call_deferred("res://Scenes/Gameplay/BattleArena.tscn")
		return
	_purchase = Shop.NONE
	_ready_at = Time.get_ticks_msec() + 350
	_refresh()
	if btn_next.disabled:
		picker.focus_choice()
