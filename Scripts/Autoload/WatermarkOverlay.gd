extends CanvasLayer
## Sobreposição global exibindo a marca d'água de desenvolvimento em todas as telas.

var _lbl: Label


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	_lbl = Label.new()
	_lbl.text = "SENDO DESENVOLVIDO POR ZACK MAGNUM"
	_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl.add_theme_font_size_override("font_size", 12)
	_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.40))
	_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12, 0.72))
	_lbl.add_theme_constant_override("outline_size", 3)
	add_child(_lbl)

	SaveManager.touch_mode_changed.connect(func(_on: bool): _update_position())
	get_viewport().size_changed.connect(_update_position)
	_update_position()


func _update_position() -> void:
	if _lbl == null:
		return
	var touch_on := SaveManager.should_show_touch_controls()
	if touch_on:
		_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_lbl.offset_left = -220.0
		_lbl.offset_right = 220.0
		_lbl.offset_top = -26.0
		_lbl.offset_bottom = -4.0
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_lbl.offset_left = -460.0
		_lbl.offset_right = -14.0
		_lbl.offset_top = -32.0
		_lbl.offset_bottom = -6.0
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
