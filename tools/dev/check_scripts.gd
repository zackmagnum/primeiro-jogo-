extends SceneTree
## Ferramenta de desenvolvimento: carrega todos os scripts e cenas para detectar erros de parse.

var _done := false


func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	_run()
	return false


func _run() -> void:
	var files: Array[String] = []
	_collect("res://Scripts", files)
	_collect("res://Scenes", files)
	var bad := 0
	for f in files:
		var r = load(f)
		if r == null:
			bad += 1
			printerr("FALHOU: ", f)
		elif r is GDScript and not (r as GDScript).can_instantiate():
			bad += 1
			printerr("NAO INSTANCIA: ", f)
	print("checados: %d, falhas: %d" % [files.size(), bad])
	quit(1 if bad > 0 else 0)


func _collect(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		_collect(dir + "/" + sub, out)
	for f in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			out.append(dir + "/" + f)
