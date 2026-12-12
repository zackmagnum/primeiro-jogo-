class_name ArenaBuilder
extends RefCounted
## Monta o cenário 3D de cada bioma: céu, iluminação, neblina, chão texturizado,
## bordas brilhantes, cenário com colisão (MultiMesh) e clima com partículas.

const PROP_SECTOR := 24.0

const BIOMES := {
	"forest": {
		"sky_top": "#0F2E26", "sky_horizon": "#4F8F6A", "fog": "#2A5A44", "fog_density": 0.005,
		"ambient": "#7FB59A", "ambient_energy": 0.75, "sun": "#FFF1C9", "sun_energy": 1.15, "sun_rot": Vector3(-58, -35, 0),
		"tint_a": "#E8F0E8", "tint_b": "#B4D2B6", "glow": "#B9F6CA", "glow_amount": 0.14, "tex_emit": 0.1, "tile": 7.0,
		"border": "#69F0AE",
		"props": {"tree": 4, "pine": 3, "bush": 3, "mushroom": 2, "rock": 2},
		"frame": ["tree", "pine", "pine", "tree", "rock"],
		"radius": {"tree": 0.75, "pine": 0.7, "rock": 0.85, "bush": 0.0, "mushroom": 0.0},
		"weather": {"color": "#E6FF7A", "amount": 46, "life": 4.0, "vel": Vector3(0.2, 0.5, 0.1), "size": 0.14},
	},
	"clouds": {
		"sky_top": "#2F6FD6", "sky_horizon": "#CDEBFF", "fog": "#D6ECFF", "fog_density": 0.0015,
		"ambient": "#C8D8F0", "ambient_energy": 0.6, "sun": "#FFF8E8", "sun_energy": 0.95, "sun_rot": Vector3(-50, -30, 0),
		"tint_a": "#A2B3D2", "tint_b": "#869CC4", "glow": "#FFF59D", "glow_amount": 0.08, "tex_emit": 0.0, "tile": 9.0,
		"border": "#FFD54F", "platform": true,
		"props": {"pillar": 3, "cloud": 3, "crystal": 2},
		"frame": ["pillar", "cloud", "cloud"],
		"radius": {"pillar": 0.6, "cloud": 0.0, "crystal": 0.55},
		"weather": {"color": "#FFFFFF", "amount": 36, "life": 3.0, "vel": Vector3(3.5, 0.0, 0.6), "size": 0.2},
	},
	"inferno": {
		"sky_top": "#1A0606", "sky_horizon": "#7A2410", "fog": "#4A1608", "fog_density": 0.007,
		"ambient": "#C0623E", "ambient_energy": 0.6, "sun": "#FFB074", "sun_energy": 1.0, "sun_rot": Vector3(-62, -20, 0),
		"tint_a": "#76605A", "tint_b": "#523C36", "glow": "#FF5722", "glow_amount": 0.0, "tex_emit": 0.2, "tile": 13.0,
		"border": "#FF5722",
		"props": {"volcanic_rock": 4, "obsidian_spike": 3, "brazier": 2, "lava_pool": 2},
		"frame": ["volcanic_rock", "obsidian_spike", "obsidian_spike"],
		"radius": {"volcanic_rock": 0.95, "obsidian_spike": 0.55, "brazier": 0.45, "lava_pool": 0.0},
		"weather": {"color": "#FF7A2F", "amount": 60, "life": 2.6, "vel": Vector3(0.3, 2.2, 0.1), "size": 0.16},
	},
	"shrine": {
		"sky_top": "#0B0D22", "sky_horizon": "#4A2C5A", "fog": "#2A2040", "fog_density": 0.006,
		"ambient": "#9A8CC8", "ambient_energy": 0.7, "sun": "#D6DEFF", "sun_energy": 0.95, "sun_rot": Vector3(-55, 30, 0),
		"tint_a": "#D8D4E8", "tint_b": "#B4ACD4", "glow": "#FF80AB", "glow_amount": 0.1, "tex_emit": 0.15, "tile": 8.0,
		"border": "#FF80AB",
		"props": {"sakura": 4, "lantern": 3, "torii": 1, "rock": 2},
		"frame": ["sakura", "sakura", "lantern", "rock"],
		"radius": {"sakura": 0.6, "lantern": 0.4, "torii": 0.0, "rock": 0.85},
		"weather": {"color": "#FF9EC4", "amount": 50, "life": 4.5, "vel": Vector3(-0.8, -0.6, 0.4), "size": 0.15},
	},
	"citadel": {
		"sky_top": "#05030C", "sky_horizon": "#2E1048", "fog": "#1C0E30", "fog_density": 0.007,
		"ambient": "#8A6AC0", "ambient_energy": 0.65, "sun": "#E6CCFF", "sun_energy": 0.95, "sun_rot": Vector3(-60, -45, 0),
		"tint_a": "#C8C0DC", "tint_b": "#9E90C0", "glow": "#E040FB", "glow_amount": 0.1, "tex_emit": 0.55, "tile": 8.0,
		"border": "#E040FB",
		"props": {"obelisk": 3, "void_crystal": 4, "obsidian_spike": 2},
		"frame": ["obelisk", "void_crystal", "obsidian_spike"],
		"radius": {"obelisk": 0.65, "void_crystal": 0.55, "obsidian_spike": 0.55},
		"weather": {"color": "#EA80FC", "amount": 44, "life": 3.5, "vel": Vector3(0.0, 1.0, 0.0), "size": 0.13},
	},
}


