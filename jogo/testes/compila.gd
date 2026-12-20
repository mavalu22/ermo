extends SceneTree
## Carrega cada script do jogo: um erro de digitacao aparece aqui, e nao no meio de uma partida.

func _initialize() -> void:
	var ruins := 0
	var n := 0
	for arq in _todos("res://codigo"):
		var s: GDScript = load(arq)
		n += 1
		if s == null or not s.can_instantiate():
			ruins += 1
			print("FALHA " + arq)
	print("compila: %d scripts, %d com erro" % [n, ruins])
	if ruins == 0:
		print("PRONTO")
	quit(0 if ruins == 0 else 1)

func _todos(pasta: String) -> Array:
	var l := []
	for a in DirAccess.get_files_at(pasta):
		if a.ends_with(".gd"):
			l.append(pasta + "/" + a)
	for d in DirAccess.get_directories_at(pasta):
		l += _todos(pasta + "/" + d)
	return l
