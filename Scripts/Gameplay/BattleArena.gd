extends Node2D
## Arena de combate principal: constrói o mapa ampliado (3200x2240), ambientação
## de bioma (Floresta, Nuvens, Vale em Chamas, Cidadela), jogador, inimigos e ondas.

const PLAYER_SCENE := preload("res://Scenes/Gameplay/Player.tscn")
const TEXT_SCENE := preload("res://Scenes/Gameplay/FloatingText.tscn")
const ARENA_RECT := Rect2(0, 0, 3200, 2240)

@onready var floor_layer: Node2D = $FloorLayer
@onready var floor_sprite: TextureRect = $FloorLayer/FloorPattern
@onready var border_visual: Line2D = $FloorLayer/ArenaBorder
@onready var entities_layer: Node2D = $EntitiesLayer
@onready var hud: CanvasLayer = $HUD

var player: CharacterBody2D
var wave_spawner: WaveSpawner
var _transitioning: bool = false
var _drifting_clouds: Array[ColorRect] = []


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


func _process(delta: float) -> void:
	for puff in _drifting_clouds:
		if is_instance_valid(puff):
			puff.position.x += 22.0 * delta
			if puff.position.x > ARENA_RECT.size.x + 140.0:
				puff.position.x = -260.0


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
	border_visual.width = 8.0
	border_visual.points = PackedVector2Array([
		Vector2(0, 0),
		Vector2(ARENA_RECT.size.x, 0),
		Vector2(ARENA_RECT.size.x, ARENA_RECT.size.y),
		Vector2(0, ARENA_RECT.size.y),
		Vector2(0, 0),
	])

	_spawn_biome_details(str(map_data["id"]), int(map_data.get("prop_col", 0)))


func _spawn_biome_details(map_id: String, prop_col: int) -> void:
	var props_tex := load("res://Sprites/Tiles/map_props.png") as Texture2D
	var atlas := AtlasTexture.new()
	if props_tex != null:
		atlas.atlas = props_tex
		atlas.region = Rect2(prop_col * 32, 0, 32, 32)

	var rng := RandomNumberGenerator.new()
	rng.seed = map_id.hash()
	var center := ARENA_RECT.size * 0.5

	# Nuvens extras flutuantes para o bioma "Em Cima de Nuvens"
	if map_id == "clouds":
		for i in 22:
			var puff := ColorRect.new()
			puff.size = Vector2(rng.randf_range(160.0, 320.0), rng.randf_range(44.0, 82.0))
			puff.position = Vector2(rng.randf_range(0.0, ARENA_RECT.size.x), rng.randf_range(40.0, ARENA_RECT.size.y - 100.0))
			puff.color = Color(1.0, 1.0, 1.0, rng.randf_range(0.14, 0.28))
			floor_layer.add_child(puff)
			_drifting_clouds.append(puff)

	# Manchas de luz ou brasas no chão dependendo do bioma
	for i in 24:
		var patch := ColorRect.new()
		var sz := rng.randf_range(64.0, 130.0)
		patch.size = Vector2(sz, sz * 0.65)
		patch.position = Vector2(rng.randf_range(100.0, ARENA_RECT.size.x - 220.0), rng.randf_range(100.0, ARENA_RECT.size.y - 180.0))
		match map_id:
			"forest":
				patch.color = Color(0.55, 0.95, 0.45, 0.10)
			"clouds":
				patch.color = Color(1.0, 0.96, 0.72, 0.14)
			"inferno":
				patch.color = Color(1.0, 0.32, 0.08, 0.22)
			_:
				patch.color = Color(0.75, 0.35, 1.0, 0.14)
		floor_layer.add_child(patch)

	# Elementos decorativos do cenário (árvores, pilares celestiais, braseiros em chamas, cristais)
	var prop_count := 54
	for i in prop_count:
		var pos := Vector2(
			rng.randf_range(85.0, ARENA_RECT.size.x - 85.0),
			rng.randf_range(85.0, ARENA_RECT.size.y - 85.0)
		)
		# Mantém o centro livre para o spawn do jogador
		if pos.distance_to(center) < 220.0:
			continue

		var holder := Node2D.new()
		holder.position = pos
		entities_layer.add_child(holder)

		var shadow := Polygon2D.new()
		shadow.polygon = PackedVector2Array([
			Vector2(-24, 18), Vector2(0, 10), Vector2(24, 18), Vector2(0, 26)
		])
		shadow.color = Color(0.05, 0.03, 0.08, 0.38)
		holder.add_child(shadow)

		if props_tex != null:
			var spr := Sprite2D.new()
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.texture = atlas
			var sc := rng.randf_range(2.3, 3.0)
			spr.scale = Vector2(sc, sc)
			spr.position = Vector2(0, -14)
			holder.add_child(spr)

		# No mapa Vale em Chamas, cada braseiro tem fogo vivo subindo!
		if map_id == "inferno":
			var fire := CPUParticles2D.new()
			fire.position = Vector2(0, -24)
			fire.amount = 14
			fire.lifetime = 0.75
			fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			fire.emission_sphere_radius = 12.0
			fire.direction = Vector2(0, -1)
			fire.spread = 28.0
			fire.gravity = Vector2(0, -35)
			fire.initial_velocity_min = 32.0
			fire.initial_velocity_max = 75.0
			fire.scale_amount_min = 4.0
			fire.scale_amount_max = 8.0
			fire.color = Color(1.0, 0.48, 0.12, 0.85)
			holder.add_child(fire)