static func biome(map_id: String) -> Dictionary:
	return BIOMES.get(map_id, BIOMES["forest"])


static func make_environment(map_id: String, for_menu: bool = false) -> Environment:
	var b := biome(map_id)
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(str(b["sky_top"]))
	sky_mat.sky_horizon_color = Color(str(b["sky_horizon"]))
	sky_mat.ground_horizon_color = Color(str(b["sky_horizon"]))
	sky_mat.ground_bottom_color = Color(str(b["fog"])).darkened(0.4)
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(str(b["ambient"]))
	env.ambient_light_energy = float(b["ambient_energy"])
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	if not for_menu:
		env.fog_enabled = true
		env.fog_light_color = Color(str(b["fog"]))
		env.fog_density = float(b["fog_density"])
		env.fog_sky_affect = 0.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	return env


static func make_sun(map_id: String, shadows: bool) -> DirectionalLight3D:
	var b := biome(map_id)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = b["sun_rot"]
	sun.light_color = Color(str(b["sun"]))
	sun.light_energy = float(b["sun_energy"])
	sun.shadow_enabled = shadows
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.shadow_opacity = 0.75
	return sun


## Constrói o cenário completo. Retorna {"obstacles": Array[Vector3(x, z, raio)], "weather": CPUParticles3D}.
static func build(root: Node3D, map_id: String, shadows: bool) -> Dictionary:
	var b := biome(map_id)
	var map_data: Dictionary = GameData.MAPS.get(map_id, GameData.MAPS["forest"])
	var half := GameConst.ARENA_HALF

	var we := WorldEnvironment.new()
	we.environment = make_environment(map_id)
	we.environment.glow_enabled = shadows
	root.add_child(we)
	root.add_child(make_sun(map_id, shadows))

	# Chão
	var platform := bool(b.get("platform", false))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(half.x * 2.0 + 6.0, half.y * 2.0 + 6.0) if platform else Vector2(220, 180)
	plane.subdivide_width = 0
	plane.subdivide_depth = 0
	ground.mesh = plane
	var gmat := ShaderMaterial.new()
	gmat.shader = preload("res://Shaders/ground.gdshader")
	gmat.set_shader_parameter("tile_tex", load(str(map_data["tile"])))
	gmat.set_shader_parameter("tint_a", Color(str(b["tint_a"])))
	gmat.set_shader_parameter("tint_b", Color(str(b["tint_b"])))
	gmat.set_shader_parameter("glow_color", Color(str(b["glow"])))
	gmat.set_shader_parameter("glow_amount", float(b["glow_amount"]))
	gmat.set_shader_parameter("tex_emit", float(b["tex_emit"]))
	gmat.set_shader_parameter("tile_size", float(b["tile"]))
	gmat.set_shader_parameter("arena_half", half + (Vector2(4, 4) if platform else Vector2.ZERO))
	ground.material_override = gmat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ground)

	if platform:
		_build_sky_platform(root, half)

	_build_border(root, half, Color(str(b["border"])))

	var rng := RandomNumberGenerator.new()
	rng.seed = map_id.hash()
	var obstacles: Array[Vector3] = []
	var per_key: Dictionary = {} # key -> Array[Transform3D]
	var radii: Dictionary = b["radius"]

	# Moldura densa ao redor da arena (fora da área jogável)
	var frame: Array = b["frame"]
	var perimeter := (half.x + half.y) * 4.0
	var count_frame := int(perimeter / 3.2)
	for i in count_frame:
		var t := float(i) / float(count_frame)
		var p := _perimeter_point(t, half)
		var outward := _outward(p, half)
		var dist := rng.randf_range(1.6, 5.5)
		var pos := p + outward * dist
		var key: String = frame[rng.randi() % frame.size()]
		_add_prop(per_key, key, pos, rng, 1.0 + rng.randf() * 0.5)
		if rng.randf() < 0.55:
			var pos2 := p + outward * rng.randf_range(6.5, 14.0) + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5))
			_add_prop(per_key, frame[rng.randi() % frame.size()], pos2, rng, 1.2 + rng.randf() * 0.6)

	# Cenário interno com colisão
	var weights: Dictionary = b["props"]
	var bag: Array[String] = []
	for k in weights.keys():
		for n in int(weights[k]):
			bag.append(str(k))
	var placed: Array[Vector3] = []
	var attempts := 0
	while placed.size() < 46 and attempts < 900:
		attempts += 1
		var pos := Vector3(rng.randf_range(-half.x + 3.0, half.x - 3.0), 0, rng.randf_range(-half.y + 3.0, half.y - 3.0))
		if pos.length() < 8.0:
			continue
		var ok := true
		for q in placed:
			if Vector2(q.x, q.z).distance_to(Vector2(pos.x, pos.z)) < 4.2:
				ok = false
				break
		if not ok:
			continue
		placed.append(pos)
		var key: String = bag[rng.randi() % bag.size()]
		var sc := rng.randf_range(0.85, 1.25)
		var xf := _add_prop(per_key, key, pos, rng, sc)
		var r := float(radii.get(key, 0.0)) * sc
		if key == "torii":
			var side := xf.basis.x.normalized() * 1.3 * sc
			obstacles.append(Vector3(pos.x + side.x, pos.z + side.z, 0.3 * sc))
			obstacles.append(Vector3(pos.x - side.x, pos.z - side.z, 0.3 * sc))
		elif r > 0.0:
			obstacles.append(Vector3(pos.x, pos.z, r))
		if key == "brazier":
			var fire := Fx.emitter(Color("#FF8A3D"), 12, 0.7, Vector3(0.25, 0.05, 0.25), Vector3(0, 2.4, 0), 0.32)
			root.add_child(fire)
			fire.position = pos + Vector3(0, 1.25 * sc, 0)
		elif shadows and (key == "lantern" or key == "mushroom"):
			var glow_pt := OmniLight3D.new()
			glow_pt.light_color = Color("#FFE082") if key == "lantern" else Color("#69F0AE")
			glow_pt.light_energy = 0.8
			glow_pt.omni_range = 3.5
			glow_pt.shadow_enabled = false
			root.add_child(glow_pt)
			glow_pt.position = pos + Vector3(0, 1.2, 0)

	for key in per_key:
		var xforms: Array = per_key[key]
		var mesh := ModelFactory.get_static("prop:" + str(key))
		if shadows:
			_add_prop_batch(root, mesh, xforms, key != "lava_pool" and key != "cloud")
			continue
		# O Godot descarta MultiMeshes inteiros fora da câmera. No modo leve,
		# separamos os setores para não desenhar toda a borda a cada quadro.
		var sectors: Dictionary = {}
		for xf: Transform3D in xforms:
			var cell := Vector2i(floori(xf.origin.x / PROP_SECTOR), floori(xf.origin.z / PROP_SECTOR))
			if not sectors.has(cell):
				sectors[cell] = []
			sectors[cell].append(xf)
		for cell in sectors:
			_add_prop_batch(root, mesh, sectors[cell], false)

	# Clima
	var w: Dictionary = b["weather"]
	var amount := int(w["amount"]) if shadows else int(w["amount"]) / 2
	var weather := Fx.emitter(Color(str(w["color"])), amount, float(w["life"]), Vector3(18, 4, 13), w["vel"], float(w["size"]))
	weather.preprocess = float(w["life"])
	root.add_child(weather)

	return {"obstacles": obstacles, "weather": weather}


