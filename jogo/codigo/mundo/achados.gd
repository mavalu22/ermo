class_name Achados
extends Node3D
## Baus, o que as criaturas deixam e o que se colhe. Aparecem so perto do jogador.

signal pegou(nome: String, quantos: int)

const PERTO := 90.0
const CEL := 48.0
## o que se colhe nos Campos: malha, cor, escala, chance por celula, e onde nasce
const COLHEITA := {
	"Mamona": {malha = "arbusto", cor = "#7c3b3a", e = 1.25, chance = 0.30, onde = "estrada", q = [2, 4]},
	"Arnica-do-Campo": {malha = "flores", cor = "#e0b63a", e = 1.1, chance = 0.10, onde = "campo", q = [1, 3]},
	"Lenha": {malha = "", cor = "#7a5a3c", e = 1.0, chance = 0.16, onde = "arvore", q = [2, 4]},
	"Cera de Abelha": {malha = "colmeia", cor = "#c99a3f", e = 1.0, chance = 0.05, onde = "arvore", q = [1, 2]},
	"Pequi": {malha = "pequi", cor = "#8fa03c", e = 1.0, chance = 0.34, onde = "Arraial do Pequi", q = [2, 4]},
	"Ferro Pardo": {malha = "veio", cor = "#7d4630", e = 1.0, chance = 0.85, onde = "caverna", q = [2, 3]},
	"Cristal de Rocha": {malha = "cristal", cor = "#dfe9ee", e = 1.0, chance = 0.22, onde = "caverna", q = [1, 1]},
}
## folheto que ensina magia, no primeiro bau aberto de cada tipo de lugar
const FOLHETOS := {"acampamento": "Baga de Mamona", "ruina": "Pirilampo"}
const BAUS := {"ruina": 2, "caverna": 2, "acampamento": 1}
## pecas com lugar certo, uma de cada: tipo de lugar -> nome
const CERTOS := {"ruina": ["Chuço de Porteira"], "caverna": ["Presa no Barbante"], "vila": ["Bodoque de Menino", "Dedal de Costureira"]}

class Achado:
	var no: Node3D
	var tipo := ""                          ## bau, queda ou colheita
	var chave := ""
	var itens := {}
	var pecas: Array = []
	var vintens := 0
	var dura := INF
	var folheto := ""

var mundo: Mundo
var estado: Estado
var jog: Jogador
var vivos: Array[Achado] = []
var _por_chave := {}
var _vez := 0.0
static var _malhas := {}

func abrir(m: Mundo, e: Estado, j: Jogador) -> void:
	mundo = m
	estado = e
	jog = j

func passo(dt: float) -> void:
	for a in vivos.duplicate():
		a.dura -= dt
		if a.dura <= 0.0 or not is_instance_valid(a.no):
			_tirar(a)
		elif a.tipo == "queda" and a.no.global_position.distance_to(jog.global_position) < 1.5 and a.dura < 598.5:
			_pegar(a)
	_vez -= dt
	if _vez <= 0.0:
		_vez = 0.7
		_rever()

func _rever() -> void:
	var p := jog.global_position
	for a in vivos.duplicate():
		if a.tipo != "queda" and a.no.global_position.distance_to(p) > PERTO * 1.4:
			_tirar(a)
	for i in Dados.mundo.lugares.size():
		var l: Array = Dados.mundo.lugares[i]
		if BAUS.has(l[2]) and absf(l[0] - p.x) < PERTO and absf(l[1] - p.z) < PERTO:
			for k in BAUS[l[2]]:
				_bau("bau%d_%d" % [i, k], l[2], Vector2(l[0], l[1]), k, i)
			if l[2] == "caverna":
				_em_volta("Ferro Pardo", Vector2(l[0], l[1]), i, 5)
				_em_volta("Cristal de Rocha", Vector2(l[0], l[1]), i, 1)
	for v: Dictionary in Dados.mundo.povoados:
		if v.t != "cidade" and Vector2(v.x - p.x, v.z - p.z).length() < v.raio + PERTO:
			for k in 2:
				_bau("vila_%s_%d" % [v.n, k], "vila", Vector2(v.x, v.z) + Vector2.from_angle(hash(v.n) % 628 / 100.0 + k * 2.4) * v.raio * 0.62, k, hash(v.n))
	var cx := floori(p.x / CEL)
	var cz := floori(p.z / CEL)
	for j in range(cz - 2, cz + 3):
		for i in range(cx - 2, cx + 3):
			_colher_da_celula(i, j)

