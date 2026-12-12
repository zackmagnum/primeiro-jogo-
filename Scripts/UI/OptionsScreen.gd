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
	UITheme.bind_responsive_box($Margin/RootVBox/ColumnsScroll/Columns, 900.0)
	$Margin/RootVBox/ColumnsScroll/Columns/AudioPanel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_CYAN, 2, 14))
	$Margin/RootVBox/ColumnsScroll/Columns/ControlsPanel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_PINK, 2, 14))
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
	UITheme.style_button(back_btn, UITheme.BORDER_PINK)
	reset_binds_btn.pressed.connect(func():
		SaveManager.reset_keybinds()
		_build_keybind_rows()
	)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/UI/TitleScreen.tscn"))

	_build_quality_button()
	_build_keybind_rows()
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
	var txt := "Automática"
	if q == "high":
		txt = "Alta (sombras + contornos)"
	elif q == "low":
		txt = "Leve (melhor desempenho)"
	_quality_btn.text = "Qualidade Gráfica 3D: " + txt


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
		btn.custom_minimum_size = Vector2(150, 34)
		var kc := SaveManager.get_action_primary_keycode(action)
		btn.text = OS.get_keycode_string(kc)
		if action == "dodge" and kc == KEY_SHIFT:
			btn.text = "Shift"
		UITheme.style_button(btn, UITheme.BORDER_CYAN)
		btn.pressed.connect(func():
			_listening_action = action
			_listening_button = btn
			btn.text = "Pressione tecla..."
		)
		row.add_child(btn)


func _input(event: InputEvent) -> void:
	if _listening_action.is_empty():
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
	touch_mode_btn.text = "Controles Touch (Mobile): " + label_txt


func _on_touch_mode_pressed() -> void:
	var mode: String = str(SaveManager.get_option("touch_controls", "auto"))
	var next_mode := "always"
	if mode == "always":
		next_mode = "off"
	elif mode == "off":
		next_mode = "auto"
	SaveManager.set_option("touch_controls", next_mode)
	_refresh_touch_mode_button()
