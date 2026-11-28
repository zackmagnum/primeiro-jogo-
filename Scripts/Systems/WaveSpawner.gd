class_name WaveSpawner
extends Node
## Controla a cadência de ondas, escalada de dificuldade, composição de inimigos
## e surgimento de chefes a cada 5 ondas.

signal wave_cleared(wave_num: int)
signal boss_spawned(boss_node: Node2D, boss_data: Dictionary)

const ENEMY_SCENE_PATH := "res://Scenes/Gameplay/Enemy.tscn"
const BOSS_SCENE_PATH := "res://Scenes/Gameplay/Boss.tscn"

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
	if wave_num >= 3:
		available.append("armored_golem")
	if wave_num >= 4:
		available.append("void_wisp")

	for i in total_count:
		var pick := str(available[randi() % available.size()])
		# Mais golems e magos em ondas avançadas
		if wave_num >= 5 and randf() < 0.25:
			pick = "armored_golem" if randf() < 0.5 else "void_wisp"
		_spawn_queue.append(pick)

	_total_in_wave = _spawn_queue.size()
	_spawn_timer = 0.4

	if wave_num % 5 == 0:
		_spawn_boss(wave_num)
		_total_in_wave += 1


func _process(delta: float) -> void:
	if not _wave_active or arena == null:
		return

	if not _spawn_queue.is_empty():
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
