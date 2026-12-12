class_name ModelBuilder
extends RefCounted
## Descreve um modelo procedural como grupos de primitivas (esferas, caixas, cones...).
## Cada grupo vira UMA malha mesclada com cores por vértice: poucas draw calls por personagem.
## As posições são informadas no espaço do modelo; o pivô do grupo é descontado na montagem.

var groups: Dictionary = {}
var order: Array[String] = []
var cur: String = ""
var meta: Dictionary = {
	"anim": "biped",
	"radius": 0.4,
	"height": 1.7,
	"outline": false,
	"hover": 0.0,
}


func _init() -> void:
	group("body", Vector3.ZERO)


func group(group_name: String, pivot: Vector3 = Vector3.ZERO) -> ModelBuilder:
	if not groups.has(group_name):
		groups[group_name] = {"pivot": pivot, "parts": []}
		order.append(group_name)
	cur = group_name
	return self


func add(shape: String, size: Vector3, pos: Vector3, col: Color, rot: Vector3 = Vector3.ZERO, emit: float = 0.0, glow: bool = false) -> ModelBuilder:
	(groups[cur]["parts"] as Array).append({
		"shape": shape,
		"size": Vector3(maxf(absf(size.x), 0.001), maxf(absf(size.y), 0.001), maxf(absf(size.z), 0.001)),
		"pos": pos,
		"rot": rot,
		"col": col,
		"emit": emit,
		"glow": glow,
	})
	return self


## Adiciona a mesma peça espelhada no eixo X (lado esquerdo/direito).
func add_pair(shape: String, size: Vector3, pos: Vector3, col: Color, rot: Vector3 = Vector3.ZERO, emit: float = 0.0, glow: bool = false) -> ModelBuilder:
	add(shape, size, pos, col, rot, emit, glow)
	add(shape, size, Vector3(-pos.x, pos.y, pos.z), col, Vector3(rot.x, -rot.y, -rot.z), emit, glow)
	return self


func set_meta_value(key: String, value) -> ModelBuilder:
	meta[key] = value
	return self
