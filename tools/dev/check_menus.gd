extends SceneTree
## Testes com dados em memória. Execute com perfil temporário como no README.

var _failures := 0
var _checks := 0
var _frames := 0


func _initialize() -> void:
	_run.call_deferred()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > 1100:
		printerr("O teste de menus não terminou.")
		quit(1)
	return false


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		printerr("FALHA: ", label)
		_failures += 1


func _settle() -> void:
	for i in 6:
		await process_frame


func _run() -> void:
	seed(218)
	var sm = root.get_node("SaveManager")
	var rs = root.get_node("RunState")
	var gd = root.get_node("GameData")
	var digest := FileAccess.get_md5(sm.SAVE_PATH)
	sm.data = sm.get_default_data()
	sm.data.options.graphics_quality = "low"
	_check(not sm.is_power_unlocked("frost_echo"), "Eco Glacial começa bloqueado")
	sm.data.unlocked_powers.append("frost_echo")
	sm.data.unlocked_heroes = gd.HERO_ORDER.duplicate()
	for id in gd.HERO_ORDER:
		sm.data.selected_hero = id
		rs.start_new_run()
		for i in 80:
			var options := UpgradeGenerator.generate_choices(3, true)
			var ids := options.map(func(item): return item.id)
			_check(ids.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "três opções diferentes")
			if UpgradeGenerator.can_reroll(options):
				var next := UpgradeGenerator.generate_choices(3, true, options)
				_check(next.any(func(item): return item.id not in ids), "sorteio pago oferece novidade")
			rs.apply_upgrade(options[0])

	sm.data = sm.get_default_data()
	sm.data.options.graphics_quality = "low"
	sm.data.options.touch_controls = "always"
	sm._mobile_layout = true
	for device in [Vector2i(720, 1096), Vector2i(720, 1280), Vector2i(960, 600), Vector2i(1280, 720)]:
		root.size = device
		await _settle()
		change_scene_to_file("res://Scenes/UI/TitleScreen.tscn")
		await _settle()
		var title = current_scene
		_check(root.get_visible_rect().encloses(title.play.get_global_rect()), "Jogar visível")
		_check(not title.play.get_global_rect().intersects(title.stage.get_global_rect()), "vitrine livre")
		if device.y > device.x:
			_check(not title.logo.get_global_rect().intersects(title.stage.get_global_rect()), "logotipo livre")
		change_scene_to_file("res://Scenes/UI/CharacterSelect.tscn")
		await _settle()
		var screen = current_scene
		var area := root.get_visible_rect()
		for id in gd.HERO_ORDER:
			var button: Button = screen.get_node("%Roster").get_node(id)
			_check(area.encloses(button.get_global_rect()), "retrato %s em %s" % [id, device])
			button.pressed.emit()
			await _settle()
			var confirm: Button = screen.get_node("%Confirm")
			_check(confirm.disabled == (id != "blaze_kun"), "bloqueio de " + id)
			_check(area.encloses(confirm.get_global_rect()), "rodapé visível em %s" % device)
			_check(screen._skills.get_global_rect().end.y < confirm.get_global_rect().position.y, "rodapé separado")
		_check(sm.data.selected_hero == "blaze_kun", "prévia não troca o herói")

		rs.start_new_run()
		rs.wave = 5
		rs.hp = 11
		rs.run_coins = 80
		rs.pending_level_ups = 1
		change_scene_to_file("res://Scenes/UI/WaveUpgradeScreen.tscn")
		await _settle()
		var wave = current_scene
		_check(wave.btn_next.disabled and wave.picker.choices.size() == 3, "nenhuma carta aplicada por padrão")
		_check(area.encloses(wave.btn_next.get_global_rect()), "confirmar visível em %s" % device)
		wave.btn_reroll.pressed.emit()
		_check(rs.run_coins == 80, "prévia não cobra")
		wave.btn_next.pressed.emit()
		_check(rs.run_coins == 70, "sortear custa dez moedas da partida")
		wave.btn_heal.pressed.emit()
		wave.btn_next.pressed.emit()
		_check(rs.run_coins == 58 and rs.hp > 11, "cura com confirmação")
		for i in 2:
			wave.picker._buttons[i].pressed.emit()
			wave.btn_powers.pressed.emit()
			_check(wave.powers.visible, "consultar inventário")
			wave.btn_powers.pressed.emit()
			wave.btn_next.pressed.emit()
		_check(wave._picks_remaining == 0 and wave.powers.visible, "evoluções pendentes e recompensa")
		_check(sm.data.coins == 100, "saldo permanente preservado")

	rs.start_new_run()
	change_scene_to_file("res://Scenes/Gameplay/BattleArena.tscn")
	await _settle()
	var arena = current_scene
	var target = load("res://Scenes/Gameplay/Enemy.tscn").instantiate()
	target.setup(gd.ENEMIES.keys()[0], 1, arena)
	target.hp = 500.0
	target.position = arena.player.position + Vector3.RIGHT
	arena.add_enemy(target)
	arena._rebuild_spatial_grid()
	for id in ["wind_step", "frost_echo"]:
		for i in 5:
			rs.apply_upgrade({"id": id, "kind": "upgrade_power"})
	arena.player._do_dodge(Vector2.RIGHT)
	_check(is_equal_approx(arena.player.get_dodge_cooldown_remaining(), 0.8), "Passo do Vento no nível máximo")
	_check(target.hp < 500 and target._stun_timer > 0.0, "Eco Glacial causa dano e atordoa")
	_check(FileAccess.get_md5(sm.SAVE_PATH) == digest, "arquivo de progresso intacto")
	for audio in root.get_node("AudioManager").get_children():
		if audio is AudioStreamPlayer:
			audio.stop()
	OS.delay_msec(100)
	print("Menus e poderes: %d verificações, %d falhas." % [_checks, _failures])
	quit(1 if _failures else 0)
