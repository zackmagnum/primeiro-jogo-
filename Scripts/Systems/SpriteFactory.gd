class_name SpriteFactory
extends RefCounted
## Constrói e armazena em cache SpriteFrames e AtlasTextures a partir das
## folhas de sprites 4x5 (idle, run, attack, hit, death).


static func _gd() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root.has_node("GameData"):
		return tree.root.get_node("GameData")
	return null


static func get_character_frames(texture_path: String, frame_size: int = 32) -> SpriteFrames:
	var gd := _gd()
	var key := "%s_%d" % [texture_path, frame_size]
	if gd != null and gd._sprite_frames_cache.has(key):
		return gd._sprite_frames_cache[key]

	var tex := load(texture_path) as Texture2D
	var sf := SpriteFrames.new()
	if tex == null:
		return sf

	var anim_specs := [
		{"name": "idle", "row": 0, "cols": 4, "fps": 6.0, "loop": true},
		{"name": "run", "row": 1, "cols": 4, "fps": 10.0, "loop": true},
		{"name": "attack", "row": 2, "cols": 4, "fps": 15.0, "loop": false},
		{"name": "hit", "row": 3, "cols": 2, "fps": 12.0, "loop": false},
		{"name": "death", "row": 4, "cols": 4, "fps": 8.0, "loop": false},
	]

	for spec in anim_specs:
		var anim_name: String = spec["name"]
		if not sf.has_animation(anim_name):
			sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, float(spec["fps"]))
		sf.set_animation_loop(anim_name, bool(spec["loop"]))
		var row: int = spec["row"]
		for col in int(spec["cols"]):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(col * frame_size, row * frame_size, frame_size, frame_size)
			sf.add_frame(anim_name, atlas)

	if sf.has_animation("default"):
		sf.remove_animation("default")

	if gd != null:
		gd._sprite_frames_cache[key] = sf
	return sf


static func get_portrait(texture_path: String, frame_size: int = 32) -> AtlasTexture:
	var gd := _gd()
	var key := "%s_%d" % [texture_path, frame_size]
	if gd != null and gd._portrait_cache.has(key):
		return gd._portrait_cache[key]
	var tex := load(texture_path) as Texture2D
	var atlas := AtlasTexture.new()
	if tex != null:
		atlas.atlas = tex
		atlas.region = Rect2(0, 0, frame_size, frame_size)
	if gd != null:
		gd._portrait_cache[key] = atlas
	return atlas


static func get_projectile_texture(col: int, row: int = 0) -> AtlasTexture:
	var gd := _gd()
	var key := "%d_%d" % [col, row]
	if gd != null and gd._proj_cache.has(key):
		return gd._proj_cache[key]
	var tex := load("res://Sprites/Effects/projectiles.png") as Texture2D
	var atlas := AtlasTexture.new()
	if tex != null:
		atlas.atlas = tex
		atlas.region = Rect2(col * 16, row * 16, 16, 16)
	if gd != null:
		gd._proj_cache[key] = atlas
	return atlas


static func get_pickup_texture(col: int) -> AtlasTexture:
	var gd := _gd()
	if gd != null and gd._pickup_cache.has(col):
		return gd._pickup_cache[col]
	var tex := load("res://Sprites/Effects/pickups.png") as Texture2D
	var atlas := AtlasTexture.new()
	if tex != null:
		atlas.atlas = tex
		atlas.region = Rect2(col * 16, 0, 16, 16)
	if gd != null:
		gd._pickup_cache[col] = atlas
	return atlas
