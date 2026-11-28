extends CanvasLayer
## Sobreposição global exibindo a marca d'água de desenvolvimento em todas as telas.


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	var lbl := Label.new()
	lbl.text = "SENDO DESENVOLVIDO POR ZACK MAGNUM"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lbl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lbl.offset_left = -460.0
	lbl.offset_top = -34.0
	lbl.offset_right = -14.0
	lbl.offset_bottom = -8.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.42))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12, 0.72))
	lbl.add_theme_constant_override("outline_size", 3)
	add_child(lbl)
