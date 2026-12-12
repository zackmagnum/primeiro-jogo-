class_name ModelFactory
extends RefCounted
## Monta e guarda em cache as malhas procedurais 3D (heróis, monstros, chefes, itens e cenário)
## e os materiais compartilhados (cel-shading, contorno, brilho aditivo, sombras e efeitos).

const TOON_SHADER := preload("res://Shaders/toon.gdshader")
const OUTLINE_SHADER := preload("res://Shaders/outline.gdshader")
const RING_SHADER := preload("res://Shaders/fx_ring.gdshader")
const BLOB_SHADER := preload("res://Shaders/blob_shadow.gdshader")

static var _prim_cache: Dictionary = {}
static var _model_cache: Dictionary = {}
static var _static_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}


# ---------------------------------------------------------------------------
# Materiais compartilhados
# ---------------------------------------------------------------------------

static func toon_material(outlined: bool = false) -> ShaderMaterial:
	var key := "toon_o" if outlined else "toon"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	if outlined:
		var o := ShaderMaterial.new()
		o.shader = OUTLINE_SHADER
		m.next_pass = o
	_mat_cache[key] = m
	return m


static func glow_material() -> StandardMaterial3D:
	if _mat_cache.has("glow"):
		return _mat_cache["glow"]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_color = Color(1.0, 1.0, 1.0, 0.55)
	m.disable_receive_shadows = true
	_mat_cache["glow"] = m
	return m


## Material para partículas: usa a cor da partícula (vertex color), aditivo e sempre de frente.
static func particle_material(additive: bool = true) -> StandardMaterial3D:
	var key := "particle_add" if additive else "particle_mix"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_receive_shadows = true
	m.albedo_texture = soft_dot_texture()
	_mat_cache[key] = m
	return m


static func soft_dot_texture() -> Texture2D:
	if _mat_cache.has("dot_tex"):
		return _mat_cache["dot_tex"]
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_mat_cache["dot_tex"] = t
	return t


## Sobreposição usada para piscar personagens ao levar dano ou indicar estados.
static func overlay_material(col: Color) -> StandardMaterial3D:
	var key := "ov_%s" % col.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_receive_shadows = true
	_mat_cache[key] = m
	return m


## Material opaco emissivo simples (barras, núcleos de projéteis).
static func emissive_material(col: Color, energy: float = 1.6) -> StandardMaterial3D:
	var key := "em_%s_%.2f" % [col.to_html(), energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r * energy, col.g * energy, col.b * energy, 1.0)
	m.disable_receive_shadows = true
	_mat_cache[key] = m
	return m


## Material aditivo de cor sólida (rastros, auras, feixes).
static func additive_material(col: Color, alpha: float = 0.6) -> StandardMaterial3D:
	var key := "add_%s_%.2f" % [col.to_html(), alpha]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	_mat_cache[key] = m
	return m


static func blob_shadow_material() -> ShaderMaterial:
	if _mat_cache.has("blob"):
		return _mat_cache["blob"]
	var m := ShaderMaterial.new()
	m.shader = BLOB_SHADER
	_mat_cache["blob"] = m
	return m


