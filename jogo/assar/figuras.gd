extends SceneTree
## Corpos com ossos e objetos de mao.

func _initialize() -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://gerado/bruto/figuras.json"))
	var b := FileAccess.get_file_as_bytes("res://gerado/bruto/figuras.bin")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://gerado/figuras"))
	var ruins := 0
	for nome: String in dados.malhas:
		var d: Dictionary = dados.malhas[nome]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _fatia(b, d.p).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = _fatia(b, d.n).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = _fatia(b, d.uv).to_vector2_array()
		a[Mesh.ARRAY_COLOR] = _fatia(b, d.ao).to_color_array()
		a[Mesh.ARRAY_CUSTOM0] = _fatia(b, d.c)
		a[Mesh.ARRAY_INDEX] = _fatia(b, d.i).to_int32_array()
		if d.has("os"):
			a[Mesh.ARRAY_BONES] = _fatia(b, d.os).to_int32_array()
			a[Mesh.ARRAY_WEIGHTS] = _fatia(b, d.pe).to_float32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var arq := "res://gerado/figuras/%s.res" % nome
		ResourceSaver.save(m, arq, ResourceSaver.FLAG_COMPRESS)
		var g: Array = ResourceLoader.load(arq, "", ResourceLoader.CACHE_MODE_IGNORE).surface_get_arrays(0)
		if g[Mesh.ARRAY_VERTEX].size() != int(d.v) or (d.has("os") and g[Mesh.ARRAY_WEIGHTS].size() != int(d.v) * 4):
			ruins += 1
	var f := FileAccess.open("res://gerado/figuras/ossos.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({ossos = dados.ossos, bichos = dados.bichos}))
	f.close()
	print("figuras: %d, %d ruins no disco" % [dados.malhas.size(), ruins])
	if ruins == 0:
		print("PRONTO")
	quit(0 if ruins == 0 else 1)

func _fatia(b: PackedByteArray, r: Array) -> PackedByteArray:
	return b.slice(int(r[0]), int(r[0]) + int(r[1]))
