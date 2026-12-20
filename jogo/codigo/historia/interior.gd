class_name Interior
extends Node3D
## A cripta e a nave da matriz, onde o jogo comeca. Ficam bem acima do mapa, fechadas, para nao disputar espaco com a cidade.

const ONDE := Vector3(0, 1200, 0)
const NAVE := Vector3(0, 6.0, -30.0)
const NICHOS := [["vaqueiro", "Pegar o laço", "Vaqueiro"], ["mateiro", "Pegar o arco", "Mateiro"], ["acendedor", "Pegar a vara de acender", "Acendedor"], ["ferreiro", "", "Ferreiro"], ["raizeiro", "", "Raizeiro"], ["cantador", "", "Cantador"]]

var nichos: Array[Vector3] = []
var espelho := Vector3.ZERO
var escada := Vector3.ZERO
var porta := Vector3.ZERO
var entrada := Vector3.ZERO
var braseiro := Vector3.ZERO
var objetos: Array[Node3D] = []

func montar() -> void:
	global_position = ONDE
	_cripta()
	_nave()

func _cripta() -> void:
	var o := Obra.new()
	o.caixa(Vector3(0, 0, 0), Vector3(13, 4.2, 15), "cantaria", "cinza", false, 0, true, .75)
	for p: Array in [[Vector3(0, -.3, 0), Vector3(13.6, .3, 15.6)], [Vector3(0, 4.2, 0), Vector3(13.6, .3, 15.6)], [Vector3(6.65, 0, 0), Vector3(.3, 4.2, 15)], [Vector3(-6.65, 0, 0), Vector3(.3, 4.2, 15)], [Vector3(0, 0, 7.65), Vector3(13, 4.2, .3)]]:
		o.solidos.append([p[0] + Vector3(0, p[1].y * .5, 0), p[1], 0.0])
	# a parede do fundo tem o vao da escada
	o.solidos.append([Vector3(-3.95, 2.1, -7.65), Vector3(5.3, 4.2, .3), 0.0])
	o.solidos.append([Vector3(3.95, 2.1, -7.65), Vector3(5.3, 4.2, .3), 0.0])
	o.caixa(Vector3(0, 0, -7.46), Vector3(2.4, 2.7, .08), "ferro", "escuro", false)
	for x: float in [-1.35, 1.35]:
		o.caixa(Vector3(x, 0, -7.3), Vector3(.35, 3.0, .45), "pedra", "cinza", false)
	o.caixa(Vector3(0, 2.75, -7.3), Vector3(3.1, .35, .5), "pedra", "cinza", false)
	for x: float in [-3.4, 3.4]:
		for z: float in [-3.6, 0.6, 4.8]:
			o.torno(Vector3(x, 0, z), [[.46, 0], [.46, .18], [.33, .26], [.30, 3.4], [.48, 3.7], [.48, 4.2]], 12, "pedra", "cinza", 0, true, .8)
	# a pedra em que se acorda
	o.caixa(Vector3(0, 0, 5.4), Vector3(1.2, .72, 2.4), "pedra", "cinza")
	o.caixa(Vector3(0, .72, 5.4), Vector3(1.35, .12, 2.55), "laje", "cinza", false)
	# o braseiro, com cinza ainda morna
	o.torno(Vector3(0, 0, -.6), [[1.15, 0], [1.25, .12], [.55, .30], [.50, .55], [1.35, .95], [1.62, 1.25], [1.56, 1.27], [1.25, 1.02], [0, .98]], 24, "ferro", "escuro", 0, true)
	o.torno(Vector3(0, 0, -.6), [[1.30, 1.05], [.9, 1.12], [.35, 1.20], [0, 1.22]], 18, "pedra", "cinza")
	for i in 14:
		var a := i * 2.4
		o.caixa(Vector3(cos(a) * .28 * (i % 4), 1.13, -.6 + sin(a) * .28 * (i % 4)), Vector3(.10, .07, .08), "casca", "vermelho", false, a)
	braseiro = ONDE + Vector3(0, 1.3, -.6)
	# o espelho de agua
	o.torno(Vector3(4.9, 0, 5.2), [[.95, 0], [.95, .72], [.82, .74], [.80, .60]], 18, "pedra", "cinza", 0, true)
	o.torno(Vector3(4.9, 0, 5.2), [[.80, .64], [0, .64]], 18, "ferro", "azul")
	espelho = ONDE + Vector3(4.9, 0, 5.2)
	# seis nichos, tres de cada lado
	for i in 6:
		var x := -6.1 if i < 3 else 6.1
		var z := -4.6 + (i % 3) * 3.2 - (1.6 if i >= 3 else 0.0)
		if i >= 3:
			z = -5.2 + (i - 3) * 3.0
		o.caixa(Vector3(x, .9, z), Vector3(.55, .12, 1.3), "pedra", "cinza")
		o.caixa(Vector3(x, 2.5, z), Vector3(.55, .25, 1.5), "pedra", "cinza", false)
		for s: float in [-.7, .7]:
			o.caixa(Vector3(x, 0, z + s), Vector3(.5, 2.5, .16), "pedra", "cinza", false)
		if i >= 3:                          # lacrados na primeira versao
			for k in 4:
				o.caixa(Vector3(x - .22 * signf(x), 1.04, z - .42 + k * .28), Vector3(.05, 1.44, .05), "ferro", "escuro", false)
		nichos.append(ONDE + Vector3(x - signf(x) * 1.1, 0, z))
		var m := MeshInstance3D.new()
		m.mesh = load("res://gerado/figuras/mao_%s.res" % ["corda", "arco", "vara", "facao", "cabaca", "candeia"][i]) if i > 0 else _corda()
		m.material_override = Boneco.material
		m.position = Vector3(x - .08 * signf(x), [1.2, 1.75, 1.55, 1.45, 1.35, 1.6][i], z)
		m.rotation = Vector3(.35, 0, 0) if i in [1, 2] else Vector3.ZERO
		m.scale = Vector3.ONE * (.8 if i == 2 else 1.0)
		add_child(m)
		objetos.append(m)
	add_child(o.erguer())
	entrada = ONDE + Vector3(0, .05, 3.2)
	escada = ONDE + Vector3(0, 0, -6.4)
	_luz(Vector3(0, 1.5, -.6), Color("#ff5a24"), 3.2, 0.5)