func _attach_biome_weather() -> void:
	if not is_instance_valid(player):
		return
	var map_id := RunState.map_id
	var weather := CPUParticles2D.new()
	weather.local_coords = false
	weather.amount = 65 if map_id == "inferno" else 48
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
	if map_id == "inferno" or map_id != "forest":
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


func add_entity(node: Node) -> void:
	entities_layer.add_child(node)


func add_enemy(node: Node) -> void:
	entities_layer.add_child(node)


func clamp_to_arena(pos: Vector2) -> Vector2:
	return Vector2(
		clampf(pos.x, 32.0, ARENA_RECT.size.x - 32.0),
		clampf(pos.y, 32.0, ARENA_RECT.size.y - 32.0)
	)


func get_safe_spawn_position() -> Vector2:
	var p_pos := player.global_position if is_instance_valid(player) else ARENA_RECT.size * 0.5
	for _attempt in 12:
		var ang := randf() * TAU
		var dist := randf_range(420.0, 620.0)
		var candidate := clamp_to_arena(p_pos + Vector2.RIGHT.rotated(ang) * dist)
		if candidate.distance_to(p_pos) >= 340.0:
			return candidate
	# Próximo das bordas, escolhe a direção voltada para o centro da arena.
	var inward := (ARENA_RECT.get_center() - p_pos).normalized()
	if inward.is_zero_approx():
		inward = Vector2.RIGHT
	return clamp_to_arena(p_pos + inward * 450.0)


func get_all_enemies() -> Array[Node]:
	return get_tree().get_nodes_in_group("enemies")


func get_enemy_count() -> int:
	return get_tree().get_nodes_in_group("enemies").size()


func get_enemies_in_radius(origin: Vector2, radius: float) -> Array[Node2D]:
	var res: Array[Node2D] = []
	var r_sq := radius * radius
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D:
			if (e as Node2D).global_position.distance_squared_to(origin) <= r_sq:
				res.append(e as Node2D)
	return res


func get_nearest_enemy(origin: Vector2, max_range: float = 9999.0) -> Node2D:
	var best: Node2D = null
	var best_sq := max_range * max_range
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D:
			var d_sq := (e as Node2D).global_position.distance_squared_to(origin)
			if d_sq < best_sq:
				best_sq = d_sq
				best = e as Node2D
	return best


func get_enemies_sorted_by_distance(origin: Vector2, max_range: float) -> Array[Node2D]:
	var list := get_enemies_in_radius(origin, max_range)
	list.sort_custom(func(a: Node2D, b: Node2D):
		return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin)
	)
	return list


func spawn_floating_text(pos: Vector2, text_str: String, col: Color = Color.WHITE, is_big: bool = false) -> void:
	var ft := TEXT_SCENE.instantiate()
	ft.global_position = pos
	entities_layer.add_child(ft)
	ft.setup(text_str, col, is_big)


func _on_boss_spawned(boss_node: Node2D, boss_data: Dictionary) -> void:
	AudioManager.play_sfx("boss_warning", 0.0, 2.0)
	hud.bind_boss(boss_node, boss_data)


func _on_player_leveled_up(_new_level: int) -> void:
	if _transitioning or RunState.hp <= 0.0:
		return
	hud.open_level_up_modal()


func _on_wave_cleared(wave_num: int) -> void:
	if _transitioning or RunState.hp <= 0.0:
		return
	_transitioning = true
	# Projéteis e zonas de dano podem sobreviver ao último inimigo.
	player.grant_invulnerability(2.0)
	AudioManager.play_sfx("wave_start", 0.02, 0.0)

	# Puxa automaticamente todos os orbes e moedas restantes ao concluir a onda
	for pk in get_tree().get_nodes_in_group("pickups"):
		if is_instance_valid(pk):
			pk.set("_magnetized", true)

	hud.show_wave_clear_banner(wave_num)
	await get_tree().create_timer(1.25, false).timeout

	# A arena é grande: garanta a coleta dos itens ainda distantes antes de trocar de cena.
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
