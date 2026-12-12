extends Control
## Menu de Opções: Volume da Música/SFX, Tela Cheia, Mira Automática,
## Tremor de Câmera e Remapeamento de Controles + Resumo Gamepad.

@onready var music_slider: HSlider = $Margin/RootVBox/ColumnsScroll/Columns/AudioPanel/VBox/MusicSlider
@onready var music_val_lbl: Label = $Margin/RootVBox/ColumnsScroll/Columns/AudioPanel/VBox/MusicLbl
@onready var sfx_slider: HSlider = $Margin/RootVBox/ColumnsScroll/Columns/AudioPanel/VBox/SFXSlider
@onready var sfx_val_lbl: Label = $Margin/RootVBox/ColumnsScroll/Columns/AudioPanel/VBox/SFXLbl
@onready var fullscreen_chk: CheckButton = $Margin/RootVBox/ColumnsScroll/Columns/AudioPanel/VBox/FullscreenChk
@onready var shake_chk: CheckButton = $Margin/RootVBox/ColumnsScroll/Columns/AudioPanel/VBox/ShakeChk
@onready var autoaim_chk: CheckButton = $Margin/RootVBox/ColumnsScroll/Columns/AudioPanel/VBox/AutoAimChk
@onready var touch_mode_btn: Button = $Margin/RootVBox/ColumnsScroll/Columns/AudioPanel/VBox/TouchModeBtn

@onready var binds_box: VBoxContainer = $Margin/RootVBox/ColumnsScroll/Columns/ControlsPanel/VBox/Scroll/BindsBox
@onready var reset_binds_btn: Button = $Margin/RootVBox/ColumnsScroll/Columns/ControlsPanel/VBox/ResetBtn
@onready var back_btn: Button = $Margin/RootVBox/Footer/BtnBack

var _listening_action: String = ""
var _listening_button: Button = null


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	UITheme.strong($Margin/RootVBox/Title)
	$Margin/RootVBox/Title.text = "Opções"
	$Margin/RootVBox/ColumnsScroll.follow_focus = true
	$Margin/RootVBox/ColumnsScroll/Columns/AudioPanel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.LINE, 1, 14))
	$Margin/RootVBox/ColumnsScroll/Columns/ControlsPanel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.LINE, 1, 14))
	if touch_mode_btn:
		UITheme.style_button(touch_mode_btn, UITheme.BORDER_CYAN)
		_refresh_touch_mode_button()
		touch_mode_btn.pressed.connect(_on_touch_mode_pressed)

	music_slider.value = float(SaveManager.get_option("music_vol", 0.30)) * 100.0
	sfx_slider.value = float(SaveManager.get_option("sfx_vol", 0.42)) * 100.0
	fullscreen_chk.button_pressed = bool(SaveManager.get_option("fullscreen", false))
	shake_chk.button_pressed = bool(SaveManager.get_option("screen_shake", true))
	autoaim_chk.button_pressed = bool(SaveManager.get_option("auto_aim", true))

	_update_vol_labels()

	music_slider.value_changed.connect(func(v: float):
		SaveManager.set_option("music_vol", v / 100.0)
		AudioManager.set_bus_linear("Music", v / 100.0)
		_update_vol_labels()
	)
	sfx_slider.value_changed.connect(func(v: float):
		SaveManager.set_option("sfx_vol", v / 100.0)
		AudioManager.set_bus_linear("SFX", v / 100.0)
		_update_vol_labels()
	)
	sfx_slider.drag_ended.connect(func(_changed: bool): AudioManager.play_sfx("coin", 0.0, 0.0))

	fullscreen_chk.toggled.connect(func(on: bool): SaveManager.set_option("fullscreen", on))
	shake_chk.toggled.connect(func(on: bool): SaveManager.set_option("screen_shake", on))
	autoaim_chk.toggled.connect(func(on: bool): SaveManager.set_option("auto_aim", on))

	UITheme.style_button(reset_binds_btn, UITheme.BORDER_GOLD)
	UITheme.style_button(back_btn)
	reset_binds_btn.pressed.connect(func():
		SaveManager.reset_keybinds()
		_build_keybind_rows()
	)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/TitleScreen.tscn"))

	_build_quality_button()
	_build_keybind_rows()
	resized.connect(_layout)
	back_btn.grab_focus()


var _quality_btn: Button = null