func _corda() -> Mesh:
	var t := TorusMesh.new()
	t.inner_radius = .15
	t.outer_radius = .21
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#b79a68")
	var a := ArrayMesh.new()
	a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t.get_mesh_arrays())
	a.surface_set_material(0, m)
	return a

func _nave() -> void:
	var o := Obra.new()
	var n := NAVE
	o.caixa(n, Vector3(13, 8.5, 26), "reboco", "creme", false, 0, true, .8)
	for p: Array in [[Vector3(0, -.3, 0), Vector3(13.6, .3, 26.6)], [Vector3(0, 8.5, 0), Vector3(13.6, .3, 26.6)], [Vector3(6.65, 0, 0), Vector3(.3, 8.5, 26)], [Vector3(-6.65, 0, 0), Vector3(.3, 8.5, 26)], [Vector3(0, 0, 13.15), Vector3(13, 8.5, .3)], [Vector3(0, 0, -13.15), Vector3(13, 8.5, .3)]]:
		o.solidos.append([n + p[0] + Vector3(0, p[1].y * .5, 0), p[1], 0.0])
	o.caixa(n + Vector3(0, .005, 0), Vector3(12.9, .02, 25.9), "laje", "cinza", false)
	for x: float in [-4.3, 4.3]:
		for k in 5:
			o.torno(n + Vector3(x, 0, -9.6 + k * 4.8), [[.42, 0], [.42, .3], [.30, .4], [.28, 5.2], [.46, 5.6], [.46, 5.9]], 12, "cantaria", "creme", 0, true, .9)
	for k in 5:                             # bancos
		for x: float in [-2.1, 2.1]:
			var z := -5.5 + k * 2.4
			o.caixa(n + Vector3(x, .42, z), Vector3(2.6, .07, .42), "tabua", "madeira", false)
			o.caixa(n + Vector3(x, .42, z + .2), Vector3(2.6, .55, .05), "tabua", "madeira", false)
			o.solidos.append([n + Vector3(x, .45, z), Vector3(2.6, .9, .5), 0.0])
			for s: float in [-1.2, 1.2]:
				o.caixa(n + Vector3(x + s, 0, z), Vector3(.08, .42, .4), "tabua", "madeira", false)
	o.caixa(n + Vector3(0, 0, 11.0), Vector3(5.0, .4, 3.0), "cantaria", "cinza")      # altar
	o.caixa(n + Vector3(0, .4, 11.6), Vector3(2.6, 1.0, .9), "cantaria", "creme")
	o.caixa(n + Vector3(0, .0, -12.96), Vector3(3.2, 4.4, .1), "tabua", "madeira", false)  # a porta
	for x: float in [-1.75, 1.75]:
		o.caixa(n + Vector3(x, 0, -12.8), Vector3(.35, 4.7, .4), "cantaria", "cinza", false)
	o.caixa(n + Vector3(0, 4.4, -12.8), Vector3(3.9, .45, .45), "cantaria", "cinza", false)
	add_child(o.erguer())
	porta = ONDE + n + Vector3(0, 0, -11.6)
	_luz(n + Vector3(0, 2.2, 10.6), Color("#8fa6d8"), 2.0, 0.6)

func _luz(p: Vector3, cor: Color, energia: float, atenua: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = 7.0
	l.omni_attenuation = atenua + .6
	add_child(l)
