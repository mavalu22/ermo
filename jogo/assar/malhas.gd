extends SceneTree
## Transforma malhas, agua e pesos de regiao do exportador em recursos do Godot.

func _initialize() -> void:
	var t := Time.get_ticks_msec()
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://gerado/bruto/malhas.json"))
	var b := FileAccess.get_file_as_bytes("res://gerado/bruto/malhas.bin")
	var faces := 0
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
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		ResourceSaver.save(m, "res://gerado/malhas/%s.res" % nome, ResourceSaver.FLAG_COMPRESS)
		var lida: ArrayMesh = ResourceLoader.load("res://gerado/malhas/%s.res" % nome, "", ResourceLoader.CACHE_MODE_IGNORE)
		var g := lida.surface_get_arrays(0) if lida.get_surface_count() == 1 else []
		if g.is_empty() or g[Mesh.ARRAY_VERTEX].size() != int(d.v) or g[Mesh.ARRAY_INDEX].size() != int(d.f) * 3 or g[Mesh.ARRAY_CUSTOM0].size() != int(d.v) * 4:
			ruins += 1
		faces += int(d.f)
	for nome in ["lagos", "rios"]:
		var f := FileAccess.get_file_as_bytes("res://gerado/bruto/%s.f32" % nome).to_float32_array()
		var v := PackedVector3Array()
		var c := PackedFloat32Array()
		var n := PackedVector3Array()
		for i in range(0, f.size(), 6):
			v.append(Vector3(f[i], f[i + 1], f[i + 2]))
			n.append(Vector3.UP)
			c.append_array([f[i + 3], f[i + 4], f[i + 5], 0.0])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_CUSTOM0] = c
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		ResourceSaver.save(m, "res://gerado/%s.res" % nome, ResourceSaver.FLAG_COMPRESS)
	for k in 2:
		var im := Image.create_from_data(1024, 1024, false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes("res://gerado/bruto/regiao%d.rgba" % k))
		im.generate_mipmaps()
		ResourceSaver.save(ImageTexture.create_from_image(im), "res://gerado/regiao%d.res" % k)
	print("malhas: %d, com %d faces, %d ruins no disco, %.1f s" % [dados.malhas.size(), faces, ruins, (Time.get_ticks_msec() - t) / 1000.0])
	if ruins == 0:
		print("PRONTO")
	quit(0 if ruins == 0 else 1)

func _fatia(b: PackedByteArray, r: Array) -> PackedByteArray:
	return b.slice(int(r[0]), int(r[0]) + int(r[1]))