func _build_quality_button() -> void:
	_quality_btn = Button.new()
	_quality_btn.custom_minimum_size = Vector2(0, 40)
	UITheme.style_button(_quality_btn, UITheme.BORDER_GOLD)
	var vbox: Node = autoaim_chk.get_parent()
	vbox.add_child(_quality_btn)
	vbox.move_child(_quality_btn, autoaim_chk.get_index() + 1)
	_refresh_quality_button()
	_quality_btn.pressed.connect(func():
		var q: String = str(SaveManager.get_option("graphics_quality", "auto"))
		var nxt := "high" if q == "auto" else ("low" if q == "high" else "auto")
		SaveManager.set_option("graphics_quality", nxt)
		_refresh_quality_button()
	)


func _refresh_quality_button() -> void:
	var q: String = str(SaveManager.get_option("graphics_quality", "auto"))
	var txt := "Automáticos"
	if q == "high":
		txt = "Alta qualidade"
	elif q == "low":
		txt = "Leves"
	_quality_btn.text = "Gráficos • " + txt


func _update_vol_labels() -> void:
	music_val_lbl.text = "Volume da Música: %d%%" % int(roundf(music_slider.value))
	sfx_val_lbl.text = "Volume dos Efeitos (SFX): %d%%" % int(roundf(sfx_slider.value))


func _build_keybind_rows() -> void:
	for c in binds_box.get_children():
		c.queue_free()

	for action in SaveManager.DEFAULT_KEYBINDS.keys():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		binds_box.add_child(row)

		var lbl := Label.new()
		lbl.text = str(SaveManager.ACTION_LABELS.get(action, action))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(176, 34)
		var kc := SaveManager.get_action_primary_keycode(action)
		btn.text = OS.get_keycode_string(kc)
		btn.clip_text = true
		if action == "dodge" and kc == KEY_SHIFT:
			btn.text = "Shift"
		UITheme.style_button(btn, UITheme.BORDER_CYAN)
		btn.pressed.connect(func():
			_listening_action = action
			_listening_button = btn
			btn.text = "Tecla?"
		)
		row.add_child(btn)
	_layout()


func _input(event: InputEvent) -> void:
	if _listening_action.is_empty():
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/TitleScreen.tscn")
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		var code := kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
		SaveManager.set_custom_keybind(_listening_action, code)
		_listening_action = ""
		_listening_button = null
		_build_keybind_rows()
		get_viewport().set_input_as_handled()


func _refresh_touch_mode_button() -> void:
	if not touch_mode_btn:
		return
	var mode: String = str(SaveManager.get_option("touch_controls", "auto"))
	var label_txt := "Automático"
	if mode == "always":
		label_txt = "Sempre Ativo"
	elif mode == "off":
		label_txt = "Desativado"
	touch_mode_btn.text = "Toque • " + label_txt


func _on_touch_mode_pressed() -> void:
	var mode: String = str(SaveManager.get_option("touch_controls", "auto"))
	var next_mode := "always"
	if mode == "always":
		next_mode = "off"
	elif mode == "off":
		next_mode = "auto"
	SaveManager.set_option("touch_controls", next_mode)
	_refresh_touch_mode_button()

func _layout() -> void:
	var tall := size.y > size.x
	var cols: BoxContainer = $Margin/RootVBox/ColumnsScroll/Columns
	cols.vertical = tall
	var side := maxi(24, roundi((size.x - 1180.0) / 2.0))
	$Margin.add_theme_constant_override("margin_left", side)
	$Margin.add_theme_constant_override("margin_right", side)
	$Margin.add_theme_constant_override("margin_bottom", 38)
	$Margin/RootVBox/Title.add_theme_font_size_override("font_size", 39 if tall else 30)
	cols.get_node("ControlsPanel/VBox/Hdr").text = "Teclado"
	cols.get_node("ControlsPanel/VBox/Scroll").vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.get_node("ControlsPanel/VBox/Scroll").horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shake_chk.text = "Tremor de câmera"
	autoaim_chk.text = "Mira automática"
	for label in cols.find_children("*", "Label", true, false):
		label.add_theme_font_size_override("font_size", 23 if tall else 16)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for control in cols.find_children("*", "Button", true, false) + [back_btn]:
		control.custom_minimum_size.y = 88 if tall else 44
		control.add_theme_font_size_override("font_size", 24 if tall else 16)
	for slider in [music_slider, sfx_slider]:
		slider.custom_minimum_size.y = 60 if tall else 24
	back_btn.custom_minimum_size = Vector2(380, 100) if tall else Vector2(230, 54)
