extends SceneTree
## Transforma as grades brutas do exportador nas regioes do Terrain3D.

const N := 8192
const PASSO := 2.0

func _initialize() -> void:
	var t := Time.get_ticks_msec()
	var terreno := Terrain3D.new()
	root.add_child(terreno)
	await process_frame                        # o Terrain3D so cria os dados quando a cena roda
	terreno.vertex_spacing = PASSO
	terreno.region_size = Terrain3D.SIZE_1024
	var altura := _imagem("altura.r32", Image.FORMAT_RF)
	var controle := _imagem("controle.u32", Image.FORMAT_RF)
	var marcas := _imagem("marcas.rgba", Image.FORMAT_RGBA8)
	var meio := N * PASSO / 2.0
	terreno.data.import_images([altura, controle, marcas], Vector3(-meio, 0, -meio), 0.0, 1.0)
	var regioes := terreno.data.get_region_count()
	if regioes != 64:
		push_error("esperava 64 regioes, vieram %d" % regioes)
		quit(1)
		return
	terreno.data.save_directory("res://gerado/terreno")
	# confere o que foi para o disco, e nao o que esta na memoria
	var lido := Terrain3D.new()
	root.add_child(lido)
	lido.vertex_spacing = PASSO
	lido.region_size = Terrain3D.SIZE_1024
	await process_frame
	lido.data.load_directory("res://gerado/terreno")
	if lido.data.get_region_count() != 64:
		push_error("no disco ha %d regioes" % lido.data.get_region_count())
		quit(1)
		return
	var pior := 0.0
	var trocados := 0
	for k in 2000:
		var i := randi() % (N - 2)
		var j := randi() % (N - 2)
		var p := Vector3(i * PASSO - meio, 0, j * PASSO - meio)
		pior = maxf(pior, absf(lido.data.get_height(p) - altura.get_pixel(i, j).r))
		if not lido.data.get_pixel(Terrain3DRegion.TYPE_COLOR, p).is_equal_approx(marcas.get_pixel(i, j)) or lido.data.get_control(p) != _bits(controle.get_pixel(i, j).r):
			trocados += 1
	print("terreno: %d regioes, maior erro de altura %.4f m, %d pontos trocados em 2000, %.1f s" % [regioes, pior, trocados, (Time.get_ticks_msec() - t) / 1000.0])
	if pior < 0.01 and trocados == 0:
		print("PRONTO")
	quit(0 if pior < 0.01 and trocados == 0 else 1)

func _bits(v: float) -> int:
	return PackedFloat32Array([v]).to_byte_array().decode_u32(0)

func _imagem(nome: String, formato: int) -> Image:
	return Image.create_from_data(N, N, false, formato, FileAccess.get_file_as_bytes("res://gerado/bruto/" + nome))
