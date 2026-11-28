extends Node2D
## Texto flutuante de dano, críticos, cura e avisos de Level Up com animação pop.

@onready var label: Label = $Label

var _vel: Vector2 = Vector2(0, -42)
var _life: float = 0.72
var _max_life: float = 0.72
var _is_big: bool = false


func setup(text_str: String, col: Color, is_big: bool = false) -> void:
	_is_big = is_big
	z_index = 40 if is_big else 30
	label.text = text_str
	label.add_theme_color_override("font_color", col)
	label.add_theme_color_override("font_outline_color", Color("#10061C"))
	label.add_theme_constant_override("outline_size", 5 if is_big else 4)
	label.add_theme_font_size_override("font_size", 21 if is_big else 15)
	_vel = Vector2(randf_range(-18.0, 18.0), -58.0 if is_big else -42.0)
	scale = Vector2(1.42, 1.42) if is_big else Vector2(1.18, 1.18)


func _process(delta: float) -> void:
	_life -= delta
	position += _vel * delta
	_vel.y += 30.0 * delta
	var target_s := 1.05 if _is_big else 0.95
	scale = scale.lerp(Vector2(target_s, target_s), minf(1.0, delta * 14.0))
	modulate.a = clampf(_life / (_max_life * 0.55), 0.0, 1.0)
	if _life <= 0.0:
		queue_free()
