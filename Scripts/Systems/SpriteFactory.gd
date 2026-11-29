class_name SpriteFactory
extends RefCounted
## Constrói e armazena em cache SpriteFrames e AtlasTextures a partir das
## folhas de sprites 4x5 (idle, run, attack, hit, death), auto-detectando resolução HD.


static func _gd() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root.has_node("GameData"):
		return tree.root.get_node("GameData")
	return null


static func get_detected_frame_size(texture_path: String, fallback_size: int = 32, cols: int = 4) -> int:
	var tex := load(texture_path) as Texture2D
	if tex != null and cols > 0 and tex.get_width() >= cols * 16:
		return int(tex.get_width() / cols)
	return fallback_size


static func get_character_frames(texture_path: String, frame_size: int = 0) -> SpriteFrames:
	var gd := _gd()
	var tex := load(texture_path) as Texture2D
	var fsize := frame_size
	if tex != null and tex.get_width() >= 64:
		# Auto-detecta a largura real do quadro na grade de 4 colunas (32, 48, 64, 96...).
		fsize = int(tex.get_width() / 4)
	elif fsize <= 0:
		fsize = 32

	var key := "%s_%d" % [texture_path, fsize]
	if gd != null and gd._sprite_frames_cache.has(key):
		return gd._sprite_frames_cache[key]

	var sf := SpriteFrames.new()
	if tex == null:
		return sf

	var anim_specs := [
		{"name": "idle", "row": 0, "cols": 4, "fps": 6.5, "loop": true},
		{"name": "run", "row": 1, "cols": 4, "fps": 11.0, "loop": true},
		{"name": "attack", "row": 2, "cols": 4, "fps": 16.0, "loop": false},
		{"name": "hit", "row": 3, "cols": 2, "fps": 12.0, "loop": false},
		{"name": "death", "row": 4, "cols": 4, "fps": 9.0, "loop": false},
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
			atlas.region = Rect2(col * fsize, row * fsize, fsize, fsize)
			sf.add_frame(anim_name, atlas)

	if sf.has_animation("default"):
		sf.remove_animation("default")

	if gd != null:
		gd._sprite_frames_cache[key] = sf
	return sf


static func get_portrait(texture_path: String, frame_size: int = 0) -> AtlasTexture:
	var gd := _gd()
	var tex := load(texture_path) as Texture2D
	var fsize := frame_size
	if tex != null and tex.get_width() >= 64:
		fsize = int(tex.get_width() / 4)
	elif fsize <= 0:
		fsize = 32

	var key := "%s_%d" % [texture_path, fsize]
	if gd != null and gd._portrait_cache.has(key):
		return gd._portrait_cache[key]
	var atlas := AtlasTexture.new()
	if tex != null:
		atlas.atlas = tex
		atlas.region = Rect2(0, 0, fsize, fsize)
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
		var cell := maxi(16, int(tex.get_width() / 8))
		atlas.atlas = tex
		atlas.region = Rect2(col * cell, row * cell, cell, cell)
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
		var cell := maxi(16, int(tex.get_width() / 4))
		atlas.atlas = tex
		atlas.region = Rect2(col * cell, 0, cell, cell)
	if gd != null:
		gd._pickup_cache[col] = atlas
	return atlas
