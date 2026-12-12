class_name Minimap
extends Control
## Minimapa tático da arena: jogador (seta), monstros, elites, chefe e itens próximos.

var arena: Node3D

var _timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.1
		queue_redraw()


func _to_map(p: Vector3, rect: Rect2) -> Vector2:
	var half := GameConst.ARENA_HALF
	var u := (p.x + half.x) / (half.x * 2.0)
	var v := (p.z + half.y) / (half.y * 2.0)
	return rect.position + Vector2(clampf(u, 0.0, 1.0) * rect.size.x, clampf(v, 0.0, 1.0) * rect.size.y)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.05, 0.04, 0.12, 0.72))
	draw_rect(rect, Color(0.0, 0.9, 1.0, 0.65), false, 2.0)
	if arena == null or not is_instance_valid(arena):
		return
	var inner := rect.grow(-3.0)

	for e in arena.get_all_enemies():
		if not is_instance_valid(e):
			continue
		var mp := _to_map(e.global_position, inner)
		if e.is_boss:
			draw_circle(mp, 5.5, Color("#FF1744"))
			draw_arc(mp, 7.5, 0.0, TAU, 16, Color.WHITE, 1.5)
		elif e.is_elite:
			draw_circle(mp, 3.2, Color("#FFD740"))
		else:
			draw_rect(Rect2(mp - Vector2(1.5, 1.5), Vector2(3, 3)), Color("#FF5C7A"))

	var pl: Node3D = arena.player
	if is_instance_valid(pl):
		var pp := _to_map(pl.global_position, inner)
		var ad: Vector3 = pl.aim_dir
		var fwd := Vector2(ad.x, ad.z).normalized() if ad.length() > 0.1 else Vector2.UP
		var side := Vector2(-fwd.y, fwd.x)
		var pts := PackedVector2Array([pp + fwd * 7.0, pp - fwd * 4.0 + side * 4.5, pp - fwd * 2.0, pp - fwd * 4.0 - side * 4.5])
		draw_colored_polygon(pts, Color("#69F0AE"))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 1.2)
