extends Control
## Selecionar uma arena só atualiza a seleção. O botão de início, fora da
## área de rolagem, é o único que inicia a partida.

@onready var content: BoxContainer = $Margin/RootVBox/Content
@onready var summary: PanelContainer = $Margin/RootVBox/Content/SummaryPanel
@onready var stage: Control = $Margin/RootVBox/Content/SummaryPanel/VBox/Top/Stage
@onready var hero_title: Label = $Margin/RootVBox/Content/SummaryPanel/VBox/Top/Info/HeroTitle
@onready var skin_lbl: Label = $Margin/RootVBox/Content/SummaryPanel/VBox/Top/Info/SkinLbl
@onready var diff_lbl: Label = $Margin/RootVBox/Content/SummaryPanel/VBox/Top/Info/DiffLbl
@onready var btn_powers: Button = $Margin/RootVBox/Content/SummaryPanel/VBox/Top/Info/BtnPowers
@onready var powers: PowerList = $Margin/RootVBox/Content/SummaryPanel/VBox/Powers
@onready var maps: ScrollContainer = $Margin/RootVBox/Content/Maps
@onready var maps_box: VBoxContainer = $Margin/RootVBox/Content/Maps/MapsList
@onready var btn_back: Button = $Margin/RootVBox/Footer/BtnBack
@onready var btn_skins: Button = $Margin/RootVBox/Footer/BtnSkins
@onready var btn_start: Button = $Margin/RootVBox/Footer/BtnStart

