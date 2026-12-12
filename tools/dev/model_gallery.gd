extends SceneTree
## Ferramenta de desenvolvimento: renderiza todos os modelos procedurais lado a lado.
## Uso: godot --path . --rendering-driver opengl3 --script tools/dev/model_gallery.gd -- <saida.png> <grupo>

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://gallery.png"
	var which: String = args[1] if args.size() > 1 else "heroes"
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#1B2338")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#8890B0")
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	world.add_child(sun)
	var keys: Array = []
	match which:
		"heroes":
			for h in ["blaze_kun", "shadow_blade", "mystic_girl", "iron_fist", "cyber_cat"]:
				for s in ModelDefs.HERO_PALETTES[h].keys():
					keys.append("hero:%s:%s" % [h, s])
		"enemies":
			for k in ["slime_oni", "shadow_imp", "plasma_beetle", "rune_mage", "armored_golem", "void_wisp", "frost_wolf", "bomb_goblin", "storm_sniper", "necro_acolyte", "crimson_samurai", "phantom_reaper", "magma_brute", "abyss_eye"]:
				keys.append("enemy:" + k)
		"bosses":
			for k in ["kuro_oni", "mecha_valkyrie", "void_shogun", "celestial_dragon"]:
				keys.append("boss:" + k)
		"props":
			for k in ["tree", "pine", "mushroom", "rock", "bush", "pillar", "cloud", "crystal", "volcanic_rock", "obsidian_spike", "brazier", "lava_pool", "torii", "sakura", "lantern", "obelisk", "void_crystal", "pedestal"]:
				keys.append("prop:" + k)
	var cols := 5
	var spacing := 2.2 if which != "props" else 4.5
	if which == "bosses":
		spacing = 4.5
		cols = 4
	for i in keys.size():
		var key: String = keys[i]
		var pos := Vector3((float(i % cols) - float(cols - 1) * 0.5) * spacing, 0, -float(i / cols) * spacing * 1.3)
		if key.begins_with("prop:"):
			var mi := MeshInstance3D.new()
			mi.mesh = ModelFactory.get_static(key)
			mi.position = pos
			world.add_child(mi)
		else:
			var rig := ModelFactory.create_rig(key)
			world.add_child(rig)
			rig.position = pos
			if key.begins_with("boss:"):
				rig.set_base_scale(1.8)
			rig.face(Vector3(0.35, 0, 1), true)
			rig.set_cast_shadows(true)
			if i % 3 == 1:
				rig.move_amount = 1.0
			if i % 3 == 2:
				rig.play_attack("swing", 2.0)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#3A4A5E")
	floor_mi.material_override = fm
	world.add_child(floor_mi)
	var cam := Camera3D.new()
	world.add_child(cam)
	var rows := int(ceil(float(keys.size()) / float(cols)))
	var center_z := -float(rows - 1) * spacing * 1.3 * 0.5
	cam.fov = 40
	var dist := 7.0 + float(rows) * spacing * 0.9 + float(cols) * spacing * 0.35
	cam.look_at_from_position(Vector3(0, dist * 0.55, center_z + dist * 0.85), Vector3(0, 1.0, center_z), Vector3.UP)
	cam.current = true
	for f in 20:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_path)
	quit()
