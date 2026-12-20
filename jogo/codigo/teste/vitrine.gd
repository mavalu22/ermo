class_name Vitrine
extends Node3D
## Corpos e gestos lado a lado, para julgar de uma vez. Uso: --vitrine=pasta

const CORPOS := ["vaqueiro", "vaqueira", "mateiro", "mateira", "acendedor", "acendedora", "bandoleiro", "bandoleira", "sem_nome", "custodia", "morador1", "morador2", "morador3", "morador4", "moradora1", "moradora2", "moradora3", "moradora4", "novica", "irmao"]
const PANOS := ["#b8c7cf", "#8c3b2f", "#d9c08a", "#4d6b86", "#e3ddcc", "#6f7d4a", "#a6663d", "#5c4a6b"]
## folha: gestos, arma, guarda, duas maos, corpo
const FOLHAS := {
	"facao": [["corte1", "corte2", "corte3", "pesado", "bloquear", "aparar"], "facao", "uma_mao", false, "vaqueiro"],
	"lanca": [["estocada1", "estocada2", "estocada_pesada", "apanhar", "rolar", "cair"], "lanca", "lanca", true, "vaqueira"],
	"gestos": [["beber", "lancar", "erguer", "fincar", "gritar", "bater_chao"], "", "nada", false, "mateiro"],
	"inimigos": [["mao_estendida", "agarrar", "talho_alto", "rasteira", "aberto", "colher"], "facao", "nada", false, "bandoleiro"],
}
var cam := Camera3D.new()

func montar(pasta: String) -> void:
	Dados.carregar()
	var obj := ShaderMaterial.new()
	obj.shader = load("res://sombreadores/objeto.gdshader")
	obj.set_shader_parameter("cores", Dados.camadas("cor"))
	obj.set_shader_parameter("relevos", Dados.camadas("rel"))
	obj.set_shader_parameter("ruido", load("res://gerado/ruido.res"))
	Boneco.preparar(obj)
	add_child(Ceu.new())
	var chao := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(200, 200)
	chao.mesh = pl
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#8c8674")
	chao.material_override = mt
	add_child(chao)
	add_child(cam)
	cam.make_current()
	if pasta.ends_with("bichos"):
		await _bichos(pasta, chao)
		get_tree().quit()
		return
	await _corpos(pasta)
	chao.visible = false
	for nome: String in FOLHAS:
		await _folha(pasta, nome)
	await _passos(pasta)
	get_tree().quit()

## cores de cada bicho: principal, segunda, terceira
const BICHOS := {"guara": ["#8f5638", "#2a211c", "#d8ccb4"], "queixada": ["#5b4f46", "#3a302a", "#cfc4b0"], "porca": ["#6a5346", "#8d6f5e", "#8d6f5e"], "tamandua": ["#8d8172", "#6b6055", "#8d8172"], "burro": ["#8b7b6b", "#57493e", "#cfc4b0"], "mula": ["#3b2b22", "#241b17", "#3b2b22"], "boi": ["#b5a68e", "#8d7a66", "#cfb89a"], "cascavel": ["#a98e62", "#54432f", "#a98e62"], "vulto": ["#26232b", "#15131a", "#26232b"]}

