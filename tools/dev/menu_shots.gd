extends SceneTree
## Ferramenta de desenvolvimento: abre cada tela de menu e salva uma captura.
## Uso: godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tools/dev/menu_shots.gd -- <prefixo>

const SCENES := [
	"res://Scenes/UI/TitleScreen.tscn",
	"res://Scenes/UI/CharacterSelect.tscn",
	"res://Scenes/UI/SkinSelect.tscn",
	"res://Scenes/UI/DifficultySelect.tscn",
	"res://Scenes/UI/PrepScreen.tscn",
	"res://Scenes/UI/OptionsScreen.tscn",
	"res://Scenes/UI/WaveUpgradeScreen.tscn",
	"res://Scenes/UI/ResultScreen.tscn",
	"res://Scenes/UI/CreditsScreen.tscn",
]

var _idx := -1
var _t := 0.0
var _out := "/tmp/menu"
var _started := false


func _process(delta: float) -> bool:
	if not _started:
		_started = true
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			_out = args[0]
		root.get_node("/root/RunState").start_new_run()
		_next()
		return false
	_t += delta
	if _t > 1.6:
		var img := root.get_texture().get_image()
		img.save_png("%s_%d.png" % [_out, _idx])
		_next()
	return false


func _next() -> void:
	_idx += 1
	_t = 0.0
	if _idx >= SCENES.size():
		quit(0)
		return
	change_scene_to_file(SCENES[_idx])
