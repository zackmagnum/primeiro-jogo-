extends Node2D
## Arena de combate principal: mapa ampliado (3200x2240), ambientação de 5 biomas
## (Floresta, Nuvens, Vale em Chamas, Santuário das Sakuras, Cidadela),
## grade espacial 2D de alta performance, sistema de combo e gerenciamento de entidades.

const PLAYER_SCENE := preload("res://Scenes/Gameplay/Player.tscn")
const TEXT_SCENE := preload("res://Scenes/Gameplay/FloatingText.tscn")
const ARENA_RECT := Rect2(0, 0, 3200, 2240)

const GRID_CELL_SIZE := 160.0
const INV_GRID_CELL := 1.0 / GRID_CELL_SIZE
const MAX_ACTIVE_VFX := 46
const MAX_ACTIVE_TEXTS := 36
const MAX_IDLE_PICKUPS := 95

@onready var floor_layer: Node2D = $FloorLayer
@onready var floor_sprite: TextureRect = $FloorLayer/FloorPattern
@onready var border_visual: Line2D = $FloorLayer/ArenaBorder
@onready var entities_layer: Node2D = $EntitiesLayer
@onready var hud: CanvasLayer = $HUD

var player: CharacterBody2D
var wave_spawner: WaveSpawner
var _transitioning: bool = false
var _drifting_clouds: Array[ColorRect] = []

# Estruturas otimizadas para suportar hordas de até 96 monstros a 60 FPS
var _active_enemies: Array[Node2D] = []
var _spatial_grid: Dictionary = {} # Vector2i -> Array[Node2D]
var _active_pickups: Array[Node2D] = []
var _active_vfx_count: int = 0
var _active_text_count: int = 0

# Sistema de Combo de Abates
var combo_count: int = 0
var _combo_timer: float = 0.0
var _combo_milestone: int = 0


func _ready() -> void:
	get_tree().paused = false
	RunState.temp_damage_bonus = 0.0
	_setup_map_visuals()
	_spawn_player()
	_attach_biome_weather()
	_setup_wave_spawner()

	if RunState.wave % 5 == 0:
		AudioManager.play_music("boss")
	else:
		AudioManager.play_music("battle")

	AudioManager.play_sfx("wave_start", 0.04, 0.0)
	hud.bind_arena(self, player, wave_spawner)
	hud.show_wave_banner(RunState.wave, RunState.wave % 5 == 0)
	wave_spawner.start_wave(RunState.wave)


func _physics_process(_delta: float) -> void:
	_rebuild_spatial_grid()


func _process(delta: float) -> void:
	for puff in _drifting_clouds:
		if is_instance_valid(puff):
			puff.position.x += 22.0 * delta
			if puff.position.x > ARENA_RECT.size.x + 140.0:
				puff.position.x = -260.0

	if combo_count > 0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo_count = 0
			_combo_milestone = 0
			if hud != null and hud.has_method("update_combo"):
				hud.update_combo(0)


func _rebuild_spatial_grid() -> void:
	_spatial_grid.clear()
	var write_idx := 0
	for i in _active_enemies.size():
		var e: Node2D = _active_enemies[i]
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		_active_enemies[write_idx] = e
		write_idx += 1
		var p := e.global_position
		var cell := Vector2i(int(floorf(p.x * INV_GRID_CELL)), int(floorf(p.y * INV_GRID_CELL)))
		if not _spatial_grid.has(cell):
			_spatial_grid[cell] = [e]
		else:
			(_spatial_grid[cell] as Array).append(e)
	if write_idx < _active_enemies.size():
		_active_enemies.resize(write_idx)