static func _add_prop_batch(root: Node3D, mesh: Mesh, xforms: Array, shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = mm
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(batch)


static func _add_prop(per_key: Dictionary, key: String, pos: Vector3, rng: RandomNumberGenerator, sc: float) -> Transform3D:
	var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
	if key == "cloud":
		pos.y = rng.randf_range(-0.3, 0.4)
	var xf := Transform3D(basis, pos)
	if not per_key.has(key):
		per_key[key] = []
	(per_key[key] as Array).append(xf)
	return xf


static func _perimeter_point(t: float, half: Vector2) -> Vector3:
	var w := half.x * 2.0
	var h := half.y * 2.0
	var d := t * (w + h) * 2.0
	if d < w:
		return Vector3(-half.x + d, 0, -half.y)
	d -= w
	if d < h:
		return Vector3(half.x, 0, -half.y + d)
	d -= h
	if d < w:
		return Vector3(half.x - d, 0, half.y)
	d -= w
	return Vector3(-half.x, 0, half.y - d)


static func _outward(p: Vector3, half: Vector2) -> Vector3:
	var dx := absf(p.x) - half.x
	var dz := absf(p.z) - half.y
	if absf(dx) < absf(dz):
		return Vector3(signf(p.x), 0, 0)
	return Vector3(0, 0, signf(p.z))


static func _build_border(root: Node3D, half: Vector2, col: Color) -> void:
	var mat := ModelFactory.emissive_material(col, 1.8)
	var glow := ModelFactory.additive_material(col, 0.22)
	var sides := [
		[Vector3(0, 0.06, -half.y), Vector3(half.x * 2.0, 0.08, 0.14)],
		[Vector3(0, 0.06, half.y), Vector3(half.x * 2.0, 0.08, 0.14)],
		[Vector3(-half.x, 0.06, 0), Vector3(0.14, 0.08, half.y * 2.0)],
		[Vector3(half.x, 0.06, 0), Vector3(0.14, 0.08, half.y * 2.0)],
	]
	for s in sides:
		var line := MeshInstance3D.new()
		line.mesh = ModelFactory.unit_box()
		line.material_override = mat
		line.position = s[0]
		line.scale = s[1]
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(line)
		var wall := MeshInstance3D.new()
		wall.mesh = ModelFactory.unit_box()
		wall.material_override = glow
		var sc: Vector3 = s[1]
		wall.scale = Vector3(maxf(sc.x, 0.02) if sc.x > 1.0 else 0.02, 1.2, maxf(sc.z, 0.02) if sc.z > 1.0 else 0.02)
		wall.position = (s[0] as Vector3) + Vector3(0, 0.6, 0)
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wall)
	# Postes de luz nos cantos
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.mesh = ModelFactory.unit_cylinder()
			post.material_override = mat
			post.scale = Vector3(0.35, 2.4, 0.35)
			post.position = Vector3(half.x * cx, 1.2, half.y * cz)
			root.add_child(post)


static func _build_sky_platform(root: Node3D, half: Vector2) -> void:
	# Base da ilha flutuante + mar de nuvens abaixo.
	var base := MeshInstance3D.new()
	base.mesh = ModelFactory.unit_box()
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("#E9D8A6")
	base.material_override = bm
	base.scale = Vector3(half.x * 2.0 + 6.0, 2.0, half.y * 2.0 + 6.0)
	base.position.y = -1.02
	root.add_child(base)
	var trim := MeshInstance3D.new()
	trim.mesh = ModelFactory.unit_box()
	trim.material_override = ModelFactory.emissive_material(Color("#FFD54F"), 1.2)
	trim.scale = Vector3(half.x * 2.0 + 6.3, 0.18, half.y * 2.0 + 6.3)
	trim.position.y = -0.12
	root.add_child(trim)
	var sea := MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(400, 400)
	sea.mesh = sp
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("#F4F8FF")
	sm.emission_enabled = true
	sm.emission = Color("#BFD9FF")
	sm.emission_energy_multiplier = 0.25
	sea.material_override = sm
	sea.position.y = -14.0
	root.add_child(sea)
