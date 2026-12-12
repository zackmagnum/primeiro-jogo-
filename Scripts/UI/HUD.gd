extends CanvasLayer
## HUD de combate: Vida, Nível/XP, Onda atual, Ícones de poderes com cooldown,
## Moedas da run, Barra do Chefe, Modal de Level Up e Menu de Pausa.

@onready var hp_bar: ProgressBar = $TopLeft/VBox/HPRow/HPBar
@onready var hp_label: Label = $TopLeft/VBox/HPRow/HPBar/HPLabel
@onready var level_label: Label = $TopLeft/VBox/XPRow/LevelBadge
@onready var xp_bar: ProgressBar = $TopLeft/VBox/XPRow/XPBar
@onready var hero_portrait: TextureRect = $TopLeft/VBox/Header/Portrait
@onready var hero_name_lbl: Label = $TopLeft/VBox/Header/HeroName

@onready var wave_label: Label = $TopCenter/WavePanel/VBox/WaveLabel
@onready var enemies_label: Label = $TopCenter/WavePanel/VBox/EnemiesLabel
@onready var coins_label: Label = $TopRight/CoinsPanel/CoinsLabel
@onready var pause_btn: Button = $TopRight/PauseButton

@onready var boss_box: PanelContainer = $BossContainer
@onready var boss_name_lbl: Label = $BossContainer/VBox/BossName
@onready var boss_hp_bar: ProgressBar = $BossContainer/VBox/BossHPBar

@onready var skill_bar: HBoxContainer = $BottomCenter/SkillBar
@onready var touch_controls: Control = $TouchControls
@onready var banner_lbl: Label = $BannerLabel

@onready var level_modal: PanelContainer = $LevelUpModal
@onready var level_title: Label = $LevelUpModal/VBox/Title
@onready var level_cards_box: Container = $LevelUpModal/VBox/Scroll/Cards

@onready var pause_modal: PanelContainer = $PauseModal
@onready var resume_btn: Button = $PauseModal/VBox/ResumeBtn
@onready var menu_btn: Button = $PauseModal/VBox/MenuBtn

var _arena: Node3D
var _player: Node3D
var _minimap: Minimap = null
var _damage_flash: ColorRect = null
var _spawner: WaveSpawner
var _skill_widgets: Array[Dictionary] = []
var _combo_panel: PanelContainer = null
var _combo_lbl: Label = null

# Cache para evitar alocação de strings e redraws desnecessários a cada frame
var _last_hp_int: int = -1
var _last_max_hp_int: int = -1
var _last_level: int = -1
var _last_wave: int = -1
var _last_enemies: int = -1
var _last_coins: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	boss_box.visible = false
	level_modal.visible = false
	pause_modal.visible = false
	banner_lbl.visible = false

	UITheme.style_button(pause_btn, UITheme.BORDER_PINK)
	UITheme.style_button(resume_btn, UITheme.BORDER_CYAN)
	UITheme.style_button(menu_btn, UITheme.BORDER_PINK)
	pause_btn.pressed.connect(_toggle_pause)
	resume_btn.pressed.connect(_toggle_pause)
	menu_btn.pressed.connect(_quit_to_menu)

	SaveManager.touch_mode_changed.connect(_sync_touch_visibility)
	get_viewport().size_changed.connect(_update_responsive_hud)
	_build_combo_widget()
	_build_minimap()
	_build_damage_flash()
	_style_bars()
	_sync_touch_visibility(SaveManager.should_show_touch_controls())
	_update_responsive_hud()


func _build_combo_widget() -> void:
	_combo_panel = PanelContainer.new()
	_combo_panel.visible = false
	_combo_panel.anchor_left = 1.0
	_combo_panel.anchor_right = 1.0
	_combo_panel.offset_left = -210.0
	_combo_panel.offset_right = -18.0
	_combo_panel.offset_top = 74.0
	_combo_panel.offset_bottom = 114.0
	_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#121B32F2"), UITheme.BORDER_GOLD, 2, 10))
	add_child(_combo_panel)

	_combo_lbl = Label.new()
	_combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_combo_lbl.add_theme_font_size_override("font_size", 16)
	_combo_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	_combo_panel.add_child(_combo_lbl)