func _setup_map_visuals() -> void:
	var map_data: Dictionary = GameData.MAPS.get(RunState.map_id, GameData.MAPS["forest"])
	RenderingServer.set_default_clear_color(map_data["bg_tint"])
	var tex := load(str(map_data["tile"])) as Texture2D
	if tex != null:
		floor_sprite.texture = tex
	floor_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_sprite.position = ARENA_RECT.position
	floor_sprite.size = ARENA_RECT.size

	var col: Color = map_data["border_color"]
	border_visual.default_color = col
	border_visual.width = 10.0
	border_visual.points = PackedVector2Array([
		Vector2(0, 0),
		Vector2(ARENA_RECT.size.x, 0),
		Vector2(ARENA_RECT.size.x, ARENA_RECT.size.y),
		Vector2(0, ARENA_RECT.size.y),
		Vector2(0, 0),
	])

	# Moldura externa de glow sutil na borda da arena
	var outer_border := Line2D.new()
	outer_border.default_color = Color(col.r, col.g, col.b, 0.28)
	outer_border.width = 24.0
	outer_border.points = border_visual.points
	floor_layer.add_child(outer_border)

	_spawn_biome_details(str(map_data["id"]), int(map_data.get("prop_col", 0)))


func _spawn_biome_details(map_id: String, prop_col: int) -> void:
	var props_tex := load("res://Sprites/Tiles/map_props.png") as Texture2D
	var prop_variants: Array[AtlasTexture] = []
	if props_tex != null:
		var cell_w := 64 if props_tex.get_width() >= 256 else 32
		var rows := maxi(1, int(props_tex.get_height() / cell_w))
		for r in rows:
			var atlas := AtlasTexture.new()
			atlas.atlas = props_tex
			atlas.region = Rect2(prop_col * cell_w, r * cell_w, cell_w, cell_w)
			prop_variants.append(atlas)

	var rng := RandomNumberGenerator.new()
	rng.seed = map_id.hash()
	var center := ARENA_RECT.size * 0.5

	# Nuvens flutuantes no bioma Reino nas Nuvens
	if map_id == "clouds":
		for i in 22:
			var puff := ColorRect.new()
			puff.size = Vector2(rng.randf_range(160.0, 320.0), rng.randf_range(44.0, 82.0))
			puff.position = Vector2(rng.randf_range(0.0, ARENA_RECT.size.x), rng.randf_range(40.0, ARENA_RECT.size.y - 100.0))
			puff.color = Color(1.0, 1.0, 1.0, rng.randf_range(0.14, 0.28))
			floor_layer.add_child(puff)
			_drifting_clouds.append(puff)

	# Manchas de luz ambiente / brasas / runas no chão
	for i in 28:
		var patch := ColorRect.new()
		var sz := rng.randf_range(70.0, 150.0)
		patch.size = Vector2(sz, sz * 0.65)
		patch.position = Vector2(rng.randf_range(100.0, ARENA_RECT.size.x - 220.0), rng.randf_range(100.0, ARENA_RECT.size.y - 180.0))
		match map_id:
			"forest":
				patch.color = Color(0.55, 0.95, 0.45, 0.09)
			"clouds":
				patch.color = Color(1.0, 0.96, 0.72, 0.13)
			"inferno":
				patch.color = Color(1.0, 0.34, 0.08, 0.18)
			"shrine":
				patch.color = Color(1.0, 0.56, 0.78, 0.10)
			_:
				patch.color = Color(0.75, 0.35, 1.0, 0.12)
		floor_layer.add_child(patch)

	# Props decorativos variados (3 tipos por bioma) com sombra e partículas com culling de tela
	var prop_count := 58
	var is_hd_prop := (props_tex != null and props_tex.get_width() >= 256)
	for i in prop_count:
		var pos := Vector2(
			rng.randf_range(90.0, ARENA_RECT.size.x - 90.0),
			rng.randf_range(90.0, ARENA_RECT.size.y - 90.0)
		)
		if pos.distance_to(center) < 230.0:
			continue

		var holder := Node2D.new()
		holder.position = pos
		entities_layer.add_child(holder)

		var shadow := Polygon2D.new()
		shadow.polygon = PackedVector2Array([
			Vector2(-28, 18), Vector2(0, 9), Vector2(28, 18), Vector2(0, 27)
		])
		shadow.color = Color(0.04, 0.02, 0.08, 0.42)
		holder.add_child(shadow)

		var variant_idx := 0
		if not prop_variants.is_empty():
			variant_idx = rng.randi() % prop_variants.size()
			var spr := Sprite2D.new()
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.texture = prop_variants[variant_idx]
			var sc := rng.randf_range(1.25, 1.65) if is_hd_prop else rng.randf_range(2.3, 3.0)
			spr.scale = Vector2(sc, sc)
			spr.position = Vector2(0, -18)
			holder.add_child(spr)

		# No Vale em Chamas, apenas braseiros (variant 0) emitem fogo vivo, com culling automático fora da câmera!
		if map_id == "inferno" and variant_idx == 0:
			var enabler := VisibleOnScreenEnabler2D.new()
			enabler.rect = Rect2(-64, -96, 128, 128)
			holder.add_child(enabler)

			var fire := CPUParticles2D.new()
			fire.position = Vector2(0, -28)
			fire.amount = 10
			fire.lifetime = 0.7
			fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			fire.emission_sphere_radius = 12.0
			fire.direction = Vector2(0, -1)
			fire.spread = 28.0
			fire.gravity = Vector2(0, -35)
			fire.initial_velocity_min = 30.0
			fire.initial_velocity_max = 70.0
			fire.scale_amount_min = 3.5
			fire.scale_amount_max = 7.0
			fire.color = Color(1.0, 0.52, 0.14, 0.85)
			enabler.add_child(fire)


