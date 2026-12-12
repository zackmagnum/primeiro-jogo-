extends Control
## Tela de Créditos com informações do projeto, personagens originais e controles.

@onready var panel: PanelContainer = $Margin/RootVBox/Panel
@onready var body_lbl: Label = $Margin/RootVBox/Panel/BodyLbl
@onready var btn_back: Button = $Margin/RootVBox/BtnBack


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.LINE, 1, 16))
	UITheme.style_button(btn_back)
	btn_back.pressed.connect(func(): get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/TitleScreen.tscn"))

	$Margin.add_theme_constant_override("margin_bottom", 38)
	$Margin/RootVBox/Title.text = "Créditos"
	UITheme.strong($Margin/RootVBox/Title)
	body_lbl.text = (
		"ANIME WAVE HEROES\nDesenvolvido por Zack Magnum\n\n"
		+ "Zack   •   Fogo e explosões\n"
		+ "Black   •   Velocidade e críticos\n"
		+ "AnaDark   •   Magia e cura\n"
		+ "Jiraiu   •   Combos e impacto\n"
		+ "Kakazi   •   Tecnologia e mobilidade\n\n"
		+ "Produzido em Godot 4.5 com modelos 3D procedurais.\n"
		+ "Seu progresso fica salvo neste dispositivo."
	)
	resized.connect(_layout)
	_layout()
	btn_back.grab_focus()


func _layout() -> void:
	var tall := size.y > size.x
	body_lbl.add_theme_font_size_override("font_size", 26 if tall else 19)
	btn_back.custom_minimum_size = Vector2(380, 100) if tall else Vector2(230, 54)
	btn_back.add_theme_font_size_override("font_size", 26 if tall else 18)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file.call_deferred("res://Scenes/UI/TitleScreen.tscn")