static func new_ring_material(col: Color, mode: int = 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = RING_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("mode", mode)
	return m


# ---------------------------------------------------------------------------
# Malhas utilitárias compartilhadas
# ---------------------------------------------------------------------------

## Quad deitado no chão (XZ), 1x1 m.
static func ground_quad() -> PlaneMesh:
	if _mesh_cache.has("ground_quad"):
		return _mesh_cache["ground_quad"]
	var p := PlaneMesh.new()
	p.size = Vector2(1.0, 1.0)
	_mesh_cache["ground_quad"] = p
	return p


static func unit_sphere(segments: int = 12) -> SphereMesh:
	var key := "sphere_%d" % segments
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = segments
	s.rings = maxi(4, segments / 2)
	_mesh_cache[key] = s
	return s


static func unit_box() -> BoxMesh:
	if _mesh_cache.has("box"):
		return _mesh_cache["box"]
	var b := BoxMesh.new()
	_mesh_cache["box"] = b
	return b


static func unit_cylinder(open: bool = false) -> CylinderMesh:
	var key := "cyl_open" if open else "cyl"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 24
	c.rings = 1
	c.cap_top = not open
	c.cap_bottom = not open
	_mesh_cache[key] = c
	return c


static func particle_quad() -> QuadMesh:
	if _mesh_cache.has("pquad"):
		return _mesh_cache["pquad"]
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	_mesh_cache["pquad"] = q
	return q


# ---------------------------------------------------------------------------
# Primitivas e mesclagem
# ---------------------------------------------------------------------------

static func _prim_arrays(shape: String) -> Array:
	if _prim_cache.has(shape):
		return _prim_cache[shape]
	var mesh: PrimitiveMesh
	match shape:
		"sphere":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 14
			s.rings = 8
			mesh = s
		"lowsphere":
			var s2 := SphereMesh.new()
			s2.radius = 0.5
			s2.height = 1.0
			s2.radial_segments = 7
			s2.rings = 4
			mesh = s2
		"gem":
			var s3 := SphereMesh.new()
			s3.radius = 0.5
			s3.height = 1.0
			s3.radial_segments = 4
			s3.rings = 2
			mesh = s3
		"box":
			mesh = BoxMesh.new()
		"cyl":
			var c := CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 12
			c.rings = 1
			mesh = c
		"tcyl":
			var c2 := CylinderMesh.new()
			c2.top_radius = 0.32
			c2.bottom_radius = 0.5
			c2.height = 1.0
			c2.radial_segments = 12
			c2.rings = 1
			mesh = c2
		"robe":
			var c3 := CylinderMesh.new()
			c3.top_radius = 0.2
			c3.bottom_radius = 0.5
			c3.height = 1.0
			c3.radial_segments = 12
			c3.rings = 1
			mesh = c3
		"cone":
			var c4 := CylinderMesh.new()
			c4.top_radius = 0.0
			c4.bottom_radius = 0.5
			c4.height = 1.0
			c4.radial_segments = 10
			c4.rings = 1
			c4.cap_top = false
			mesh = c4
		"capsule":
			var cp := CapsuleMesh.new()
			cp.radius = 0.5
			cp.height = 2.0
			cp.radial_segments = 12
			cp.rings = 4
			mesh = cp
		"torus":
			var t := TorusMesh.new()
			t.inner_radius = 0.36
			t.outer_radius = 0.5
			t.rings = 18
			t.ring_segments = 8
			mesh = t
		"prism":
			mesh = PrismMesh.new()
		_:
			mesh = BoxMesh.new()
	var arr := mesh.get_mesh_arrays()
	_prim_cache[shape] = arr
	return arr


static func _scale_for(shape: String, size: Vector3) -> Vector3:
	if shape == "capsule":
		return Vector3(size.x, size.y * 0.5, size.z)
	return size


static func _append_part(part: Dictionary, pivot: Vector3, verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, idx: PackedInt32Array) -> void:
	var shape: String = part["shape"]
	var arr := _prim_arrays(shape)
	var rot: Vector3 = part["rot"]
	var b := Basis.from_euler(rot * (PI / 180.0)) * Basis.from_scale(_scale_for(shape, part["size"]))
	var nb := b.inverse().transposed()
	var origin: Vector3 = (part["pos"] as Vector3) - pivot
	var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var pn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var pi: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var col: Color = part["col"]
	var uv := Vector2(float(part["emit"]), 0.0)
	var base := verts.size()
	for i in pv.size():
		verts.append(b * pv[i] + origin)
		norms.append((nb * pn[i]).normalized())
		cols.append(col)
		uvs.append(uv)
	for i in pi:
		idx.append(base + i)


## Monta uma ArrayMesh com até 2 superfícies: cel-shading (0) e brilho aditivo (1).
static func build_mesh(parts: Array, pivot: Vector3, outlined: bool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for glow_pass in [false, true]:
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for part in parts:
			if bool(part["glow"]) != glow_pass:
				continue
			_append_part(part, pivot, verts, norms, cols, uvs, idx)
		if verts.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var surf := mesh.get_surface_count() - 1
		mesh.surface_set_material(surf, glow_material() if glow_pass else toon_material(outlined))
	return mesh


# ---------------------------------------------------------------------------
# Modelos animados (rigs) e modelos estáticos
# ---------------------------------------------------------------------------

static func get_model(key: String) -> Dictionary:
	if _model_cache.has(key):
		return _model_cache[key]
	var mb := ModelBuilder.new()
	ModelDefs.define(mb, key)
	var outlined := bool(mb.meta.get("outline", false))
	var groups: Array = []
	for gname in mb.order:
		var g: Dictionary = mb.groups[gname]
		if (g["parts"] as Array).is_empty():
			continue
		groups.append({
			"name": gname,
			"pivot": g["pivot"],
			"mesh": build_mesh(g["parts"], g["pivot"], outlined),
		})
	var model := {"groups": groups, "meta": mb.meta}
	_model_cache[key] = model
	return model


static func create_rig(key: String) -> CharacterRig:
	var rig := CharacterRig.new()
	rig.build(get_model(key))
	return rig


## Malha estática (cenário, itens) com todas as peças mescladas num único grupo.
static func get_static(key: String) -> ArrayMesh:
	if _static_cache.has(key):
		return _static_cache[key]
	var mb := ModelBuilder.new()
	ModelDefs.define(mb, key)
	var all_parts: Array = []
	for gname in mb.order:
		var g: Dictionary = mb.groups[gname]
		for p in g["parts"]:
			all_parts.append(p)
	var mesh := build_mesh(all_parts, Vector3.ZERO, bool(mb.meta.get("outline", false)))
	_static_cache[key] = mesh
	return mesh


static func hero_key(hero_id: String, skin_id: String) -> String:
	return "hero:%s:%s" % [hero_id, skin_id]


static func clear_caches() -> void:
	_prim_cache.clear()
	_model_cache.clear()
	_static_cache.clear()
	_mat_cache.clear()
	_mesh_cache.clear()
