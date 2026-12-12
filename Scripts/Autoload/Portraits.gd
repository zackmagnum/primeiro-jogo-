extends Node
## Gera retratos (close no rosto) dos heróis 3D para HUD, listas e abas, renderizando cada
## combinação herói+skin uma única vez num SubViewport próprio e reaproveitando a textura.

const SIZE := 128

var _cache: Dictionary = {}


func get_portrait(hero_id: String, skin_id: String) -> Texture2D:
	var key := ModelFactory.hero_key(hero_id, skin_id)
	if _cache.has(key):
		return _cache[key]

	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.68, 0.85)
	e.ambient_light_energy = 0.8
	env.environment = e
	vp.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30, 25, 0)
	light.light_energy = 1.2
	vp.add_child(light)

	var rig := ModelFactory.create_rig(key)
	rig.face(Vector3(0.35, 0, 1), true)
	rig.set_process(false)
	if rig.shadow != null:
		rig.shadow.visible = false
	vp.add_child(rig)

	var cam := Camera3D.new()
	cam.fov = 30.0
	var head_y := rig.height * 0.74
	cam.position = Vector3(0.05, head_y + 0.12, 2.0)
	vp.add_child(cam)
	cam.look_at(Vector3(0, head_y, 0), Vector3.UP)

	var tex := vp.get_texture()
	_cache[key] = tex
	return tex