func _attach_biome_weather() -> void:
	if not is_instance_valid(player):
		return
	var map_id := RunState.map_id
	var weather := CPUParticles2D.new()
	weather.local_coords = false
	weather.amount = 54 if map_id == "inferno" else 42
	weather.lifetime = 3.2 if map_id == "inferno" else 5.0
	weather.preprocess = 2.0
	weather.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	weather.emission_rect_extents = Vector2(720, 440)
	weather.z_index = 15

	match map_id:
		"forest":
			weather.direction = Vector2(-0.35, 1.0)
			weather.spread = 35.0
			weather.gravity = Vector2(8, 10)
			weather.initial_velocity_min = 24.0
			weather.initial_velocity_max = 56.0
			weather.scale_amount_min = 3.0
			weather.scale_amount_max = 6.0
			weather.color = Color("#A5D6A7")
		"clouds":
			weather.direction = Vector2(1.0, 0.1)
			weather.spread = 20.0
			weather.gravity = Vector2(6, -4)
			weather.initial_velocity_min = 35.0
			weather.initial_velocity_max = 75.0
			weather.scale_amount_min = 3.5
			weather.scale_amount_max = 7.0
			weather.color = Color(1.0, 1.0, 1.0, 0.65)
		"inferno":
			weather.direction = Vector2(0.15, -1.0)
			weather.spread = 32.0
			weather.gravity = Vector2(0, -28)
			weather.initial_velocity_min = 45.0
			weather.initial_velocity_max = 115.0
			weather.scale_amount_min = 3.0
			weather.scale_amount_max = 6.5
			weather.color = Color("#FF7043")
		"shrine":
			weather.direction = Vector2(-0.55, 0.85)
			weather.spread = 28.0
			weather.gravity = Vector2(-10, 12)
			weather.initial_velocity_min = 28.0
			weather.initial_velocity_max = 64.0
			weather.scale_amount_min = 3.5
			weather.scale_amount_max = 6.5
			weather.color = Color("#FF9EC4")
		_:
			weather.direction = Vector2(0.0, -1.0)
			weather.spread = 180.0
			weather.gravity = Vector2.ZERO
			weather.initial_velocity_min = 12.0
			weather.initial_velocity_max = 32.0
			weather.scale_amount_min = 2.5
			weather.scale_amount_max = 5.0
			weather.color = Color("#EA80FC")

	var w_grad := Gradient.new()
	var wc := weather.color
	w_grad.colors = PackedColorArray([
		Color(wc.r, wc.g, wc.b, 0.0),
		Color(wc.r, wc.g, wc.b, 0.85),
		Color(wc.r, wc.g, wc.b, 0.0),
	])
	w_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	weather.color_ramp = w_grad
	if map_id in ["inferno", "citadel", "clouds"]:
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		weather.material = add_mat

	player.add_child(weather)


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.global_position = ARENA_RECT.size * 0.5
	player.arena = self
	entities_layer.add_child(player)
	player.set_camera_limits(Rect2(-120, -120, ARENA_RECT.size.x + 240, ARENA_RECT.size.y + 240))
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
	entities_layer.add_child(node)