func _livre(chave: String, dias: int) -> bool:
	return not _por_chave.has(chave) and (not estado.vencidos.has(chave) or estado.dia - int(estado.vencidos[chave]) >= dias)

# ---------------------------------------------------------------- baus
func _bau(chave: String, lugar: String, centro: Vector2, k: int, semente: int) -> void:
	if not _livre(chave, 9999):
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(chave)
	var onde := centro + Vector2.from_angle(r.randf() * TAU) * (3.5 if lugar != "vila" else 0.0)
	var a := Achado.new()
	a.tipo = "bau"
	a.chave = chave
	a.vintens = r.randi_range(5, 12)
	if r.randf() < 0.60:
		_soma(a.itens, ["Garrafada de Arnica", "Óleo de Mamona", "Caldo de Mocotó", "Contrapeçonha", "Pote de Sebo", "Broa de Mel"][r.randi() % 6], 1)
	if r.randf() < 0.50:
		_soma(a.itens, ["Ferro Pardo", "Couro Cru", "Trapo", "Cera de Abelha", "Osso"][r.randi() % 5], r.randi_range(2, 4))
	if r.randf() < 0.25:
		a.pecas.append([["Facão de Roçado", "Guiada de Vaqueiro", "Arco de Caça", "Vara de Acender", "Lida de Roça", "Rodela de Sola"][r.randi() % 6], ["tronco", "pes", "cabeca", "maos"][r.randi() % 4]])
	var lista: Array = CERTOS.get(lugar, [])
	if k == 0 and not lista.is_empty():
		var qual: String = lista[absi(semente) % lista.size()]
		if not estado.marcas.has("achou_" + qual):
			a.pecas = [[qual, ""]]
	if k == 0 and FOLHETOS.has(lugar) and FOLHETOS[lugar] not in jog.ficha.magias:
		a.folheto = FOLHETOS[lugar]
	a.no = _objeto("bau", Color("#6b4a2e"), 1.0)
	_por(a, onde, r.randf() * TAU)

# ---------------------------------------------------------------- colheita
func _colher_da_celula(i: int, j: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(i, j))
	var p := Vector2((i + r.randf()) * CEL, (j + r.randf()) * CEL)
	if Dados.regioes[Dados.indice(p.x, p.y)] != 0:
		return
	for nome: String in COLHEITA:
		var c: Dictionary = COLHEITA[nome]
		if c.onde == "caverna" or r.randf() > c.chance:
			continue
		var chave := "%s_%d_%d" % [nome, i, j]
		if not _livre(chave, 2):
			continue
		var q := p + Vector2(r.randf_range(-9, 9), r.randf_range(-9, 9))
		match c.onde:
			"estrada":
				if not Graus.na_estrada(q, 22.0) or Graus.na_estrada(q, 6.5):
					continue
			"campo":
				if Graus.na_estrada(q, 40.0):
					continue
			"arvore":
				pass
			_:
				var v := Dados.povoado(c.onde)
				if Vector2(v.x, v.z).distance_to(q) > 520.0:
					continue
		if _na_vila(q):
			continue
		_planta(nome, chave, q, r)
		return

