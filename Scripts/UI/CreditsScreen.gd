extends Control
## Tela de Créditos com informações do projeto, personagens originais e controles.

@onready var panel: PanelContainer = $Margin/RootVBox/Panel
@onready var body_lbl: Label = $Margin/RootVBox/Panel/BodyLbl
@onready var btn_back: Button = $Margin/RootVBox/BtnBack


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_CYAN, 2, 16))
	UITheme.style_button(btn_back, UITheme.BORDER_PINK)
	btn_back.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/UI/TitleScreen.tscn"))

	body_lbl.text = (
		"ANIME WAVE HEROES\n"
		+ "RPG de Ação 3D Offline — Modo de Ondas\n\n"
		+ "Heróis:\n"
		+ "• Zack (Fogo & Explosões)\n"
		+ "• Black (Velocidade & Críticos)\n"
		+ "• AnaDark (Magia & Suporte)\n"
		+ "• Jiraiu (Combos & Impacto)\n"
		+ "• Kakazi (Tecnologia & Mobilidade)\n\n"
		+ "Desenvolvido por Zack Magnum\n"
		+ "Motor: Godot 4.5 (GDScript) — modelos 3D procedurais\n"
		+ "Progresso, Skins e Cosméticos salvos 100% offline.\n"
		+ "Suporte completo a Teclado + Mouse e Controle (Gamepad)."
	)
	btn_back.grab_focus()