func add_enemy(node: Node) -> void:
	entities_layer.add_child(node)
	if node is Node2D:
		_active_enemies.append(node as Node2D)


func unregister_enemy(node: Node2D) -> void:
	var idx := _active_enemies.find(node)
	if idx != -1:
		_active_enemies.remove_at(idx)


func add_pickup(node: Node2D) -> void:
	entities_layer.add_child(node)
	_active_pickups.append(node)
	# Mantém o chão fluido mesmo com grandes hordas: magnetiza os orbes mais antigos ao atingir o teto
	if _active_pickups.size() > MAX_IDLE_PICKUPS:
		var cleaned: Array[Node2D] = []
		for pk in _active_pickups:
			if is_instance_valid(pk) and not pk.is_queued_for_deletion():
				cleaned.append(pk)
		_active_pickups = cleaned
		if _active_pickups.size() > MAX_IDLE_PICKUPS:
			var excess := _active_pickups.size() - MAX_IDLE_PICKUPS
			for i in mini(excess + 8, _active_pickups.size()):
				var old_pk: Node2D = _active_pickups[i]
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
			spawn_floating_text(player.global_position + Vector2(0, -44), "COMBO %dx! +%d Moedas" % [combo_count, bonus_coins], Color("#FFD740"), true)


func can_spawn_vfx(style: String) -> bool:
	if style in ["nova", "sky_beam", "line_slash", "lightning"]:
		return _active_vfx_count < MAX_ACTIVE_VFX + 12
	return _active_vfx_count < MAX_ACTIVE_VFX


func track_vfx(node: Node) -> void:
	_active_vfx_count += 1
	node.tree_exited.connect(func(): _active_vfx_count = maxi(0, _active_vfx_count - 1))


func is_under_vfx_load() -> bool:
	return _active_vfx_count >= 26


func clamp_to_arena(pos: Vector2) -> Vector2:
	return Vector2(
		clampf(pos.x, 32.0, ARENA_RECT.size.x - 32.0),
		clampf(pos.y, 32.0, ARENA_RECT.size.y - 32.0)
	)


func get_safe_spawn_position() -> Vector2:
	var p_pos := player.global_position if is_instance_valid(player) else ARENA_RECT.size * 0.5
	for _attempt in 12:
		var ang := randf() * TAU
		var dist := randf_range(420.0, 640.0)
		var candidate := clamp_to_arena(p_pos + Vector2.RIGHT.rotated(ang) * dist)
		if candidate.distance_squared_to(p_pos) >= 340.0 * 340.0:
			return candidate
	var inward := (ARENA_RECT.get_center() - p_pos).normalized()
	if inward.is_zero_approx():
		inward = Vector2.RIGHT
	return clamp_to_arena(p_pos + inward * 450.0)


func get_all_enemies() -> Array[Node2D]:
	return _active_enemies


func get_enemy_count() -> int:
	return _active_enemies.size()


