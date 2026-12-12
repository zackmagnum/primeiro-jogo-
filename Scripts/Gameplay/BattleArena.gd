extends Node3D
## Arena de combate 3D: monta o bioma, câmera dinâmica com tremor, grade espacial para hordas,
## colisão com o cenário, sistema de combo, hit-stop e fluxo de ondas.

const PLAYER_SCENE := preload("res://Scenes/Gameplay/Player.tscn")

const GRID_CELL := 4.0
const INV_GRID_CELL := 1.0 / GRID_CELL
const MAX_ACTIVE_VFX := 60
const MAX_IDLE_PICKUPS := 110

@onready var hud: CanvasLayer = $HUD

var entities: Node3D
var camera: Camera3D
var overlay: Control
var player: Node3D
var wave_spawner: WaveSpawner
var high_quality: bool = true

var _transitioning: bool = false
var _weather: CPUParticles3D

var _active_enemies: Array[Node3D] = []
var _spatial_grid: Dictionary = {}
var _occupied_buckets: Array[Array] = []
var _active_pickups: Array[Node3D] = []
var _active_vfx_count: int = 0

var _obstacles: Array[Vector3] = []
var _obs_grid: Dictionary = {}

var _cam_focus: Vector3 = Vector3.ZERO
var _cam_offset: Vector3 = Vector3(0, 17.5, 12.5)
var _shake: float = 0.0
var _hitstop_active: bool = false
var _zoom: float = 1.0

var combo_count: int = 0
var _combo_timer: float = 0.0
var _combo_milestone: int = 0


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	RunState.temp_damage_bonus = 0.0
	high_quality = SaveManager.is_high_quality()
	get_viewport().msaa_3d = Viewport.MSAA_2X if high_quality else Viewport.MSAA_DISABLED

	var built := ArenaBuilder.build(self, RunState.map_id, high_quality)
	_obstacles = built["obstacles"]
	_weather = built["weather"]
	_build_obstacle_grid()

	entities = Node3D.new()
	entities.name = "Entities"
	add_child(entities)

	camera = Camera3D.new()
	camera.fov = 42.0
	camera.far = 260.0
	add_child(camera)
	camera.current = true

	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 0
	add_child(overlay_layer)
	overlay = CombatOverlay.new()
	overlay.arena = self
	overlay_layer.add_child(overlay)

	_spawn_player()
	_setup_wave_spawner()
	get_viewport().size_changed.connect(_update_camera_framing)
	_update_camera_framing()
	_cam_focus = player.global_position
	_update_camera(1.0)

	if RunState.wave % 5 == 0:
		AudioManager.play_music("boss")
	else:
		AudioManager.play_music("battle")

	AudioManager.play_sfx("wave_start", 0.04, 0.0)
	hud.bind_arena(self, player, wave_spawner)
	hud.show_wave_banner(RunState.wave, RunState.wave % 5 == 0)
	wave_spawner.start_wave(RunState.wave)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED


func _physics_process(_delta: float) -> void:
	_rebuild_spatial_grid()


func _process(delta: float) -> void:
	_update_camera(delta)
	if _weather != null and is_instance_valid(player):
		_weather.global_position = player.global_position + Vector3(0, 3.0, -2.0)

	if combo_count > 0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo_count = 0
			_combo_milestone = 0
			if hud != null and hud.has_method("update_combo"):
				hud.update_combo(0)


# ---------------------------------------------------------------------------
# Câmera
# ---------------------------------------------------------------------------