func _bichos(pasta: String, chao: Node3D) -> void:
	var g := Node3D.new()
	add_child(g)
	var x := -8.4
	for n: String in BICHOS:
		var b := Bicho.new(n)
		b.cores(Color(BICHOS[n][0]), Color(BICHOS[n][1]), Color(BICHOS[n][2]))
		b.enrolada = 1.0 if n == "cascavel" else 0.0
		b.position = Vector3(x, 0, -1.6 if n in ["porca", "mula", "boi", "burro"] else 0.6)
		b.rotation.y = PI / 2 + .55
		x += 1.2 + b.comp * .55
		g.add_child(b)
	var a := Boneco.new("arranca")
	a.cores(Color("#4a3a30"), Color("#6b5648"))
	a.scale = Vector3.ONE * 1.45
	a.position = Vector3(x + .4, 0, -1.0)
	a.rotation.y = PI + .5
	g.add_child(a)
	var h := Boneco.new("vaqueiro")
	h.position = Vector3(-9.6, 0, 0)
	h.rotation.y = PI
	g.add_child(h)
	cam.fov = 30
	await _foto(Vector3(0, 2.4, 21), Vector3(0, 1.0, 0), pasta + "/todos.jpg")
	cam.fov = 14
	await _foto(Vector3(-2, 1.8, 20), Vector3(-6.4, .9, 0), pasta + "/perto1.jpg")
	await _foto(Vector3(2, 1.8, 20), Vector3(0.2, 1.0, 0), pasta + "/perto2.jpg")
	await _foto(Vector3(6, 1.8, 20), Vector3(6.6, 1.2, 0), pasta + "/perto3.jpg")
	g.queue_free()
	chao.visible = false
	for folha: Array in [["guara", ["andar", "correr", "bote", "mordida", "cair"]], ["queixada", ["andar", "correr", "raspar", "dentada", "aberto"]], ["tamandua", ["andar", "em_pe", "abraco", "patada", "cair"]], ["mula", ["andar", "correr", "coice", "empinar", "dobrar"]], ["cascavel", ["andar", "avisar", "bote", "mordida", "cair"]], ["vulto", ["andar", "sorvo", "atravessar", "aberto", "cair"]], ["porca", ["andar", "correr", "fucada", "espojar", "aberto"]]]:
		var q := Node3D.new()
		add_child(q)
		var f := Bicho.new(folha[0])
		var larg := maxf(f.comp * 1.9, f.alto * 1.5) + .3
		f.free()
		for l in 5:
			for c in 6:
				var b := Bicho.new(folha[0])
				b.cores(Color(BICHOS[folha[0]][0]), Color(BICHOS[folha[0]][1]), Color(BICHOS[folha[0]][2]))
				b.position = Vector3((c - 2.5) * larg, (2 - l) * larg * .78, 0)
				b.rotation.y = PI / 2 + .25
				q.add_child(b)
				b.set_process(false)
				var gesto: String = folha[1][l]
				b.enrolada = 1.0 if gesto in ["avisar", "bote"] else 0.0
				b.bravo = b.enrolada
				if gesto in ["andar", "correr"]:
					b.vel = Vector3(0, 0, -b.alto * (1.2 if gesto == "andar" else 6.0))
					for k in 60 + c * 4:
						b.avancar(.0167 if gesto == "andar" else .006)
				else:
					b.ritmo = 0.0
					b.tocar(gesto, true, c / 5.0)
					for k in 40:
						b.avancar(.1)
		cam.fov = 30
		await _foto(Vector3(0, larg * .12, larg * 8.6), Vector3(0, larg * .12, 0), "%s/%s.jpg" % [pasta, folha[0]])
		q.queue_free()

func _corpos(pasta: String) -> void:
	var grupo := Node3D.new()
	add_child(grupo)
	for i in CORPOS.size():
		var b := Boneco.new(CORPOS[i])
		b.cores(Color(PANOS[i * 3 % 8]), Color(PANOS[(i * 5 + 3) % 8]), Color(Boneco.PELES[i % 6]))
		b.position = Vector3((i % 10 - 4.5) * .95, 0, (i / 10) * -2.0)
		b.rotation.y = PI + .35 * (1 if i % 2 else -1)
		grupo.add_child(b)
	cam.fov = 30
	await _foto(Vector3(0, 1.9, 11.5), Vector3(0, .95, -1), pasta + "/corpos.jpg")
	cam.fov = 16
	await _foto(Vector3(.4, 1.7, 8.0), Vector3(-3.2, 1.25, 0), pasta + "/de-perto.jpg")
	grupo.queue_free()

func _folha(pasta: String, nome: String) -> void:
	var f: Array = FOLHAS[nome]
	var g := Node3D.new()
	add_child(g)
	for l in f[0].size():
		for c in 7:
			var b := Boneco.new(f[4])
			b.guarda = f[2]
			if f[1]:
				b.segurar("mao_d", f[1])
			b.cores(Color("#d9c08a"), Color("#5a4632"))
			b.duas_maos = f[3]
			b.position = Vector3((c - 3) * 2.0, (2.5 - l) * 2.3, 0)
			b.rotation.y = PI / 2 + .5
			g.add_child(b)
			b.set_process(false)
			b.ritmo = 0.0
			b.tocar(f[0][l], true, c / 6.0)
			for k in 40:
				b.avancar(.1)
	cam.fov = 30
	await _foto(Vector3(0, .9, 27), Vector3(0, .9, 0), "%s/%s.jpg" % [pasta, nome])
	g.queue_free()

func _passos(pasta: String) -> void:
	var g := Node3D.new()
	add_child(g)
	for l in 4:
		for c in 8:
			var b := Boneco.new("mateiro")
			b.cores(Color("#d9c08a"), Color("#5a4632"))
			b.position = Vector3((c - 3.5) * 1.6, (1.5 - l) * 2.5, 0)
			b.rotation.y = PI / 2 + .3
			g.add_child(b)
			b.set_process(false)
			if l == 3:
				b.segurar("mao_e", "arco", Vector3(0, -.055, .02), Vector3.ZERO)
			b.aplicar(Pose.andar(c / 8.0, [1.6, 6.0, 2.2, 3.2][l], Pose.de(Pose.GUARDAS["arco" if l == 3 else "nada"]), l == 3, 1.0 if l == 2 else 0.0, false))
	cam.fov = 26
	await _foto(Vector3(0, .9, 24), Vector3(0, .9, 0), pasta + "/passos.jpg")

func _foto(de: Vector3, para: Vector3, arq: String) -> void:
	cam.look_at_from_position(de, para)
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(arq, .9)
	print("foto ", arq)
