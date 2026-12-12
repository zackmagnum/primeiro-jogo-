class_name WaveSpawner
extends Node
## Controla a cadência de ondas ampliadas, esquadrões de monstros, surtos de horda,
## campeões elite e surgimento de chefes a cada 5 ondas (até Onda 20 + Infinito).

signal wave_cleared(wave_num: int)
signal boss_spawned(boss_node: Node3D, boss_data: Dictionary)
signal horde_surge(surge_count: int)

const ENEMY_SCENE := preload("res://Scenes/Gameplay/Enemy.tscn")
const BOSS_SCENE := preload("res://Scenes/Gameplay/Boss.tscn")
# Suporta grandes hordas simultâneas com fluidez graças à grade espacial da arena.
const MAX_ACTIVE_ENEMIES := GameConst.MAX_ACTIVE_ENEMIES

var arena: Node3D
var _spawn_queue: Array[String] = []
var _spawn_timer: float = 0.0
var _spawn_interval: float = 0.72
var _pack_size: int = 2
var _wave_active: bool = false
var _boss_alive: bool = false
var _total_in_wave: int = 0
var _surge_triggered: bool = false
var _surge_threshold: int = 0


func start_wave(wave_num: int) -> void:
	_spawn_queue.clear()
	_wave_active = true
	_boss_alive = false
	_surge_triggered = false

	var diff: Dictionary = get_node("/root/GameData").DIFFICULTIES[get_node("/root/RunState").difficulty_id]
	# Hordas substancialmente maiores e progressivamente mais épicas
	var base_count := 15.0 + float(wave_num) * 6.8 + pow(float(wave_num), 1.22) * 1.35
	var total_count := int(roundf(base_count * float(diff["count_mult"])))
	_spawn_interval = maxf(0.22, 0.78 - float(wave_num) * 0.032)
	_pack_size = clampi(2 + int(wave_num / 4), 2, 5)

	var available: Array[String] = ["slime_oni", "shadow_imp", "plasma_beetle"]
	if wave_num >= 2:
		available.append("rune_mage")
		available.append("frost_wolf")
	if wave_num >= 3:
		available.append("armored_golem")
		available.append("bomb_goblin")
	if wave_num >= 4:
		available.append("void_wisp")
		available.append("storm_sniper")
	if wave_num >= 5:
		available.append("necro_acolyte")
		available.append("abyss_eye")
	if wave_num >= 6:
		available.append("crimson_samurai")
		available.append("phantom_reaper")
	if wave_num >= 8:
		available.append("magma_brute")

	var map_id: String = str(get_node("/root/RunState").map_id)
	var specials := [
		"armored_golem", "void_wisp", "storm_sniper", "necro_acolyte",
		"crimson_samurai", "phantom_reaper", "magma_brute", "abyss_eye"
	]
	var unlocked_specials: Array[String] = []
	for sp in specials:
		if available.has(sp):
			unlocked_specials.append(sp)

	for i in total_count:
		var pick := available[randi() % available.size()]
		if wave_num >= 2 and randf() < 0.28:
			if map_id == "forest":
				if available.has("frost_wolf") and randf() < 0.55:
					pick = "frost_wolf"
				elif available.has("rune_mage"):
					pick = "rune_mage"
			elif map_id == "clouds":
				if available.has("abyss_eye") and randf() < 0.45:
					pick = "abyss_eye"
				elif available.has("storm_sniper"):
					pick = "storm_sniper"
				elif available.has("void_wisp"):
					pick = "void_wisp"
			elif map_id == "inferno":
				if available.has("magma_brute") and randf() < 0.45:
					pick = "magma_brute"
				elif available.has("bomb_goblin"):
					pick = "bomb_goblin"
			elif map_id == "shrine":
				if available.has("phantom_reaper") and randf() < 0.45:
					pick = "phantom_reaper"
				elif available.has("crimson_samurai"):
					pick = "crimson_samurai"
			elif map_id == "citadel":
				if available.has("abyss_eye") and randf() < 0.4:
					pick = "abyss_eye"
				elif available.has("necro_acolyte"):
					pick = "necro_acolyte"
		if wave_num >= 5 and not unlocked_specials.is_empty() and randf() < 0.30:
			pick = unlocked_specials[randi() % unlocked_specials.size()]
		_spawn_queue.append(pick)

	_total_in_wave = _spawn_queue.size()
	_surge_threshold = int(_total_in_wave * 0.48)
	_spawn_timer = 0.28

	if wave_num % 5 == 0:
		_spawn_boss(wave_num)
		_total_in_wave += 1


