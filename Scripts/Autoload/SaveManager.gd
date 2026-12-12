extends Node
## Gerencia o sistema de save offline em JSON, desbloqueios permanentes,
## skins, cosméticos, opções e remapeamento de controles.

signal touch_mode_changed(enabled: bool)

const SAVE_PATH := "user://anime_wave_heroes_save.json"

const DEFAULT_KEYBINDS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_SPACE, KEY_J],
	"skill_1": [KEY_1, KEY_Q],
	"skill_2": [KEY_2, KEY_E],
	"skill_3": [KEY_3, KEY_R],
	"dodge": [KEY_SHIFT, KEY_K],
	"pause": [KEY_ESCAPE, KEY_P],
}

const ACTION_LABELS := {
	"move_up": "Mover Cima",
	"move_down": "Mover Baixo",
	"move_left": "Mover Esquerda",
	"move_right": "Mover Direita",
	"attack": "Ataque Básico (ou Mouse Esq.)",
	"skill_1": "Habilidade 1",
	"skill_2": "Habilidade 2",
	"skill_3": "Habilidade 3 (Ultimate)",
	"dodge": "Esquiva / Rolamento (ou Mouse Dir.)",
	"pause": "Pausar",
}

var data: Dictionary = {}
var _touch_detected: bool = false
var _mobile_layout: bool = false
var _mobile_platform: bool = false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not _touch_detected:
		# Em dispositivos híbridos, não mova o alvo entre pressionar e soltar.
		if not event.pressed:
			_touch_detected = true
			call_deferred("_update_mobile_viewport")
			touch_mode_changed.emit(should_show_touch_controls())


func _enter_tree() -> void:
	_mobile_platform = _detect_mobile_platform()
	load_game()
	apply_input_bindings()
	# Algumas exportações só atribuem ui_accept e ui_cancel ao teclado.
	for action in ["ui_accept", "ui_cancel"]:
		var joy := InputEventJoypadButton.new()
		joy.button_index = JOY_BUTTON_A if action == "ui_accept" else JOY_BUTTON_B
		if not InputMap.action_has_event(action, joy):
			InputMap.action_add_event(action, joy)


func _ready() -> void:
	apply_display_settings()
	get_tree().root.size_changed.connect(_update_mobile_viewport)
	_update_mobile_viewport()


func _update_mobile_viewport() -> void:
	var window: Window = get_tree().root
	# A resolution in logical pixels; the existing canvas_items/expand stretch
	# scales it to the physical display without black bars.
	if not _mobile_layout:
		_mobile_layout = is_mobile_platform() or _touch_detected
	var physical := window.size
	if physical.x <= 0 or physical.y <= 0:
		return
	var target := Vector2i(960, 600) if _mobile_layout else Vector2i(1280, 720)
	if physical.y > physical.x:
		target = Vector2i(720, 1280)
	if window.content_scale_size != target:
		window.content_scale_size = target


func get_default_data() -> Dictionary:
	return {
		"coins": 100,
		"unlocked_heroes": ["blaze_kun"],
		"unlocked_maps": ["forest", "clouds", "inferno", "shrine"],
		"unlocked_powers": ["wind_step", "lightning_orb", "magnet_aura", "critical_lens", "vitality_core"],
		"owned_skins": {
			"blaze_kun": ["default"],
			"shadow_blade": ["default"],
			"mystic_girl": ["default"],
			"iron_fist": ["default"],
			"cyber_cat": ["default"],
		},
		"equipped_skins": {
			"blaze_kun": "default",
			"shadow_blade": "default",
			"mystic_girl": "default",
			"iron_fist": "default",
			"cyber_cat": "default",
		},
		"owned_cosmetics": ["aura_none", "spark_default"],
		"equipped_aura": "aura_none",
		"equipped_spark": "spark_default",
		"selected_hero": "blaze_kun",
		"selected_difficulty": "normal",
		"selected_map": "forest",
		"best_wave": 0,
		"total_kills": 0,
		"total_runs": 0,
		"bosses_defeated": 0,
		"options": {
			"music_vol": 0.30,
			"sfx_vol": 0.42,
			"audio_calibrated_v2": true,
			"touch_controls": "auto",
			"fullscreen": false,
			"screen_shake": true,
			"auto_aim": true,
			"graphics_quality": "auto",
			"keybinds": {},
		},
	}