func _update_camera_framing() -> void:
	var vp := get_viewport().get_visible_rect().size
	var portrait := vp.y > vp.x
	if portrait:
		_cam_offset = Vector3(0, 23.0, 13.0)
		camera.fov = 48.0
	elif SaveManager.should_show_touch_controls():
		_cam_offset = Vector3(0, 19.5, 13.0)
		camera.fov = 44.0
	else:
		_cam_offset = Vector3(0, 16.2, 11.4)
		camera.fov = 42.0
	camera.position = _cam_focus + _cam_offset * _zoom
	camera.look_at(_cam_focus, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	# Roda do mouse ajusta o zoom da câmera.
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = clampf(_zoom - 0.07, 0.75, 1.3)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = clampf(_zoom + 0.07, 0.75, 1.3)


func _update_camera(delta: float) -> void:
	if camera == null:
		return
	var target := _cam_focus
	if is_instance_valid(player):
		target = player.global_position
		var aim: Vector3 = player.aim_dir
		var vel: Vector3 = player.velocity
		target += aim * 1.2 + vel * 0.12
	var half := GameConst.ARENA_HALF
	target.x = clampf(target.x, -half.x + 7.0, half.x - 7.0)
	target.z = clampf(target.z, -half.y + 2.0, half.y - 4.0)
	target.y = 0.0
	_cam_focus = _cam_focus.lerp(target, 1.0 - exp(-delta * 5.5))
	camera.global_position = _cam_focus + _cam_offset * _zoom
	if _shake > 0.01 and bool(SaveManager.get_option("screen_shake", true)):
		camera.h_offset = randf_range(-_shake, _shake)
		camera.v_offset = randf_range(-_shake, _shake)
		_shake = lerpf(_shake, 0.0, minf(1.0, delta * 10.0))
	else:
		_shake = 0.0
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func add_screen_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Pausa dramática curta (impactos fortes, abates de elite, chefe).
func hit_stop(duration: float = 0.06, slow_scale: float = 0.08) -> void:
	if _hitstop_active or get_tree().paused:
		return
	_hitstop_active = true
	Engine.time_scale = slow_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


func get_mouse_ground_point() -> Variant:
	if camera == null:
		return null
	var mp := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mp)
	var normal := camera.project_ray_normal(mp)
	if absf(normal.y) < 0.0001:
		return null
	var t := -origin.y / normal.y
	if t < 0.0:
		return null
	return origin + normal * t


# ---------------------------------------------------------------------------
# Grade espacial e colisão
# ---------------------------------------------------------------------------

func _rebuild_spatial_grid() -> void:
	# A arena é limitada. Reutilize as listas das células visitadas e limpe
	# apenas as que receberam monstros no último passo da física.
	for bucket in _occupied_buckets:
		bucket.clear()
	_occupied_buckets.clear()
	var write_idx := 0
	for i in _active_enemies.size():
		var e: Node3D = _active_enemies[i]
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		if i != write_idx:
			_active_enemies[write_idx] = e
		write_idx += 1
		var p := e.global_position
		var cell := Vector2i(int(floorf(p.x * INV_GRID_CELL)), int(floorf(p.z * INV_GRID_CELL)))
		var bucket: Variant = _spatial_grid.get(cell)
		if bucket == null:
			bucket = []
			_spatial_grid[cell] = bucket
		if (bucket as Array).is_empty():
			_occupied_buckets.append(bucket)
		(bucket as Array).append(e)
	if write_idx < _active_enemies.size():
		_active_enemies.resize(write_idx)


func _build_obstacle_grid() -> void:
	_obs_grid.clear()
	for i in _obstacles.size():
		var o := _obstacles[i]
		var r := o.z + 1.0
		for gx in range(int(floorf((o.x - r) * INV_GRID_CELL)), int(floorf((o.x + r) * INV_GRID_CELL)) + 1):
			for gz in range(int(floorf((o.y - r) * INV_GRID_CELL)), int(floorf((o.y + r) * INV_GRID_CELL)) + 1):
				var cell := Vector2i(gx, gz)
				if not _obs_grid.has(cell):
					_obs_grid[cell] = []
				(_obs_grid[cell] as Array).append(i)


func resolve_obstacles(pos: Vector3, radius: float) -> Vector3:
	var cell := Vector2i(int(floorf(pos.x * INV_GRID_CELL)), int(floorf(pos.z * INV_GRID_CELL)))
	var bucket: Variant = _obs_grid.get(cell)
	if bucket == null:
		return pos
	for i in bucket:
		var o := _obstacles[i]
		var dx := pos.x - o.x
		var dz := pos.z - o.y
		var min_d := o.z + radius
		var d_sq := dx * dx + dz * dz
		if d_sq < min_d * min_d:
			var d := sqrt(d_sq)
			if d < 0.001:
				dx = 1.0
				dz = 0.0
				d = 1.0
			pos.x = o.x + dx / d * min_d
			pos.z = o.y + dz / d * min_d
	return pos


## Empurrão de separação entre monstros (evita que se empilhem).
func get_separation(pos: Vector3, radius: float, self_node: Node3D) -> Vector3:
	var push := Vector3.ZERO
	var cx := int(floorf(pos.x * INV_GRID_CELL))
	var cz := int(floorf(pos.z * INV_GRID_CELL))
	for gx in range(cx - 1, cx + 2):
		for gz in range(cz - 1, cz + 2):
			var bucket: Variant = _spatial_grid.get(Vector2i(gx, gz))
			if bucket == null:
				continue
			for e in bucket:
				if e == self_node or not is_instance_valid(e):
					continue
				var op: Vector3 = e.global_position
				var dx := pos.x - op.x
				var dz := pos.z - op.z
				var min_d: float = radius + float(e.hit_radius)
				var d_sq := dx * dx + dz * dz
				if d_sq < min_d * min_d and d_sq > 0.000001:
					var d := sqrt(d_sq)
					var k := (min_d - d) / min_d
					push.x += dx / d * k
					push.z += dz / d * k
	return push