func _process(delta: float) -> void:
	if not _wave_active or not is_instance_valid(arena) or RunState.hp <= 0.0:
		return

	if not _spawn_queue.is_empty():
		var active_now: int = arena.get_enemy_count()
		if active_now >= MAX_ACTIVE_ENEMIES:
			return

		# Surto de Horda no meio da onda (Onda 2+): formação em anel ao redor do jogador!
		if not _surge_triggered and RunState.wave >= 2 and _spawn_queue.size() <= _surge_threshold:
			_surge_triggered = true
			var surge_size := mini(_spawn_queue.size(), mini(MAX_ACTIVE_ENEMIES - active_now, 7 + mini(10, RunState.wave)))
			if surge_size >= 4:
				_trigger_horde_surge(surge_size)
				return

		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = _spawn_interval
			var budget := mini(_pack_size, mini(_spawn_queue.size(), MAX_ACTIVE_ENEMIES - active_now))
			var anchor: Vector3 = arena.get_safe_spawn_position()
			for i in budget:
				var enemy_id: String = _spawn_queue.pop_back()
				var offset := Vector3(randf_range(-1.3, 1.3), 0.0, randf_range(-1.3, 1.3)) if i > 0 else Vector3.ZERO
				var pos: Vector3 = arena.resolve_obstacles(arena.clamp_to_arena(anchor + offset), 0.5)
				_spawn_enemy(enemy_id, pos)
	else:
		var remaining: int = arena.get_enemy_count()
		if remaining <= 0 and not _boss_alive:
			_wave_active = false
			wave_cleared.emit(get_node("/root/RunState").wave)


func _trigger_horde_surge(count: int) -> void:
	var p_pos: Vector3 = arena.player.global_position if is_instance_valid(arena.player) else Vector3.ZERO
	var base_ang := randf() * TAU
	for i in count:
		if _spawn_queue.is_empty():
			break
		var eid: String = _spawn_queue.pop_back()
		var ang := base_ang + TAU * float(i) / float(count)
		var pos: Vector3 = arena.clamp_to_arena(p_pos + GameConst.dir_from_angle(ang) * randf_range(9.5, 11.5))
		pos = arena.resolve_obstacles(pos, 0.5)
		_spawn_enemy(eid, pos, i == 0 and RunState.wave >= 3)
	horde_surge.emit(count)


func _spawn_enemy(enemy_id: String, pos: Vector3, force_elite: bool = false) -> void:
	var wave_num: int = get_node("/root/RunState").wave
	var enemy := ENEMY_SCENE.instantiate()
	enemy.setup(enemy_id, wave_num, arena)
	var elite_chance := clampf(0.045 + float(wave_num - 3) * 0.008, 0.045, 0.14) if wave_num >= 3 else 0.0
	if force_elite or (elite_chance > 0.0 and randf() < elite_chance):
		enemy.set_elite()
	enemy.position = Vector3(pos.x, 0.0, pos.z)
	arena.add_enemy(enemy)


func _spawn_boss(wave_num: int) -> void:
	var bdata: Dictionary = get_node("/root/GameData").get_boss_for_wave(wave_num)
	var boss := BOSS_SCENE.instantiate()
	boss.setup(bdata, wave_num, arena)
	var p_pos: Vector3 = arena.player.global_position if is_instance_valid(arena.player) else Vector3.ZERO
	var bpos: Vector3 = arena.clamp_to_arena(p_pos + Vector3(randf_range(-4.0, 4.0), 0.0, -8.5))
	boss.position = arena.resolve_obstacles(bpos, 1.0)
	boss.tree_exited.connect(func(): _boss_alive = false)
	_boss_alive = true
	arena.add_enemy(boss)
	boss_spawned.emit(boss, bdata)


func get_remaining_estimate() -> int:
	if arena == null:
		return _spawn_queue.size()
	return _spawn_queue.size() + arena.get_enemy_count()


func get_total_in_wave() -> int:
	return maxi(1, _total_in_wave)
