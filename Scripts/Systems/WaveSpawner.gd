class_name WaveSpawner
extends Node
## Controla a cadência de ondas, escalada de dificuldade, composição de inimigos
## e surgimento de chefes a cada 5 ondas.

signal wave_cleared(wave_num: int)
signal boss_spawned(boss_node: Node2D, boss_data: Dictionary)

const ENEMY_SCENE_PATH := "res://Scenes/Gameplay/Enemy.tscn"
const BOSS_SCENE_PATH := "res://Scenes/Gameplay/Boss.tscn"
# Limita a pressão simultânea da fila; não reduz o total de inimigos da onda.
const MAX_ACTIVE_ENEMIES := 48

var arena: Node2D
var _spawn_queue: Array[String] = []
var _spawn_timer: float = 0.0
var _spawn_interval: float = 0.85
var _wave_active: bool = false
var _boss_alive: bool = false
var _total_in_wave: int = 0


func start_wave(wave_num: int) -> void:
	_spawn_queue.clear()
	_wave_active = true
	_boss_alive = false

	var diff: Dictionary = get_node("/root/GameData").DIFFICULTIES[get_node("/root/RunState").difficulty_id]
	var total_count := int(roundf((7.0 + float(wave_num) * 3.4) * float(diff["count_mult"])))
	_spawn_interval = maxf(0.24, 0.92 - float(wave_num) * 0.045)

	var available := ["slime_oni", "shadow_imp"]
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
	if wave_num >= 6:
		available.append("crimson_samurai")

	var map_id: String = str(get_node("/root/RunState").map_id)
	var specials := ["armored_golem", "void_wisp", "storm_sniper", "necro_acolyte", "crimson_samurai"]
	var unlocked_specials: Array[String] = []
	for sp in specials:
		if available.has(sp):
			unlocked_specials.append(sp)

	for i in total_count:
		var pick := str(available[randi() % available.size()])
		if wave_num >= 3 and randf() < 0.24:
			if map_id == "forest" and available.has("frost_wolf"):
				pick = "frost_wolf" if randf() < 0.6 else "rune_mage"
			elif map_id == "clouds" and available.has("storm_sniper"):
				pick = "storm_sniper" if randf() < 0.6 else "void_wisp"
			elif map_id == "inferno" and available.has("bomb_goblin"):
				pick = "crimson_samurai" if (available.has("crimson_samurai") and randf() < 0.5) else "bomb_goblin"
			elif map_id == "citadel" and available.has("necro_acolyte"):
				pick = "crimson_samurai" if (available.has("crimson_samurai") and randf() < 0.45) else "necro_acolyte"
		if wave_num >= 5 and not unlocked_specials.is_empty() and randf() < 0.28:
			pick = str(unlocked_specials[randi() % unlocked_specials.size()])
		_spawn_queue.append(pick)

	_total_in_wave = _spawn_queue.size()
	_spawn_timer = 0.4

	if wave_num % 5 == 0:
		_spawn_boss(wave_num)
		_total_in_wave += 1


func _process(delta: float) -> void:
	if not _wave_active or not is_instance_valid(arena) or RunState.hp <= 0.0:
		return

	if not _spawn_queue.is_empty():
		if arena.get_enemy_count() >= MAX_ACTIVE_ENEMIES:
			return
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = _spawn_interval
			var enemy_id: String = _spawn_queue.pop_back()
			_spawn_enemy(enemy_id)
	else:
		var remaining: int = arena.get_enemy_count()
		if remaining <= 0 and not _boss_alive:
			_wave_active = false
			wave_cleared.emit(get_node("/root/RunState").wave)


func _spawn_enemy(enemy_id: String) -> void:
	var enemy := (load(ENEMY_SCENE_PATH) as PackedScene).instantiate()
	enemy.setup(enemy_id, get_node("/root/RunState").wave, arena)
	enemy.global_position = arena.get_safe_spawn_position()
	arena.add_enemy(enemy)


func _spawn_boss(wave_num: int) -> void:
	var bdata: Dictionary = get_node("/root/GameData").get_boss_for_wave(wave_num)
	var boss := (load(BOSS_SCENE_PATH) as PackedScene).instantiate()
	boss.setup(bdata, wave_num, arena)
	boss.global_position = arena.get_safe_spawn_position()
	boss.tree_exited.connect(func(): _boss_alive = false)
	_boss_alive = true
	arena.add_enemy(boss)
	boss_spawned.emit(boss, bdata)


func get_remaining_estimate() -> int:
	if arena == null:
		return _spawn_queue.size()
	return _spawn_queue.size() + arena.get_enemy_count()