func _build_minimap() -> void:
	_minimap = Minimap.new()
	_minimap.anchor_left = 1.0
	_minimap.anchor_right = 1.0
	_minimap.offset_left = -194.0
	_minimap.offset_right = -18.0
	_minimap.offset_top = 122.0
	_minimap.offset_bottom = 245.0
	add_child(_minimap)
	move_child(_minimap, 0)


func _build_damage_flash() -> void:
	_damage_flash = ColorRect.new()
	_damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_flash.color = Color(1.0, 0.05, 0.1, 0.0)
	add_child(_damage_flash)
	move_child(_damage_flash, 0)


## Pisca a tela em vermelho quando o herói leva dano.
func flash_damage() -> void:
	if _damage_flash == null:
		return
	_damage_flash.color.a = 0.22
	var tw := create_tween()
	tw.tween_property(_damage_flash, "color:a", 0.0, 0.35)


func update_combo(count: int) -> void:
	if _combo_panel == null or _combo_lbl == null:
		return
	if count < 2:
		_combo_panel.visible = false
		return
	_combo_panel.visible = true
	_combo_lbl.text = "COMBO %dx!" % count
	var col := UITheme.BORDER_CYAN
	if count >= 40:
		col = Color("#FF4081")
	elif count >= 20:
		col = UITheme.BORDER_GOLD
	elif count >= 10:
		col = Color("#69F0AE")
	_combo_lbl.add_theme_color_override("font_color", col)
	_combo_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#121B32F2"), col, 2, 10))


func _sync_touch_visibility(enabled: bool) -> void:
	var modal_open := level_modal.visible or pause_modal.visible
	pause_btn.disabled = level_modal.visible
	touch_controls.visible = enabled and not modal_open
	$BottomCenter.visible = not enabled
	if not touch_controls.visible:
		touch_controls.reset_state()
	_update_responsive_hud()


func _update_responsive_hud() -> void:
	var vp := get_viewport().get_visible_rect().size
	var narrow := vp.x < 900.0
	var touch := SaveManager.should_show_touch_controls()
	var top_right: HBoxContainer = $TopRight
	var coin_panel: PanelContainer = $TopRight/CoinsPanel
	var wave_panel: PanelContainer = $TopCenter/WavePanel
	$TopLeft.offset_right = 272.0 if narrow else 316.0
	hp_bar.custom_minimum_size.x = 165.0 if narrow else 200.0
	xp_bar.custom_minimum_size.x = 125.0 if narrow else 160.0
	hero_name_lbl.add_theme_font_size_override("font_size", 13 if narrow else 15)
	pause_btn.custom_minimum_size = Vector2(96, 58) if touch else Vector2(84, 42)
	coin_panel.custom_minimum_size = Vector2(138, 58) if touch else Vector2(138, 42)
	top_right.offset_left = -270.0 if touch else -255.0
	top_right.offset_bottom = 70.0 if touch else 58.0
	$TopCenter.offset_top = 126.0 if narrow else 12.0
	$TopCenter.offset_bottom = 192.0 if narrow else 78.0
	wave_panel.custom_minimum_size = Vector2(196, 56)
	$BossContainer.offset_top = 200.0 if narrow else 84.0
	$BossContainer.offset_bottom = 254.0 if narrow else 138.0
	$BossContainer.offset_left = -190.0 if narrow else -220.0
	$BossContainer.offset_right = 190.0 if narrow else 220.0
	boss_hp_bar.custom_minimum_size.x = 300.0 if narrow else 360.0
	var margin := 18.0 if narrow or touch else 72.0
	level_modal.offset_left = margin
	level_modal.offset_right = -margin
	level_modal.offset_top = 18.0 if touch else 74.0
	level_modal.offset_bottom = -18.0 if touch else -74.0
	resume_btn.custom_minimum_size.y = 58.0 if touch else 44.0
	menu_btn.custom_minimum_size.y = 58.0 if touch else 44.0
	banner_lbl.offset_left = -minf(340.0, vp.x * 0.46)
	banner_lbl.offset_right = minf(340.0, vp.x * 0.46)
	banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_lbl.add_theme_font_size_override("font_size", 24 if narrow else 32)


