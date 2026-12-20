extends SceneTree
## Junta os PNG dos materiais e das folhas em texturas de camadas, comprimidas.

var certo := true

func _initialize() -> void:
	var t := Time.get_ticks_msec()
	var nomes := {"cor_": [], "rel_": [], "folha_": []}
	var fonte := FileAccess.get_file_as_string("res://../planejamento/maquete/texturas.js")
	var busca := RegEx.create_from_string("(?m)^  \\[\"(\\w+)\", [\\d.]+, [\\d.]+, `")
	for m in busca.search_all(fonte):
		nomes["cor_"].append(m.get_string(1))
	nomes["rel_"] = nomes["cor_"]
	nomes["folha_"] = ["folhas", "folhinhas", "flores", "agulha", "fronde", "leque", "banana", "galhos", "capim", "milho", "florzinha", "mato"]
	for tipo: String in nomes:
		var camadas: Array[Image] = []
		for n: String in nomes[tipo]:
			var im := Image.load_from_file(ProjectSettings.globalize_path("res://gerado/bruto/texturas/%s%s.png" % [tipo, n]))
			im.generate_mipmaps()
			im.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC if tipo == "rel_" else Image.COMPRESS_SOURCE_SRGB)
			camadas.append(im)
		_salvar(camadas, tipo.trim_suffix("_"))
	var ruido := Image.load_from_file(ProjectSettings.globalize_path("res://gerado/bruto/texturas/ruido.png"))
	ruido.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(ruido), "res://gerado/ruido.res")
	print("texturas: %d materiais, %.1f s" % [nomes["cor_"].size(), (Time.get_ticks_msec() - t) / 1000.0])
	certo = certo and nomes["cor_"].size() == 20
	if certo:
		print("PRONTO")
	quit(0 if certo else 1)

func _salvar(camadas: Array[Image], nome: String) -> void:
	# guarda as imagens, e o jogo monta a textura ao abrir: sem janela o Godot nao devolve as camadas
	var caixa := Resource.new()
	caixa.set_meta("camadas", camadas)
	var arq := "res://gerado/%s.res" % nome
	var erro := ResourceSaver.save(caixa, arq, ResourceSaver.FLAG_COMPRESS)
	var lidas: Array = ResourceLoader.load(arq, "", ResourceLoader.CACHE_MODE_IGNORE).get_meta("camadas")
	var bytes := 0
	for i in lidas.size():
		bytes += lidas[i].get_data_size()
		if not lidas[i].is_compressed() or lidas[i].get_size() != camadas[i].get_size() or lidas[i].get_data() != camadas[i].get_data():
			certo = false
	if erro != OK or lidas.size() != camadas.size():
		certo = false
	print("  %s: %d camadas, %.1f MB na placa, %s" % [nome, lidas.size(), bytes / 1e6, "iguais no disco" if certo else "DIFERENTES"])
