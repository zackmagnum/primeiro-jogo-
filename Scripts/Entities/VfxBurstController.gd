extends Node2D
## Efeito visual de explosão/onda anime expansiva e partículas.

var color: Color = Color("#FFD740")
var max_radius: float = 64.0
var _progress: float = 0.0


func _ready() -> void:
	var particles := CPUParticles2D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.amount = 14
	particles.lifetime = 0.32
	particles.spread = 180.0
	particles.initial_velocity_min = 60.0
	particles.initial_velocity_max = 170.0
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 5.5
	particles.color = color
	add_child(particles)


func _process(delta: float) -> void:
	_progress += delta * 3.4
	queue_redraw()
	if _progress >= 1.0:
		queue_free()


func _draw() -> void:
	var r := lerpf(8.0, max_radius, ease(_progress, 0.35))
	var alpha := clampf(1.0 - _progress, 0.0, 1.0)
	draw_circle(Vector2.ZERO, r * 0.75, Color(color.r, color.g, color.b, 0.22 * alpha))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.9 * alpha), 3.5 * alpha)
