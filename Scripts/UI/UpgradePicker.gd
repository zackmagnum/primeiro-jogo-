class_name UpgradePicker
extends ScrollContainer
## A mesma seleção no combate e entre ondas. A tela que hospeda as cartas
## decide quando confirmar a escolha e aplicar seu efeito à partida.

signal selected(choice: Dictionary)

var choices: Array[Dictionary] = []
var current: Dictionary = {}
var _row := BoxContainer.new()
var _buttons: Array[Button] = []
var _tags: Array[Label] = []
var _portrait := false
var _compact := false


func _ready() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	follow_focus = true
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_row.add_theme_constant_override("separation", 16)
	add_child(_row)
	get_viewport().size_changed.connect(_resize)
	_resize()


func _resize() -> void:
	var vp := get_viewport_rect().size
	var portrait := vp.y > vp.x
	var compact := vp.y <= 660
	if portrait == _portrait and compact == _compact:
		return
	_portrait = portrait
	_compact = compact
	_row.vertical = portrait
	if not choices.is_empty():
		var had_focus := get_viewport().gui_get_focus_owner() in _buttons
		_rebuild()
		if had_focus:
			focus_choice()


func offer(options: Array[Dictionary]) -> void:
	choices = options
	current = {}
	_rebuild()
	focus_choice()


func clear_selection() -> void:
	current = {}
	_mark_selected()


func focus_choice() -> void:
	if not _buttons.is_empty() and is_visible_in_tree() and not SaveManager.should_show_touch_controls():
		var index := maxi(choices.find(current), 0)
		_buttons[index].grab_focus()


func _rebuild() -> void:
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_tags.clear()
	for i in choices.size():
		_add_card(i, choices[i])
	_mark_selected()


func _add_card(index: int, choice: Dictionary) -> void:
	# O conteúdo define o tamanho do painel. O botão sob ele ocupa toda a
	# superfície, inclusive os espaços entre ícone e texto.
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_row.add_child(panel)

	var btn := Button.new()
	btn.accessibility_name = "%s. %s. %s" % [choice.title, choice.preview, choice.desc]
	btn.pressed.connect(_select.bind(index))
	panel.add_child(btn)
	_buttons.append(btn)

	var padding := MarginContainer.new()
	padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		padding.add_theme_constant_override("margin_" + side, 22 if _portrait else (13 if _compact else 18))
	panel.add_child(padding)

	var content := BoxContainer.new()
	content.vertical = not _portrait
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 20 if _portrait else 10)
	padding.add_child(content)

	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = UITheme.get_upgrade_icon(choice)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2.ONE * (88 if _portrait else (56 if _compact else 78))
	content.add_child(icon)

	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6 if _compact else 9)
	content.add_child(info)

	var color: Color = choice.color
	_tags.append(_line(info, "", 21 if _portrait else 15, color.lightened(0.25)))
	UITheme.strong(_line(info, choice.title, 30 if _portrait else (21 if _compact else 24), UITheme.TEXT_LIGHT))
	_line(info, choice.preview, 25 if _portrait else 18, UITheme.BORDER_CYAN)
	var desc := _line(info, choice.desc, 23 if _portrait else (16 if _compact else 18), UITheme.TEXT_MUTED)
	if not _portrait:
		desc.custom_minimum_size.y = 70 if _compact else 78


func _line(parent: Container, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _portrait else HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _select(index: int) -> void:
	current = choices[index]
	_mark_selected()
	selected.emit(current)


func _mark_selected() -> void:
	var touch := SaveManager.should_show_touch_controls()
	for i in choices.size():
		var active: bool = choices[i] == current
		var accent := UITheme.BORDER_CYAN if active else Color("#33465F")
		var fill := Color("#123F51") if active else UITheme.CARD_BG
		UITheme.style_button(_buttons[i], accent, fill)
		# O foco ocupa o lado de dentro da carta para não ser cortado na rolagem.
		var ring := _buttons[i].get_theme_stylebox("focus") as StyleBoxFlat
		ring.set_expand_margin_all(0)
		var hint := "" if touch else "%d   " % (i + 1)
		if active:
			hint = "Selecionada   •   "
		_tags[i].text = hint + str(choices[i].tag)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var index := int((event as InputEventKey).keycode) - KEY_1
	if index >= 0 and index < choices.size():
		get_viewport().set_input_as_handled()
		_select(index)