func _style_bars() -> void:
	var track_bg := StyleBoxFlat.new()
	track_bg.bg_color = Color("#0A1020")
	track_bg.set_corner_radius_all(6)

	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color("#F43F5E")
	hp_fill.set_corner_radius_all(6)
	hp_bar.add_theme_stylebox_override("background", track_bg)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)

	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color("#38BDF8")
	xp_fill.set_corner_radius_all(5)
	xp_bar.add_theme_stylebox_override("background", track_bg)
	xp_bar.add_theme_stylebox_override("fill", xp_fill)

	var boss_fill := StyleBoxFlat.new()
	boss_fill.bg_color = Color("#C026D3")
	boss_fill.set_corner_radius_all(6)
	boss_hp_bar.add_theme_stylebox_override("background", track_bg)
	boss_hp_bar.add_theme_stylebox_override("fill", boss_fill)

	$TopLeft.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_CYAN, 2, 12))
	$BossContainer.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1F0D28F5"), Color("#F43F5E"), 2, 12))
	$TopCenter/WavePanel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_GOLD, 2, 12))
	$TopRight/CoinsPanel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_GOLD, 2, 12))
	level_modal.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#0E1529FA"), UITheme.BORDER_GOLD, 3, 16))
	pause_modal.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#0E1529FA"), UITheme.BORDER_CYAN, 3, 16))


func bind_arena(arena_ref: Node3D, player_ref: Node3D, spawner_ref: WaveSpawner) -> void:
	_arena = arena_ref
	_player = player_ref
	_spawner = spawner_ref

	var hero: Dictionary = GameData.HEROES[RunState.hero_id]
	var skin := GameData.get_skin_data(RunState.hero_id, RunState.skin_id)
	hero_portrait.texture = Portraits.get_portrait(RunState.hero_id, RunState.skin_id)
	hero_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if _minimap != null:
		_minimap.arena = _arena
	hero_name_lbl.text = "%s (%s)" % [hero["name"], GameData.DIFFICULTIES[RunState.difficulty_id]["name"]]
	if is_instance_valid(_player):
		_player.touch_controls = touch_controls
	_build_skill_slots()


func _build_skill_slots() -> void:
	for c in skill_bar.get_children():
		c.queue_free()
	_skill_widgets.clear()

	var hero: Dictionary = GameData.HEROES[RunState.hero_id]
	# Slot 0: Ataque básico
	_add_skill_slot("LMB / Esp", str(hero["basic_name"]), "", Color(hero["color"]), true)
	var keys := ["1 / Q", "2 / E", "3 / R"]
	var hero_skills: Array = hero["skills"]
	for i in hero_skills.size():
		var sid := str(hero_skills[i])
		var sk: Dictionary = GameData.SKILLS[sid]
		_add_skill_slot(keys[i], sk["name"], sid, sk["color"], false)
	_add_skill_slot("Shift / RMB", "Esquiva", "__dodge", Color("#B3E5FC"), false)