func clamp_to_arena(pos: Vector3) -> Vector3:
	var half := GameConst.ARENA_HALF
	return Vector3(clampf(pos.x, -half.x + 0.8, half.x - 0.8), pos.y, clampf(pos.z, -half.y + 0.8, half.y - 0.8))


func get_safe_spawn_position() -> Vector3:
	var p_pos := player.global_position if is_instance_valid(player) else Vector3.ZERO
	for _attempt in 14:
		var ang := randf() * TAU
		var dist := randf_range(11.0, 16.5)
		var candidate := clamp_to_arena(p_pos + GameConst.dir_from_angle(ang) * dist)
		candidate = resolve_obstacles(candidate, 0.6)
		if GameConst.flat(candidate - p_pos).length() >= 8.5:
			return candidate
	var inward := -GameConst.flat(p_pos).normalized()
	if inward.length_squared() < 0.01:
		inward = Vector3.RIGHT
	return clamp_to_arena(p_pos + inward * 11.0)


# ---------------------------------------------------------------------------
# Entidades
# ---------------------------------------------------------------------------

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3.ZERO
	player.arena = self
	entities.add_child(player)
	player.died.connect(_on_player_died)
	player.leveled_up.connect(_on_player_leveled_up)


func _setup_wave_spawner() -> void:
	wave_spawner = WaveSpawner.new()
	wave_spawner.arena = self
	add_child(wave_spawner)
	wave_spawner.wave_cleared.connect(_on_wave_cleared)
	wave_spawner.boss_spawned.connect(_on_boss_spawned)
	wave_spawner.horde_surge.connect(_on_horde_surge)


func add_entity(node: Node) -> void:
	entities.add_child(node)


func add_enemy(node: Node3D) -> void:
	entities.add_child(node)
	_active_enemies.append(node)


func unregister_enemy(node: Node3D) -> void:
	var idx := _active_enemies.find(node)
	if idx != -1:
		_active_enemies.remove_at(idx)


func add_pickup(node: Node3D) -> void:
	entities.add_child(node)
	_active_pickups.append(node)
	if _active_pickups.size() > MAX_IDLE_PICKUPS:
		var cleaned: Array[Node3D] = []
		for pk in _active_pickups:
			if is_instance_valid(pk) and not pk.is_queued_for_deletion():
				cleaned.append(pk)
		_active_pickups = cleaned
		if _active_pickups.size() > MAX_IDLE_PICKUPS:
			var excess := _active_pickups.size() - MAX_IDLE_PICKUPS
			for i in mini(excess + 8, _active_pickups.size()):
				var old_pk: Node3D = _active_pickups[i]
				if is_instance_valid(old_pk):
					old_pk.set("_magnetized", true)


func register_kill_combo(is_elite: bool = false) -> void:
	combo_count += 3 if is_elite else 1
	_combo_timer = 3.2
	if hud != null and hud.has_method("update_combo"):
		hud.update_combo(combo_count)
	var next_ms := int(combo_count / 20)
	if next_ms > _combo_milestone and combo_count >= 20:
		_combo_milestone = next_ms
		var bonus_coins := 5 * next_ms
		RunState.run_coins += bonus_coins
		if is_instance_valid(player):
			spawn_floating_text(player.global_position + Vector3(0, 2.6, 0), "COMBO %dx! +%d Moedas" % [combo_count, bonus_coins], Color("#FFD740"), true)


func can_spawn_vfx(style: String) -> bool:
	if style in ["nova", "sky_beam", "line_slash", "lightning", "slash"]:
		return _active_vfx_count < MAX_ACTIVE_VFX + 14
	return _active_vfx_count < MAX_ACTIVE_VFX


func track_vfx(node: Node) -> void:
	_active_vfx_count += 1
	node.tree_exited.connect(func(): _active_vfx_count = maxi(0, _active_vfx_count - 1))


func is_under_vfx_load() -> bool:
	return _active_vfx_count >= (34 if high_quality else 12)


func get_all_enemies() -> Array[Node3D]:
	return _active_enemies