var _selected_map := "forest"
var _reviewing := false
var _buttons := {}
var _badges := {}


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	UITheme.strong($Margin/RootVBox/Title)
	UITheme.strong(hero_title)
	summary.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.LINE, 1, 16))
	_selected_map = str(SaveManager.data.get("selected_map", "forest"))
	if not GameData.MAPS.has(_selected_map) or not SaveManager.is_map_unlocked(_selected_map):
		_selected_map = "forest"

	UITheme.style_button(btn_back)
	UITheme.style_button(btn_skins)
	UITheme.style_button(btn_powers)
	UITheme.style_primary(btn_start)
	btn_back.pressed.connect(func(): get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/DifficultySelect.tscn"))
	btn_skins.pressed.connect(func():
		RunState.set_meta("skin_return", "res://Scenes/UI/PrepScreen.tscn")
		get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/SkinSelect.tscn")
	)
	btn_start.pressed.connect(_start_run)
	btn_powers.pressed.connect(func():
		_reviewing = not _reviewing
		_show_section()
	)

	_populate_summary()
	get_viewport().size_changed.connect(_resize)
	_resize()
	if not SaveManager.should_show_touch_controls():
		btn_start.grab_focus()


func _populate_summary() -> void:
	var hid := str(SaveManager.data.get("selected_hero", "blaze_kun"))
	var hero: Dictionary = GameData.HEROES[hid]
	var skin_id := SaveManager.get_equipped_skin(hid)
	var skin := GameData.get_skin_data(hid, skin_id)
	var difficulty: Dictionary = GameData.DIFFICULTIES[SaveManager.data.get("selected_difficulty", "normal")]
	var preview := HeroPreview3D.new()
	preview.auto_rotate = false
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(preview)
	preview.set_framing(4.6, 1.45, 0.95)
	preview.set_hero(hid, skin_id)
	var aura := GameData.get_cosmetic_aura(str(SaveManager.data.get("equipped_aura", "aura_none")))
	preview.set_aura(aura.color)
	hero_title.text = hero.name
	hero_title.add_theme_color_override("font_color", hero.accent)
	skin_lbl.text = skin.name
	skin_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	diff_lbl.text = "Dificuldade  •  %s" % difficulty.name
	powers.populate(hid)


func _resize() -> void:
	var vp := get_viewport_rect().size
	var vertical := vp.y > vp.x
	var compact := vp.y <= 660
	var side := maxi(20, int((vp.x - 1220) / 2))
	$Margin.add_theme_constant_override("margin_left", side)
	$Margin.add_theme_constant_override("margin_right", side)
	$Margin/RootVBox/Title.add_theme_font_size_override("font_size", 39 if vertical else 31)
	$Margin/RootVBox.add_theme_constant_override("separation", 10 if compact else 16)
	content.vertical = vertical
	stage.custom_minimum_size = Vector2(198, 204) if vertical else (Vector2(105, 112) if compact else Vector2(145, 148))
	hero_title.add_theme_font_size_override("font_size", 33 if vertical else 25)
	skin_lbl.add_theme_font_size_override("font_size", 24 if vertical else 17)
	diff_lbl.add_theme_font_size_override("font_size", 24 if vertical else 17)
	for button in [btn_back, btn_skins, btn_start]:
		button.custom_minimum_size = Vector2(166, 102) if vertical else Vector2(180, 68 if compact else 56)
		button.add_theme_font_size_override("font_size", 26 if vertical else 19)
	btn_start.custom_minimum_size.x = 300
	btn_powers.visible = vertical
	maps_box.add_theme_constant_override("separation", 6 if compact else 10)
	_reviewing = _reviewing and vertical
	_show_section()
	for child in maps_box.get_children():
		maps_box.remove_child(child)
		child.queue_free()
	for id in GameData.MAP_ORDER:
		_add_map(id, vertical, compact)
	_update_selection()
	_reveal_selected.call_deferred()


func _reveal_selected() -> void:
	if maps.visible:
		maps.ensure_control_visible(_buttons[_selected_map])


func _show_section() -> void:
	powers.visible = not content.vertical or _reviewing
	summary.size_flags_vertical = Control.SIZE_EXPAND_FILL if powers.visible else Control.SIZE_FILL
	maps.visible = not _reviewing
	btn_powers.text = "Ver arenas" if _reviewing else "Ver poderes"
	$Margin/RootVBox/Title.text = "Poderes iniciais" if _reviewing else "Escolha a arena"


func _add_map(id: String, vertical: bool, compact: bool) -> void:
	var arena: Dictionary = GameData.MAPS[id]
	var unlocked := SaveManager.is_map_unlocked(id)
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	maps_box.add_child(card)
	var button := Button.new()
	button.disabled = not unlocked
	button.accessibility_name = str(arena.name)
	button.pressed.connect(_select_map.bind(id))
	card.add_child(button)
	_buttons[id] = button

	var padding := MarginContainer.new()
	padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		padding.add_theme_constant_override("margin_" + side, 14 if vertical else (4 if compact else 8))
	card.add_child(padding)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16 if vertical else 12)
	padding.add_child(row)

	var tile := TextureRect.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tile.custom_minimum_size = Vector2.ONE * (98 if vertical else (54 if compact else 74))
	tile.texture = load(arena.tile) as Texture2D
	tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tile.modulate = Color.WHITE if unlocked else Color("#8795B0")
	row.add_child(tile)

	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var heading := HBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_theme_constant_override("separation", 10)
	info.add_child(heading)
	var title := Label.new()
	title.text = arena.name
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 26 if vertical else (16 if compact else 20))
	UITheme.strong(title)
	heading.add_child(title)
	var badge := Label.new()
	badge.text = "Selecionada" if unlocked else str(arena.unlock_hint)
	badge.add_theme_color_override("font_color", UITheme.MINT if unlocked else UITheme.BORDER_GOLD)
	badge.add_theme_font_size_override("font_size", 21 if vertical else 15)
	heading.add_child(badge)
	_badges[id] = badge
	var desc := Label.new()
	desc.text = arena.desc
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 22 if vertical else (14 if compact else 15))
	desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	info.add_child(desc)


func _update_selection() -> void:
	for id in _buttons:
		var button: Button = _buttons[id]
		var active: bool = id == _selected_map
		UITheme.style_button(button, UITheme.MINT if active else UITheme.LINE, Color("#113E49") if active else UITheme.CARD_BG)
		var ring := button.get_theme_stylebox("focus") as StyleBoxFlat
		ring.set_expand_margin_all(0)
		_badges[id].visible = active or button.disabled


func _select_map(id: String) -> void:
	if _selected_map == id or not SaveManager.is_map_unlocked(id):
		return
	_selected_map = id
	SaveManager.data["selected_map"] = id
	SaveManager.save_game()
	_update_selection()


func _start_run() -> void:
	btn_start.disabled = true
	SaveManager.data["selected_map"] = _selected_map
	SaveManager.save_game()
	RunState.start_new_run()
	get_tree().change_scene_to_file.call_deferred("res://Scenes/Gameplay/BattleArena.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _reviewing:
			_reviewing = false
			_show_section()
		else:
			get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/DifficultySelect.tscn")