func _em_volta(nome: String, centro: Vector2, semente: int, quantos: int) -> void:
	for k in quantos:
		var chave := "%s_l%d_%d" % [nome, semente, k]
		if not _livre(chave, 3):
			continue
		var r := RandomNumberGenerator.new()
		r.seed = hash(chave)
		if r.randf() > COLHEITA[nome].chance:
			continue
		_planta(nome, chave, centro + Vector2.from_angle(r.randf() * TAU) * r.randf_range(7.0, 13.0), r)

func _na_vila(q: Vector2) -> bool:
	for v: Dictionary in Dados.mundo.povoados:
		if Vector2(v.x, v.z).distance_to(q) < v.raio * 1.2:
			return true
	return false

func _planta(nome: String, chave: String, q: Vector2, r: RandomNumberGenerator) -> void:
	if mundo.na_agua(q.x, q.y):
		return
	var c: Dictionary = COLHEITA[nome]
	var a := Achado.new()
	a.tipo = "colheita"
	a.chave = chave
	a.itens = {nome: r.randi_range(c.q[0], c.q[1])}
	a.no = _objeto(c.malha if c.malha else "lenha", Color(c.cor), c.e * r.randf_range(0.9, 1.15))
	_por(a, q, r.randf() * TAU)

# ---------------------------------------------------------------- quedas
## Sorteia o que a criatura deixa e poe no chao.
func deixar(c: Criatura, chance := 1.0) -> void:
	var t: Dictionary = Tabelas.t().quedas.get(c.dados.nome, {})
	if t.is_empty():
		return
	var a := Achado.new()
	a.tipo = "queda"
	a.dura = 600.0
	for q: Array in t.itens:
		if randf() < q[1] * chance and (chance >= 1.0 or q[0].begins_with("Pelo") or q[0].begins_with("Pena")):
			_soma(a.itens, q[0], 2 if c.has_meta("rende_mais") else 1)
	a.vintens = int(t.vintens) * c.nivel if chance >= 1.0 else 0
	if c.flechas > 0 and chance >= 1.0:     # de cada tres que acertam, duas voltam
		_soma(a.itens, "Flecha de Caça", maxi(1, roundi(c.flechas * 2.0 / 3.0)))
	if c.especie == "bandoleiro" and chance >= 1.0 and randf() < 0.04 and not estado.marcas.has("achou_Rabo de Galo"):
		a.pecas.append(["Rabo de Galo", ""])
	if a.itens.is_empty() and a.vintens == 0 and a.pecas.is_empty():
		return
	a.no = _objeto("queda", Color("#d8b25a"), 1.0)
	_por(a, Vector2(c.global_position.x, c.global_position.z), 0.0, c.global_position.y)

func _soma(d: Dictionary, n: String, q: int) -> void:
	d[n] = d.get(n, 0) + q

# ---------------------------------------------------------------- corpo dos objetos
func _por(a: Achado, q: Vector2, giro: float, y := -9999.0) -> void:
	add_child(a.no)
	a.no.global_position = Vector3(q.x, mundo.altura(q.x, q.y) if y < -9000.0 else y, q.y)
	a.no.rotation.y = giro
	vivos.append(a)
	if a.chave:
		_por_chave[a.chave] = a

func _tirar(a: Achado) -> void:
	vivos.erase(a)
	_por_chave.erase(a.chave)
	if is_instance_valid(a.no):
		a.no.queue_free()