func get_enemies_in_radius(origin: Vector2, radius: float) -> Array[Node2D]:
	var res: Array[Node2D] = []
	if _active_enemies.is_empty():
		return res
	var r_sq := radius * radius
	if _spatial_grid.is_empty():
		for e in _active_enemies:
			if is_instance_valid(e) and e.global_position.distance_squared_to(origin) <= r_sq:
				res.append(e)
		return res

	var min_x := int(floorf((origin.x - radius) * INV_GRID_CELL))
	var max_x := int(floorf((origin.x + radius) * INV_GRID_CELL))
	var min_y := int(floorf((origin.y - radius) * INV_GRID_CELL))
	var max_y := int(floorf((origin.y + radius) * INV_GRID_CELL))
	for gx in range(min_x, max_x + 1):
		for gy in range(min_y, max_y + 1):
			var bucket: Variant = _spatial_grid.get(Vector2i(gx, gy))
			if bucket == null:
				continue
			for e in bucket:
				if is_instance_valid(e) and (e as Node2D).global_position.distance_squared_to(origin) <= r_sq:
					res.append(e as Node2D)
	return res


func get_nearest_enemy(origin: Vector2, max_range: float = 9999.0) -> Node2D:
	if _active_enemies.is_empty():
		return null
	var best: Node2D = null
	var best_sq := max_range * max_range

	if not _spatial_grid.is_empty() and max_range <= 720.0:
		var min_x := int(floorf((origin.x - max_range) * INV_GRID_CELL))
		var max_x := int(floorf((origin.x + max_range) * INV_GRID_CELL))
		var min_y := int(floorf((origin.y - max_range) * INV_GRID_CELL))
		var max_y := int(floorf((origin.y + max_range) * INV_GRID_CELL))
		for gx in range(min_x, max_x + 1):
			for gy in range(min_y, max_y + 1):
				var bucket: Variant = _spatial_grid.get(Vector2i(gx, gy))
				if bucket == null:
					continue
				for e in bucket:
					if is_instance_valid(e):
						var d_sq := (e as Node2D).global_position.distance_squared_to(origin)
						if d_sq < best_sq:
							best_sq = d_sq
							best = e as Node2D
		return best

	for e in _active_enemies:
		if is_instance_valid(e):
			var d_sq := e.global_position.distance_squared_to(origin)
			if d_sq < best_sq:
				best_sq = d_sq
				best = e
	return best


func get_enemies_sorted_by_distance(origin: Vector2, max_range: float) -> Array[Node2D]:
	var list := get_enemies_in_radius(origin, max_range)
	list.sort_custom(func(a: Node2D, b: Node2D):
		return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin)
	)
	return list


func spawn_floating_text(pos: Vector2, text_str: String, col: Color = Color.WHITE, is_big: bool = false) -> void:
	if not is_big and _active_text_count >= MAX_ACTIVE_TEXTS:
		return
	var ft := TEXT_SCENE.instantiate()
	ft.global_position = pos
	entities_layer.add_child(ft)
	_active_text_count += 1
	ft.tree_exited.connect(func(): _active_text_count = maxi(0, _active_text_count - 1))
	ft.setup(text_str, col, is_big)


func _on_boss_spawned(boss_node: Node2D, boss_data: Dictionary) -> void:
	AudioManager.play_sfx("boss_warning", 0.0, 2.0)
	hud.bind_boss(boss_node, boss_data)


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
	player.grant_invulnerability(2.0)
	AudioManager.play_sfx("wave_start", 0.02, 0.0)

	for pk in get_tree().get_nodes_in_group("pickups"):
		if is_instance_valid(pk):
			pk.set("_magnetized", true)

	hud.show_wave_clear_banner(wave_num)
	await get_tree().create_timer(1.25, false).timeout

	for pk in get_tree().get_nodes_in_group("pickups"):
		if is_instance_valid(pk) and not pk.is_queued_for_deletion():
			pk.collect_now()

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
	RunState.finalize_run(false)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/UI/ResultScreen.tscn")