func _add_skill_slot(key_txt: String, title_txt: String, skill_id: String, col: Color, is_basic: bool) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(126, 68)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1D1638EC"), col, 2, 10))
	skill_bar.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var top_lbl := Label.new()
	top_lbl.text = "[%s]" % key_txt
	top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_lbl.add_theme_font_size_override("font_size", 11)
	top_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	vbox.add_child(top_lbl)

	var name_lbl := Label.new()
	name_lbl.text = title_txt
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(name_lbl)

	var status_lbl := Label.new()
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(status_lbl)

	_skill_widgets.append({
		"panel": panel,
		"status": status_lbl,
		"skill_id": skill_id,
		"is_basic": is_basic,
		"color": col,
	})


func bind_boss(boss_node: Node3D, boss_data: Dictionary) -> void:
	boss_box.visible = true
	boss_name_lbl.text = "CHEFE: " + str(boss_data["name"])
	boss_hp_bar.max_value = boss_node.max_hp
	boss_hp_bar.value = boss_node.hp
	boss_node.hp_changed.connect(func(cur: float, max_v: float):
		boss_hp_bar.max_value = max_v
		boss_hp_bar.value = cur
	)
	boss_node.tree_exited.connect(func():
		if is_instance_valid(boss_box):
			boss_box.visible = false
	)


func show_wave_banner(wave_num: int, is_boss: bool) -> void:
	banner_lbl.visible = true
	banner_lbl.modulate = Color.WHITE
	if is_boss:
		banner_lbl.text = "ONDA %d — CHEFE APROXIMANDO-SE!" % wave_num
		banner_lbl.add_theme_color_override("font_color", Color("#FF5252"))
	else:
		banner_lbl.text = "ONDA %d" % wave_num
		banner_lbl.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(banner_lbl, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): banner_lbl.visible = false)


func show_wave_clear_banner(wave_num: int) -> void:
	banner_lbl.visible = true
	banner_lbl.modulate = Color.WHITE
	banner_lbl.text = "ONDA %d CONCLUÍDA!" % wave_num
	banner_lbl.add_theme_color_override("font_color", Color("#69F0AE"))


func show_horde_surge_banner(surge_count: int) -> void:
	banner_lbl.visible = true
	banner_lbl.modulate = Color.WHITE
	banner_lbl.text = "SURTO DE HORDA! +%d MONSTROS!" % surge_count
	banner_lbl.add_theme_color_override("font_color", Color("#FF5252"))
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(banner_lbl, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func(): banner_lbl.visible = false)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("pause") and not level_modal.visible:
		_toggle_pause()

	var cur_hp_int := int(ceilf(RunState.hp))
	var cur_max_hp_int := int(roundf(RunState.max_hp))
	hp_bar.max_value = maxf(1.0, RunState.max_hp)
	hp_bar.value = RunState.hp
	if cur_hp_int != _last_hp_int or cur_max_hp_int != _last_max_hp_int:
		_last_hp_int = cur_hp_int
		_last_max_hp_int = cur_max_hp_int
		hp_label.text = "%d / %d" % [cur_hp_int, cur_max_hp_int]

	if RunState.level != _last_level:
		_last_level = RunState.level
		level_label.text = "NV %d" % RunState.level
	xp_bar.max_value = maxf(1.0, RunState.xp_to_next)
	xp_bar.value = RunState.xp

	if RunState.wave != _last_wave:
		_last_wave = RunState.wave
		var wave_goal := "∞" if RunState.endless_mode else str(RunState.max_waves)
		wave_label.text = "ONDA %d / %s" % [RunState.wave, wave_goal]

	if _spawner != null:
		var rem_est := _spawner.get_remaining_estimate()
		if rem_est != _last_enemies:
			_last_enemies = rem_est
			enemies_label.text = "Horda: %d" % rem_est

	if RunState.run_coins != _last_coins:
		_last_coins = RunState.run_coins
		coins_label.text = "Moedas: +%d" % RunState.run_coins

	if is_instance_valid(_player):
		var touch_on := touch_controls.visible
		if touch_on:
			var hero: Dictionary = GameData.HEROES[RunState.hero_id]
			var h_skills: Array = hero["skills"]
			for i in mini(3, h_skills.size()):
				var sid_t := str(h_skills[i])
				var sk_t: Dictionary = GameData.SKILLS[sid_t]
				var short_lbl := str(sk_t["name"]).split(" ")[0].left(7)
				var unl := RunState.active_skills.has(sid_t)
				var rem_t: float = float(_player.get_skill_cooldown_remaining(sid_t)) if unl else 0.0
				touch_controls.update_skill_state(i, short_lbl, Color(sk_t["color"]), unl, rem_t)
			touch_controls.update_dodge_state(float(_player.get_dodge_cooldown_remaining()))

		if not touch_on:
			for w in _skill_widgets:
				var status: Label = w["status"]
				var next_txt := ""
				var next_col := Color("#69F0AE")
				if w["is_basic"]:
					var attack_cd: float = _player.get_basic_attack_cooldown_remaining()
					next_txt = "%.1fs" % attack_cd if attack_cd > 0.05 else "PRONTO"
					next_col = Color("#FFAB40") if attack_cd > 0.05 else Color("#69F0AE")
				elif w["skill_id"] == "__dodge":
					var dodge_cd: float = _player.get_dodge_cooldown_remaining()
					next_txt = "%.1fs" % dodge_cd if dodge_cd > 0.05 else "PRONTO"
					next_col = Color("#FFAB40") if dodge_cd > 0.05 else Color("#69F0AE")
				else:
					var sid: String = w["skill_id"]
					if not RunState.active_skills.has(sid):
						next_txt = "BLOQUEADA"
						next_col = Color("#9E9E9E")
					else:
						var rem: float = _player.get_skill_cooldown_remaining(sid)
						var lv := int(RunState.active_skills[sid])
						if rem > 0.05:
							next_txt = "%.1fs (Nv.%d)" % [rem, lv]
							next_col = Color("#FFAB40")
						else:
							next_txt = "PRONTO (Nv.%d)" % lv
							next_col = Color("#69F0AE")
				if status.text != next_txt:
					status.text = next_txt
					status.add_theme_color_override("font_color", next_col)


