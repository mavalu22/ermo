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
	await _corpos(pasta)
	chao.visible = false
	for nome: String in FOLHAS:
		await _folha(pasta, nome)
	await _passos(pasta)
	get_tree().quit()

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
