extends Control
## Tela Entre Ondas (Upgrade): apresenta build atual com ícones e níveis,
## cartas visuais de evolução (ícone + estrelas + descrição) e ações rápidas.

@onready var title_lbl: Label = $Margin/RootVBox/TitleLbl
@onready var subtitle_lbl: Label = $Margin/RootVBox/SubtitleLbl
@onready var stats_lbl: Label = $Margin/RootVBox/StatsPanel/VBox/StatsLbl
@onready var build_row: Container = $Margin/RootVBox/StatsPanel/VBox/BuildScroll/BuildRow
@onready var cards_box: Container = $Margin/RootVBox/CardsScroll/CardsRow
@onready var btn_heal: Button = $Margin/RootVBox/ActionsRow/BtnHeal
@onready var btn_reroll: Button = $Margin/RootVBox/ActionsRow/BtnReroll
@onready var btn_next: Button = $Margin/RootVBox/Footer/BtnNext

var _picks_remaining: int = 1
var _card_buttons: Array[Button] = []


func _ready() -> void:
	get_tree().paused = false
	_picks_remaining = 1 + RunState.pending_level_ups
	RunState.pending_level_ups = 0
	UITheme.attach_animated_bg(self)
	$Margin/RootVBox/StatsPanel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_CYAN, 2, 12))

	title_lbl.text = "ONDA %d CONCLUÍDA!" % (RunState.wave - 1)
	if RunState.wave % 5 == 0:
		subtitle_lbl.text = "ATENÇÃO: A Onda %d traz um CHEFE! Escolhas disponíveis: %d" % [RunState.wave, _picks_remaining]
		subtitle_lbl.add_theme_color_override("font_color", Color("#FF5252"))
	else:
		subtitle_lbl.text = "Prepare-se para a Onda %d — Escolhas disponíveis: %d" % [RunState.wave, _picks_remaining]
		subtitle_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)

	UITheme.style_button(btn_heal, Color("#69F0AE"))
	UITheme.style_button(btn_reroll, UITheme.BORDER_CYAN)
	UITheme.style_button(btn_next, UITheme.BORDER_GOLD, Color("#4E2696"))

	btn_heal.pressed.connect(_on_buy_heal)
	btn_reroll.pressed.connect(_on_reroll)
	btn_next.pressed.connect(_on_next_wave)

	_refresh_stats()
	_populate_cards()


func _refresh_stats() -> void:
	stats_lbl.text = "Nível %d   |   Vida: %d / %d   |   Dano: x%.2f   |   Velocidade: %d   |   Moedas da Run: %d" % [
		RunState.level, int(ceilf(RunState.hp)), int(roundf(RunState.max_hp)),
		RunState.damage_mult, int(roundf(RunState.move_speed)), RunState.run_coins
	]
	btn_heal.text = "Curar +35% HP (12 moedas)"
	btn_heal.disabled = (RunState.run_coins < 12 or RunState.hp >= RunState.max_hp)
	btn_reroll.text = "Novas opções (10 moedas)"
	btn_reroll.disabled = (_picks_remaining <= 0 or RunState.run_coins < 10)
	btn_next.disabled = _picks_remaining > 0
	btn_next.text = "Escolha %d evolução(ões)" % _picks_remaining if _picks_remaining > 0 else "Iniciar Onda %d" % RunState.wave
	_refresh_build_strip()


func _refresh_build_strip() -> void:
	for c in build_row.get_children():
		c.queue_free()

	for sid in RunState.active_skills.keys():
		var sk: Dictionary = GameData.SKILLS.get(sid, {})
		var lv := int(RunState.active_skills[sid])
		_add_build_chip(str(sk.get("name", sid)), lv, Color(sk.get("color", UITheme.BORDER_CYAN)), sid)
	for pid in RunState.passive_powers.keys():
		var pk: Dictionary = GameData.SKILLS.get(pid, {})
		var lv_p := int(RunState.passive_powers[pid])
		_add_build_chip(str(pk.get("name", pid)), lv_p, Color(pk.get("color", UITheme.BORDER_PINK)), pid)


func _add_build_chip(pname: String, lv: int, col: Color, skill_id: String) -> void:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#15102A"), col.darkened(0.15), 1, 8))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	chip.add_child(hb)

	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(20, 20)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = UITheme.get_upgrade_icon({"id": skill_id, "kind": "upgrade_skill"})
	hb.add_child(icon)

	var lbl := Label.new()
	lbl.text = "%s Nv.%d%s" % [pname, lv, " (MAX)" if lv >= 5 else ""]
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD if lv >= 5 else UITheme.TEXT_LIGHT)
	hb.add_child(lbl)
	build_row.add_child(chip)


func _populate_cards() -> void:
	for c in cards_box.get_children():
		cards_box.remove_child(c)
		c.queue_free()
	_card_buttons.clear()

	var choices := UpgradeGenerator.generate_choices(3, true)
	for choice in choices:
		var cid: String = str(choice.get("id", ""))
		var cur_lv := int(RunState.active_skills.get(cid, RunState.passive_powers.get(cid, 0)))
		var built: Dictionary = UITheme.build_upgrade_card(choice, cur_lv, false, func(): pass)
		var panel: PanelContainer = built["panel"]
		var btn: Button = built["button"]
		btn.text = "ADQUIRIDO" if _picks_remaining <= 0 else "Escolher Evolução"
		btn.disabled = _picks_remaining <= 0
		btn.pressed.connect(func():
			if _picks_remaining <= 0:
				return
			_picks_remaining -= 1
			AudioManager.play_sfx("level_up", 0.04, -2.0)
			RunState.apply_upgrade(choice)
			_refresh_stats()
			if _picks_remaining > 0:
				subtitle_lbl.text = "Você ainda tem %d escolha(s) bônus de Level Up!" % _picks_remaining
				_populate_cards()
			else:
				subtitle_lbl.text = "Evolução aplicada! Clique abaixo para iniciar a Onda %d." % RunState.wave
				for b in _card_buttons:
					b.disabled = true
				btn.text = "ESCOLHIDO ✔"
				btn_next.grab_focus()
		)
		_card_buttons.append(btn)
		cards_box.add_child(panel)


func _on_buy_heal() -> void:
	if RunState.run_coins < 12 or RunState.hp >= RunState.max_hp:
		return
	RunState.run_coins -= 12
	RunState.heal(RunState.max_hp * 0.35)
	AudioManager.play_sfx("heal", 0.05, 0.0)
	_refresh_stats()


func _on_reroll() -> void:
	if _picks_remaining <= 0 or RunState.run_coins < 10:
		return
	RunState.run_coins -= 10
	_populate_cards()
	_refresh_stats()


func _on_next_wave() -> void:
	if _picks_remaining > 0:
		return
	get_tree().change_scene_to_file("res://Scenes/Gameplay/BattleArena.tscn")