func load_game() -> void:
	data = get_default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		save_game()
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_merge_dicts(data, parsed)
		var parsed_opts: Variant = parsed.get("options", {})
		if typeof(parsed_opts) != TYPE_DICTIONARY or not bool((parsed_opts as Dictionary).get("audio_calibrated_v2", false)):
			data["options"]["music_vol"] = minf(0.30, float(data["options"].get("music_vol", 0.30)))
			data["options"]["sfx_vol"] = minf(0.42, float(data["options"].get("sfx_vol", 0.42)))
			data["options"]["audio_calibrated_v2"] = true
			save_game()
	for mid in GameData.MAP_ORDER:
		if int(GameData.MAPS[mid].get("unlock_wave", 0)) == 0 and not (mid in data["unlocked_maps"]):
			data["unlocked_maps"].append(mid)
	# Saves antigos também recebem poderes novos cuja onda já foi alcançada.
	for power_id in GameData.SKILLS:
		var skill: Dictionary = GameData.SKILLS[power_id]
		if skill.hero == "universal" and int(skill.unlock_wave) <= int(data.best_wave) and power_id not in data.unlocked_powers:
			data.unlocked_powers.append(power_id)
	if not GameData.HEROES.has(str(data.selected_hero)) or not is_hero_unlocked(str(data.selected_hero)):
		data.selected_hero = "blaze_kun"
	if not GameData.DIFFICULTIES.has(str(data.selected_difficulty)):
		data.selected_difficulty = "normal"
	if not GameData.MAPS.has(str(data.get("selected_map", "forest"))):
		data["selected_map"] = "forest"


func _merge_dicts(target: Dictionary, source: Dictionary) -> void:
	for k in source.keys():
		if target.has(k) and typeof(target[k]) == TYPE_DICTIONARY and typeof(source[k]) == TYPE_DICTIONARY:
			_merge_dicts(target[k], source[k])
		else:
			target[k] = source[k]


func save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func get_coins() -> int:
	return int(data.get("coins", 0))


func add_coins(amount: int) -> void:
	data["coins"] = maxi(0, get_coins() + amount)
	save_game()


func is_hero_unlocked(hero_id: String) -> bool:
	return hero_id in data["unlocked_heroes"]


func is_map_unlocked(map_id: String) -> bool:
	return map_id in data["unlocked_maps"]


func is_power_unlocked(power_id: String) -> bool:
	var sk: Dictionary = GameData.SKILLS.get(power_id, {})
	if int(sk.get("unlock_wave", 0)) == 0:
		return true
	return power_id in data["unlocked_powers"]


func get_equipped_skin(hero_id: String) -> String:
	return str(data["equipped_skins"].get(hero_id, "default"))


func is_skin_owned(hero_id: String, skin_id: String) -> bool:
	var owned: Array = data["owned_skins"].get(hero_id, ["default"])
	return skin_id in owned


func buy_or_equip_skin(hero_id: String, skin_id: String) -> bool:
	if is_skin_owned(hero_id, skin_id):
		data["equipped_skins"][hero_id] = skin_id
		save_game()
		return true
	var skin := GameData.get_skin_data(hero_id, skin_id)
	var price := int(skin.get("price", 0))
	if get_coins() < price:
		return false
	data["coins"] = get_coins() - price
	var owned: Array = data["owned_skins"].get(hero_id, ["default"])
	if not (skin_id in owned):
		owned.append(skin_id)
	data["owned_skins"][hero_id] = owned
	data["equipped_skins"][hero_id] = skin_id
	save_game()
	return true


func is_cosmetic_owned(cosmetic_id: String) -> bool:
	return cosmetic_id in data["owned_cosmetics"]


func buy_or_equip_cosmetic(cosmetic_id: String, category: String, price: int) -> bool:
	if not is_cosmetic_owned(cosmetic_id):
		if get_coins() < price:
			return false
		data["coins"] = get_coins() - price
		data["owned_cosmetics"].append(cosmetic_id)
	if category == "aura":
		data["equipped_aura"] = cosmetic_id
	else:
		data["equipped_spark"] = cosmetic_id
	save_game()
	return true


func record_run_progress(wave_reached: int, kills: int, bosses_killed: int, coins_earned: int) -> Array[String]:
	var unlocked_now: Array[String] = []
	data["coins"] = get_coins() + coins_earned
	data["best_wave"] = maxi(int(data.get("best_wave", 0)), wave_reached)
	data["total_kills"] = int(data.get("total_kills", 0)) + kills
	data["total_runs"] = int(data.get("total_runs", 0)) + 1
	data["bosses_defeated"] = int(data.get("bosses_defeated", 0)) + bosses_killed

	# Desbloqueio de heróis por onda alcançada
	for h_id in GameData.HERO_ORDER:
		var h: Dictionary = GameData.HEROES[h_id]
		if not is_hero_unlocked(h_id) and wave_reached >= int(h["unlock_wave"]):
			data["unlocked_heroes"].append(h_id)
			unlocked_now.append("Herói desbloqueado: " + h["name"])

	# Desbloqueio de mapas por onda alcançada
	for m_id in GameData.MAP_ORDER:
		var m: Dictionary = GameData.MAPS[m_id]
		if not is_map_unlocked(m_id) and wave_reached >= int(m["unlock_wave"]):
			data["unlocked_maps"].append(m_id)
			unlocked_now.append("Novo mapa: " + m["name"])

	# Desbloqueio de poderes universais
	for p_id in GameData.SKILLS.keys():
		var sk: Dictionary = GameData.SKILLS[p_id]
		if sk.get("hero", "") == "universal" and int(sk.get("unlock_wave", 0)) > 0:
			if not (p_id in data["unlocked_powers"]) and wave_reached >= int(sk["unlock_wave"]):
				data["unlocked_powers"].append(p_id)
				unlocked_now.append("Novo poder: " + sk["name"])

	save_game()
	return unlocked_now


