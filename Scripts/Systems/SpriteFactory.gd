class_name SpriteFactory
extends RefCounted
## Ícones 2D da interface (projéteis e itens) recortados das folhas de efeitos, com cache.
## Personagens, monstros e chefes agora são modelos 3D (ver ModelFactory/ModelDefs).


static func _gd() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root.has_node("GameData"):
		return tree.root.get_node("GameData")
	return null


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