static func _malha(tipo: String) -> Array:
	if _malhas.has(tipo):
		return _malhas[tipo]
	var l := []                             # [malha, posicao, giro em graus, e folha?]
	match tipo:
		"arbusto", "flores":
			l.append([load("res://gerado/malhas/%s_copa_0.res" % tipo), Vector3.ZERO, Vector3.ZERO, true])
		"bau":
			var b := BoxMesh.new()
			b.size = Vector3(.82, .42, .52)
			var t := CylinderMesh.new()
			t.top_radius = .26
			t.bottom_radius = .26
			t.height = .82
			t.radial_segments = 16
			var f := BoxMesh.new()
			f.size = Vector3(.10, .14, .06)
			l = [[b, Vector3(0, .21, 0), Vector3.ZERO, false], [t, Vector3(0, .42, 0), Vector3(0, 0, 90), false], [f, Vector3(0, .40, .27), Vector3.ZERO, false]]
		"lenha":
			for k in 5:
				var c := CylinderMesh.new()
				c.top_radius = .075
				c.bottom_radius = .085
				c.height = 1.05
				c.radial_segments = 8
				l.append([c, Vector3(0, .08 + .14 * (k / 3), -.17 + .17 * (k % 3) + .08 * (k / 3)), Vector3(0, k * 7 - 14, 90), false])
		"veio", "cristal":
			l.append([load("res://gerado/malhas/rocha2_tronco_1.res"), Vector3(0, -.1, 0), Vector3.ZERO, false])
		"colmeia", "pequi":
			var s := SphereMesh.new()
			s.radius = .20 if tipo == "colmeia" else .11
			s.height = s.radius * (2.6 if tipo == "colmeia" else 2.0)
			for k in (1 if tipo == "colmeia" else 4):
				l.append([s, Vector3(cos(k * 1.7) * .25 * minf(k, 1), s.radius, sin(k * 1.7) * .25 * minf(k, 1)), Vector3.ZERO, false])
		"queda":
			var s := SphereMesh.new()
			s.radius = .15
			s.height = .26
			l.append([s, Vector3(0, .13, 0), Vector3.ZERO, false])
	_malhas[tipo] = l
	return l

func _objeto(tipo: String, cor: Color, escala: float) -> Node3D:
	var n := Node3D.new()
	var mt := StandardMaterial3D.new()
	mt.albedo_color = cor
	mt.roughness = 0.35 if tipo == "cristal" else 0.9
	if tipo == "queda" or tipo == "cristal":
		mt.emission_enabled = true
		mt.emission = cor
		mt.emission_energy_multiplier = 0.9 if tipo == "queda" else 0.25
	for p: Array in _malha(tipo):
		var m := MeshInstance3D.new()
		m.mesh = p[0]
		m.position = p[1]
		m.rotation_degrees = p[2]
		m.material_override = mundo.mat_folha if p[3] else mt
		n.add_child(m)
	n.scale = Vector3.ONE * escala * ({"veio": 0.55, "cristal": 0.35}.get(tipo, 1.0) as float)
	return n

# ---------------------------------------------------------------- pegar
func mais_perto(p: Vector3, longe := 2.2) -> Achado:
	var melhor: Achado = null
	var m := longe
	for a in vivos:
		if a.tipo == "queda":
			continue
		var d := a.no.global_position.distance_to(p)
		if d < m:
			m = d
			melhor = a
	return melhor

func convite(a: Achado) -> String:
	return "Abrir o baú" if a.tipo == "bau" else "Colher " + a.itens.keys()[0]

func pegar(a: Achado) -> void:
	_pegar(a)

func _pegar(a: Achado) -> void:
	for n: String in a.itens:
		var q := jog.mochila.por(n, a.itens[n])
		if q > 0:
			pegou.emit(n, q)
		else:
			pegou.emit(n + " não coube", 0)
	for p: Array in a.pecas:
		jog.mochila.por_peca(p[0], p[1] if Tabelas.grupo(p[0]) == "armaduras" else "")
		estado.marcas["achou_" + p[0]] = true
		pegou.emit(p[0], 1)
	if a.folheto and a.folheto not in jog.ficha.magias:
		jog.ficha.magias.append(a.folheto)
		pegou.emit("Folheto de magia: " + a.folheto, 1)
	if a.vintens > 0:
		jog.ficha.vintens += a.vintens
		pegou.emit("vinténs", a.vintens)
	if a.chave:
		estado.vencidos[a.chave] = estado.dia
	_tirar(a)