func apply_display_settings() -> void:
	var opts: Dictionary = data.get("options", {})
	var fs := bool(opts.get("fullscreen", false))
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func set_option(key: String, value) -> void:
	data["options"][key] = value
	if key == "fullscreen":
		apply_display_settings()
	elif key == "touch_controls":
		touch_mode_changed.emit(should_show_touch_controls())
	save_game()


func is_mobile_platform() -> bool:
	return _mobile_platform


func _detect_mobile_platform() -> bool:
	if OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	if OS.has_feature("web"):
		var res: Variant = JavaScriptBridge.eval(
			"window.matchMedia('(pointer: coarse)').matches || ('ontouchstart' in window) || (navigator.maxTouchPoints > 0) || /Android|webOS|iPhone|iPad|iPod|BlackBerry|IEMobile|Opera Mini/i.test(navigator.userAgent)",
			true
		)
		if bool(res):
			return true
	return false


func should_show_touch_controls() -> bool:
	var mode: String = str(get_option("touch_controls", "auto"))
	if mode == "always":
		return true
	if mode == "off":
		return false
	return _touch_detected or is_mobile_platform()


## Qualidade gráfica: "high" (sombras, contornos, mais partículas), "low" ou "auto"
## (alta no desktop, baixa em celulares).
func is_high_quality() -> bool:
	var q: String = str(get_option("graphics_quality", "auto"))
	if q == "high":
		return true
	if q == "low":
		return false
	return not is_mobile_platform()


func get_option(key: String, default_val = null):
	return data.get("options", {}).get(key, default_val)


func get_action_primary_keycode(action: String) -> int:
	var custom: Dictionary = data.get("options", {}).get("keybinds", {})
	if custom.has(action):
		return int(custom[action])
	var defs: Array = DEFAULT_KEYBINDS.get(action, [])
	return int(defs[0]) if not defs.is_empty() else KEY_NONE


func set_custom_keybind(action: String, keycode: int) -> void:
	data["options"]["keybinds"][action] = keycode
	save_game()
	apply_input_bindings()


func reset_keybinds() -> void:
	data["options"]["keybinds"] = {}
	save_game()
	apply_input_bindings()


func apply_input_bindings() -> void:
	var custom: Dictionary = data.get("options", {}).get("keybinds", {})
	for action in DEFAULT_KEYBINDS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		else:
			InputMap.action_erase_events(action)

		if custom.has(action):
			var kev := InputEventKey.new()
			kev.physical_keycode = int(custom[action])
			InputMap.action_add_event(action, kev)
		else:
			for kc in DEFAULT_KEYBINDS[action]:
				var kev := InputEventKey.new()
				kev.physical_keycode = int(kc)
				InputMap.action_add_event(action, kev)

		# Mouse e Gamepad integrados
		_add_gamepad_and_mouse_defaults(action)


func _add_gamepad_and_mouse_defaults(action: String) -> void:
	match action:
		"move_up":
			_add_joy_axis(action, JOY_AXIS_LEFT_Y, -1.0)
			_add_joy_btn(action, JOY_BUTTON_DPAD_UP)
		"move_down":
			_add_joy_axis(action, JOY_AXIS_LEFT_Y, 1.0)
			_add_joy_btn(action, JOY_BUTTON_DPAD_DOWN)
		"move_left":
			_add_joy_axis(action, JOY_AXIS_LEFT_X, -1.0)
			_add_joy_btn(action, JOY_BUTTON_DPAD_LEFT)
		"move_right":
			_add_joy_axis(action, JOY_AXIS_LEFT_X, 1.0)
			_add_joy_btn(action, JOY_BUTTON_DPAD_RIGHT)
		"attack":
			# PlayerController trata o clique depois que a interface recebe o evento.
			_add_joy_btn(action, JOY_BUTTON_X)
		"skill_1":
			_add_joy_btn(action, JOY_BUTTON_Y)
		"skill_2":
			_add_joy_btn(action, JOY_BUTTON_B)
		"skill_3":
			_add_joy_btn(action, JOY_BUTTON_RIGHT_SHOULDER)
		"dodge":
			var mbr := InputEventMouseButton.new()
			mbr.button_index = MOUSE_BUTTON_RIGHT
			InputMap.action_add_event(action, mbr)
			_add_joy_btn(action, JOY_BUTTON_A)
			_add_joy_btn(action, JOY_BUTTON_LEFT_SHOULDER)
		"pause":
			_add_joy_btn(action, JOY_BUTTON_START)


func _add_joy_axis(action: String, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)


func _add_joy_btn(action: String, btn: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = btn
	InputMap.action_add_event(action, ev)
