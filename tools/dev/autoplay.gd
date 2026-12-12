extends SceneTree
## Ferramenta de desenvolvimento: joga sozinho a arena 3D (bot simples) e salva capturas de tela.
## Uso:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tools/dev/autoplay.gd -- \
##       <prefixo_saida> <heroi> <mapa> <onda> <segundos> [god]

var _args: PackedStringArray
var _started := false
var _t := 0.0
var _move_t := 0.0
var _skill_t := 0.0
var _shots: Array = [2.0, 6.0, 12.0, 20.0, 30.0, 45.0, 60.0]
var _out := "/tmp/autoplay"
var _duration := 20.0
var _god := false
var _frames := 0
var _fps_acc := 0.0
var _min_fps := 999.0
var _proc_acc := 0.0
var _phys_acc := 0.0
var _draw_acc := 0.0
var _rs
var _sm
var _gd


func _process(delta: float) -> bool:
	if not _started:
		_started = true
		_start()
		return false
	_t += delta
	_frames += 1
	if _t > 3.0:
		var fps := Engine.get_frames_per_second()
		_min_fps = minf(_min_fps, fps)
		_fps_acc += fps
		_proc_acc += Performance.get_monitor(Performance.TIME_PROCESS)
		_phys_acc += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		_draw_acc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_drive_bot(delta)
	if not _shots.is_empty() and _t >= float(_shots[0]):
		var when: float = _shots.pop_front()
		if when <= _duration:
			var img := root.get_texture().get_image()
			img.save_png("%s_%02d.png" % [_out, int(when)])
	if _t >= _duration:
		var arena := current_scene
		var enemies := 0
		if arena != null and arena.has_method("get_enemy_count"):
			enemies = arena.get_enemy_count()
		print("AUTOPLAY FIM: t=%.1f onda=%d nivel=%d kills=%d hp=%.0f inimigos=%d cena=%s fps_med=%.1f fps_min=%.1f" % [
			_t, _rs.wave, _rs.level, _rs.kills, _rs.hp, enemies,
			str(current_scene.name) if current_scene else "?", _fps_acc / maxf(1.0, float(_frames)), _min_fps])
		var n := maxf(1.0, float(_frames))
		print("PERF: process_ms=%.2f physics_ms=%.2f draw_calls=%.0f objs=%d" % [_proc_acc / n * 1000.0, _phys_acc / n * 1000.0, _draw_acc / n, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		quit(0)
	return false


func _start() -> void:
	_rs = root.get_node("/root/RunState")
	_sm = root.get_node("/root/SaveManager")
	_gd = root.get_node("/root/GameData")
	_args = OS.get_cmdline_user_args()
	if _args.size() > 0:
		_out = _args[0]
	var hero := _args[1] if _args.size() > 1 else "blaze_kun"
	var map := _args[2] if _args.size() > 2 else "forest"
	var wave := int(_args[3]) if _args.size() > 3 else 1
	_duration = float(_args[4]) if _args.size() > 4 else 20.0
	_god = _args.has("god")
	if _args.has("touch"):
		_sm.data["options"]["touch_controls"] = "always"

	_sm.data["selected_hero"] = hero
	_sm.data["selected_map"] = map
	if not _sm.data["unlocked_heroes"].has(hero):
		_sm.data["unlocked_heroes"].append(hero)
	if not _sm.data["unlocked_maps"].has(map):
		_sm.data["unlocked_maps"].append(map)
	_rs.start_new_run()
	_rs.wave = wave
	# Mais habilidades para exercitar o código.
	for sid in _gd.HEROES[hero]["skills"]:
		_rs.active_skills[sid] = 2
	change_scene_to_file("res://Scenes/Gameplay/BattleArena.tscn")


func _drive_bot(delta: float) -> void:
	var arena := current_scene
	if arena == null or not arena.has_method("get_enemy_count"):
		return
	if _god:
		_rs.hp = _rs.max_hp
	if _args.has("bosskill") and _t > 4.0:
		for b in arena.get_tree().get_nodes_in_group("bosses"):
			if b.hp > 1.0:
				b.take_damage(b.hp + 10.0)
	var hud = arena.get("hud")
	if hud != null and hud.level_modal.visible:
		var choices := UpgradeGenerator.generate_choices(1, false)
		if not choices.is_empty():
			hud._select_level_upgrade(choices[0])
		else:
			_rs.pending_level_ups = 0
			hud.level_modal.visible = false
			paused = false
		return

	_move_t -= delta
	if _move_t <= 0.0:
		_move_t = randf_range(0.4, 1.1)
		for a in ["move_left", "move_right", "move_up", "move_down"]:
			Input.action_release(a)
		var pl = arena.get("player")
		var toward_center := false
		if pl != null and is_instance_valid(pl):
			toward_center = (pl.global_position as Vector3).length() > 14.0
		if toward_center:
			var p: Vector3 = pl.global_position
			Input.action_press("move_left" if p.x > 0 else "move_right")
			Input.action_press("move_up" if p.z > 0 else "move_down")
		else:
			var choices := [["move_left"], ["move_right"], ["move_up"], ["move_down"], ["move_left", "move_up"], ["move_right", "move_down"], []]
			for a in choices[randi() % choices.size()]:
				Input.action_press(a)
	Input.action_press("attack")

	_skill_t -= delta
	if _skill_t <= 0.0:
		_skill_t = 0.9
		var acts := ["skill_1", "skill_2", "skill_3", "dodge"]
		var a: String = acts[randi() % acts.size()]
		Input.action_press(a)
		var tw := create_timer(0.05)
		tw.timeout.connect(func(): Input.action_release(a))