func get_enemy_count() -> int:
	return _active_enemies.size()


func get_enemies_in_radius(origin: Vector3, radius: float, res: Array[Node3D] = []) -> Array[Node3D]:
	res.clear()
	if _active_enemies.is_empty():
		return res
	var r_sq := radius * radius
	if _occupied_buckets.is_empty():
		for e in _active_enemies:
			if is_instance_valid(e):
				var d := e.global_position - origin
				if d.x * d.x + d.z * d.z <= r_sq:
					res.append(e)
		return res
	var min_x := int(floorf((origin.x - radius) * INV_GRID_CELL))
	var max_x := int(floorf((origin.x + radius) * INV_GRID_CELL))
	var min_z := int(floorf((origin.z - radius) * INV_GRID_CELL))
	var max_z := int(floorf((origin.z + radius) * INV_GRID_CELL))
	for gx in range(min_x, max_x + 1):
		for gz in range(min_z, max_z + 1):
			var bucket: Variant = _spatial_grid.get(Vector2i(gx, gz))
			if bucket == null:
				continue
			for e in bucket:
				if is_instance_valid(e):
					var d: Vector3 = (e as Node3D).global_position - origin
					if d.x * d.x + d.z * d.z <= r_sq:
						res.append(e as Node3D)
	return res


func get_nearest_enemy(origin: Vector3, max_range: float = 999.0) -> Node3D:
	if _active_enemies.is_empty():
		return null
	var best: Node3D = null
	var best_sq := max_range * max_range
	for e in _active_enemies:
		if is_instance_valid(e) and not e.spawning:
			var d := e.global_position - origin
			var d_sq := d.x * d.x + d.z * d.z
			if d_sq < best_sq:
				best_sq = d_sq
				best = e
	return best


func get_enemies_sorted_by_distance(origin: Vector3, max_range: float) -> Array[Node3D]:
	var list := get_enemies_in_radius(origin, max_range)
	list.sort_custom(func(a: Node3D, b: Node3D):
		return GameConst.flat(a.global_position - origin).length_squared() < GameConst.flat(b.global_position - origin).length_squared()
	)
	return list


func spawn_floating_text(pos: Vector3, text_str: String, col: Color = Color.WHITE, is_big: bool = false) -> void:
	if overlay != null:
		overlay.add_text(pos, text_str, col, is_big)


# ---------------------------------------------------------------------------
# Fluxo da onda
# ---------------------------------------------------------------------------

func _on_boss_spawned(boss_node: Node3D, boss_data: Dictionary) -> void:
	AudioManager.play_sfx("boss_warning", 0.0, 2.0)
	hud.bind_boss(boss_node, boss_data)
	if overlay != null:
		overlay.boss = boss_node


func _on_horde_surge(surge_count: int) -> void:
	AudioManager.play_sfx("boss_warning", 0.08, -3.0)
	if hud != null and hud.has_method("show_horde_surge_banner"):
		hud.show_horde_surge_banner(surge_count)


func _on_player_leveled_up(_new_level: int) -> void:
	if _transitioning or RunState.hp <= 0.0:
		return
	hud.open_level_up_modal()


func _on_wave_cleared(wave_num: int) -> void:
	if _transitioning or RunState.hp <= 0.0:
		return
	_transitioning = true
	player.grant_invulnerability(3.0)
	AudioManager.play_sfx("wave_start", 0.02, 0.0)
	SkillExecutor.spawn_vfx(self, player.global_position, Color("#69F0AE"), 6.0, "nova")

	for pk in get_tree().get_nodes_in_group("pickups"):
		if is_instance_valid(pk):
			pk.set("_magnetized", true)

	hud.show_wave_clear_banner(wave_num)
	await get_tree().create_timer(1.4, false).timeout

	for pk in get_tree().get_nodes_in_group("pickups"):
		if is_instance_valid(pk) and not pk.is_queued_for_deletion():
			pk.collect_now()

	Engine.time_scale = 1.0
	if not RunState.endless_mode and wave_num >= RunState.max_waves:
		RunState.finalize_run(true)
		get_tree().paused = false
		get_tree().change_scene_to_file("res://Scenes/UI/ResultScreen.tscn")
	else:
		RunState.wave += 1
		get_tree().paused = false
		get_tree().change_scene_to_file("res://Scenes/UI/WaveUpgradeScreen.tscn")


func _on_player_died() -> void:
	if _transitioning:
		return
	_transitioning = true
	Engine.time_scale = 1.0
	RunState.finalize_run(false)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/UI/ResultScreen.tscn")
