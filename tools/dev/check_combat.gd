extends SceneTree
## Regressão da arena. Use um perfil temporário ANTES de iniciar os autoloads.
## Linux: XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . --script tools/dev/check_combat.gd
## PowerShell (janela de testes): $env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid().ToString())
## godot --headless --fixed-fps 60 --path . --script tools/dev/check_combat.gd

var _checks := 0
var _failures := 0
var _frames := 0


func _initialize() -> void:
	_run.call_deferred()


func _process(_delta: float) -> bool:
	# Um erro numa corrotina não pode deixar o teste rodando indefinidamente.
	_frames += 1
	if _frames > 900:
		printerr("A simulação de combate não terminou.")
		quit(1)
	return false


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALHA: ", label)


func _touch(pos: Vector2, pressed: bool, finger: int) -> void:
	var event := InputEventScreenTouch.new()
	event.position = pos
	event.pressed = pressed
	event.index = finger
	root.push_input(event, true)


func _mouse(pos: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = pos
	event.pressed = pressed
	root.push_input(event, true)


func _click(button: Button) -> void:
	# O contêiner reposiciona os botões depois que o modal se torna visível.
	await process_frame
	await process_frame
	var center := button.get_global_rect().get_center()
	_mouse(center, true)
	_mouse(center, false)


func _run() -> void:
	seed(452)
	var save = root.get_node("SaveManager")
	var state = root.get_node("RunState")
	var before := FileAccess.get_md5(save.SAVE_PATH)
	# Configuração em memória. Não chame set_option() ou finalize_run().
	save.data = save.get_default_data()
	save.data.options.touch_controls = "always"
	save.data.options.graphics_quality = "low"
	save._touch_detected = true
	root.size = Vector2i(720, 1280)
	state.start_new_run()
	state.wave = 10
	change_scene_to_file("res://Scenes/Gameplay/BattleArena.tscn")
	for i in 4:
		await process_frame

	var arena = current_scene
	var hud = arena.hud
	var touch = hud.touch_controls
	var player = arena.player
	player.grant_invulnerability(30.0)
	_check(touch.visible, "controles de toque visíveis")
	var left_click := InputEventMouseButton.new()
	left_click.button_index = MOUSE_BUTTON_LEFT
	_check(not InputMap.event_is_action(left_click, "attack"), "clique passa pela interface antes de atacar")

	# Um dedo move o herói e o outro toca em atacar entre passos da física.
	_touch(touch._joy_base, true, 0)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = touch._joy_base + Vector2(70, 0)
	root.push_input(drag, true)
	await physics_frame
	await physics_frame
	_check(player.velocity.x > 0.0, "arrastar joystick move o herói")
	_check(player.get_basic_attack_cooldown_remaining() == 0.0, "joystick não ataca")
	_touch(touch._atk_center, true, 1)
	_touch(touch._atk_center, false, 1)
	await physics_frame
	await physics_frame
	_check(player.get_basic_attack_cooldown_remaining() > 0.0, "toque curto ataca")
	_check(not touch.attack_held and touch.move_vector.x > 0.0, "dedos independentes")
	_touch(touch._skill_centers[0], true, 1)
	_touch(touch._skill_centers[0], false, 1)
	await physics_frame
	await physics_frame
	var first_skill: String = root.get_node("GameData").HEROES[state.hero_id].skills[0]
	_check(player.get_skill_cooldown_remaining(first_skill) > 0.0, "primeira habilidade inicia recarga")
	_touch(touch._dodge_center, true, 1)
	_touch(touch._dodge_center, false, 1)
	await physics_frame
	await physics_frame
	_check(player.get_dodge_cooldown_remaining() > 0.0, "esquiva inicia recarga")

	_touch(touch._atk_center, true, 1)
	await _click(hud.pause_btn)
	_check(paused and hud.pause_modal.visible and not touch.visible, "pausa oculta controles")
	_check(not touch.consume_attack() and touch.move_vector.is_zero_approx(), "pausa cancela comandos")
	await _click(hud.menu_btn)
	await _click(hud.menu_btn)
	_check(paused and hud.menu_btn.disabled and current_scene == arena, "duplo clique não abandona a partida")
	await _click(hud.resume_btn)
	_check(not paused and touch.visible, "continuar devolve os controles")
	hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(paused and hud.pause_modal.visible, "perda de foco pausa o jogo")
	await _click(hud.resume_btn)

	player.collect_xp(state.xp_to_next)
	for i in 3:
		await process_frame
	_check(paused and hud.level_modal.visible and hud.level_confirm.disabled, "subir de nível pausa sem escolher")
	await _click(hud.pause_btn)
	_check(not hud.pause_modal.visible and paused, "pausa não abre sobre evolução")
	await _click(hud.level_picker._buttons[0])
	_check(paused and not hud.level_confirm.disabled and state.pending_level_ups == 1, "prévia não consome escolha")
	await _click(hud.level_confirm)
	_check(not paused and touch.visible and state.pending_level_ups == 0, "confirmar retoma uma vez")

	for size in [Vector2i(720, 1280), Vector2i(960, 600), Vector2i(1280, 720), Vector2i(720, 1600)]:
		root.size = size
		for i in 4:
			await process_frame
		var boss: Rect2 = hud.boss_box.get_global_rect()
		_check(not boss.intersects(hud._minimap.get_global_rect()), "chefe e mapa separados em %s" % size)
		_check(not boss.intersects(hud.get_node("TopLeft").get_global_rect()), "chefe e vida separados em %s" % size)
		_check(root.get_visible_rect().has_point(touch._dodge_center), "esquiva acessível em %s" % size)

	save.data.options.touch_controls = "off"
	save.touch_mode_changed.emit(false)
	await process_frame
	_mouse(hud.pause_btn.get_global_rect().get_center(), true)
	_check(not player._mouse_attacking, "pressionar pausa não dispara")
	_mouse(hud.pause_btn.get_global_rect().get_center(), false)
	_check(paused, "soltar clique ativa pausa")
	await _click(hud.resume_btn)
	_mouse(root.get_visible_rect().get_center(), true)
	_check(player._mouse_attacking, "clique na arena inicia ataque")
	_mouse(root.get_visible_rect().get_center(), false)
	_check(not player._mouse_attacking, "soltar clique encerra ataque")

	# Sem novas escolhas de nível, mantenha o ataque contra a horda da onda 10.
	state.xp_mult = 0.0
	Input.action_press("attack")
	for i in 480:
		await process_frame
	Input.action_release("attack")
	_check(not paused and state.kills > 0 and arena.get_enemy_count() > 0, "combate progride")
	var nearby: Array = arena.get_enemies_in_radius(player.global_position, 50.0)
	var empty: Array = arena.get_enemies_in_radius(Vector3(200, 0, 200), 0.1)
	_check(not nearby.is_empty() and empty.is_empty(), "consultas espaciais independentes")
	_check(FileAccess.get_md5(save.SAVE_PATH) == before, "save intacto")

	paused = true
	for audio in root.get_node("AudioManager").get_children():
		if audio is AudioStreamPlayer:
			audio.stop()
	# O mixer de áudio precisa de tempo real mesmo em --fixed-fps.
	OS.delay_msec(100)
	print("Combate: %d verificações, %d falhas." % [_checks, _failures])
	quit(1 if _failures else 0)