func open_level_up_modal() -> void:
	if RunState.pending_level_ups <= 0 or RunState.hp <= 0.0:
		return
	get_tree().paused = true
	level_modal.visible = true
	_sync_touch_visibility(SaveManager.should_show_touch_controls())
	level_title.text = "LEVEL UP! Nível %d | %d escolha(s)" % [RunState.level, RunState.pending_level_ups]

	for c in level_cards_box.get_children():
		level_cards_box.remove_child(c)
		c.queue_free()

	var choices := UpgradeGenerator.generate_choices(3, false)
	for choice in choices:
		var card := _build_upgrade_card(choice)
		level_cards_box.add_child(card)


func _build_upgrade_card(choice: Dictionary) -> PanelContainer:
	var cid: String = str(choice.get("id", ""))
	var cur_lv := int(RunState.active_skills.get(cid, RunState.passive_powers.get(cid, 0)))
	var built: Dictionary = UITheme.build_upgrade_card(choice, cur_lv, true, func(): _select_level_upgrade(choice))
	return built["panel"]


func _select_level_upgrade(choice: Dictionary) -> void:
	if not level_modal.visible or RunState.pending_level_ups <= 0:
		return
	RunState.apply_upgrade(choice)
	RunState.pending_level_ups = maxi(0, RunState.pending_level_ups - 1)
	if RunState.pending_level_ups > 0:
		open_level_up_modal()
	else:
		level_modal.visible = false
		get_tree().paused = false
		_sync_touch_visibility(SaveManager.should_show_touch_controls())


func _toggle_pause() -> void:
	if level_modal.visible or RunState.hp <= 0.0:
		return
	var new_pause := not get_tree().paused
	get_tree().paused = new_pause
	pause_modal.visible = new_pause
	_sync_touch_visibility(SaveManager.should_show_touch_controls())


func _quit_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/UI/TitleScreen.tscn")
