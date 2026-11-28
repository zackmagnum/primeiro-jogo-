extends Node2D
## Texto flutuante de dano, críticos, cura e avisos de Level Up.

@onready var label: Label = $Label

var _vel: Vector2 = Vector2(0, -42)
var _life: float = 0.68
var _max_life: float = 0.68


func setup(text_str: String, col: Color, is_big: bool = false) -> void:
	label.text = text_str
	label.add_theme_color_override("font_color", col)
	label.add_theme_color_override("font_outline_color", Color("#120A1E"))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 20 if is_big else 15)
	_vel = Vector2(randf_range(-16.0, 16.0), -52.0 if is_big else -40.0)


func _process(delta: float) -> void:
	_life -= delta
	position += _vel * delta
	_vel.y += 28.0 * delta
	modulate.a = clampf(_life / _max_life, 0.0, 1.0)
	if _life <= 0.0:
		queue_free()
