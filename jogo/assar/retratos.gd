extends SceneTree
## Comprime os retratos das arvores em camadas.

func _initialize() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://gerado/mundo/retratos.json"))
	var lado := int(info.lado)
	var tam := lado * lado * 4
	var certo := true
	for tipo in ["cor", "nor"]:
		var b := FileAccess.get_file_as_bytes("res://gerado/bruto/retratos_%s.rgba" % tipo)
		var camadas: Array[Image] = []
		var cheias := 0
		for i in int(info.camadas):
			var im := Image.create_from_data(lado, lado, false, Image.FORMAT_RGBA8, b.slice(i * tam, (i + 1) * tam))
			if _tem_desenho(im, tipo):
				cheias += 1
			im.generate_mipmaps()
			im.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB if tipo == "cor" else Image.COMPRESS_SOURCE_GENERIC)
			camadas.append(im)
		var caixa := Resource.new()
		caixa.set_meta("camadas", camadas)
		var arq := "res://gerado/retratos_%s.res" % tipo
		ResourceSaver.save(caixa, arq, ResourceSaver.FLAG_COMPRESS)
		var lidas: Array = ResourceLoader.load(arq, "", ResourceLoader.CACHE_MODE_IGNORE).get_meta("camadas")
		if lidas.size() != int(info.camadas) or cheias != lidas.size() or lidas[-1].get_data() != camadas[-1].get_data():
			certo = false
		print("retratos_%s: %d camadas, %d com desenho" % [tipo, lidas.size(), cheias])
	if certo:
		print("PRONTO")
	quit(0 if certo else 1)

## Na cor, a transparencia recorta a arvore. No relevo ela separa folha de tronco, entao vale a variacao da cor.
func _tem_desenho(im: Image, tipo: String) -> bool:
	if tipo == "cor":
		return im.get_used_rect().size.y > im.get_height() / 4
	var tons := {}
	for y in range(0, im.get_height(), 6):
		for x in range(0, im.get_width(), 6):
			tons[im.get_pixel(x, y).to_rgba32() >> 8] = true
	return tons.size() > 20
