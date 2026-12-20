class_name Contratos
extends Caderno
## Os tres moldes de contrato da v1 (cacada, escolta e entrega de oleo) e os acontecimentos de estrada.

const PAGA := {"cacada": 60, "escolta": 65, "entrega": 60}
const QUEM := {"cacada": "camara", "escolta": "tropeiros", "entrega": "irmandade"}
const FACCAO := {"camara": "A Câmara", "tropeiros": "Os Tropeiros", "irmandade": "Irmandade da Candeia"}
const CACAS := [["queixada", 4, "um bando de queixadas"], ["guara", 1, "um lobo-guará bravo"], ["sem_nome", 4, "quatro Sem-Nome parados na estrada"], ["bandoleiro", 3, "três bandoleiros"], ["vulto", 3, "três vultos"]]
const VILAS := ["Pouso do Tropeiro", "Curral Velho", "Três Porteiras", "Arraial do Pequi", "Boa Esperança"]
## acontecimentos de estrada: chance relativa, e se so no Breu
const ENCONTROS := {"saci": [3, true], "tropeiro": [3, false], "sentado": [2, true], "pedagio": [4, false], "velha": [2, false], "mascate": [3, false]}

var _caca: Array = []
var _proximo := 240.0
var _encontro := ""

func lista() -> Dictionary:
	var c: Dictionary = e().marcas.get("contrato", {})
	if c.is_empty():
		return {}
	return {"contrato": {nome = c.titulo, tipo = "contrato", passos = {1: c.texto, 2: "Receba no quadro da casa de câmara."}}}

func onde(_id: String, passo: int) -> Vector3:
	var c: Dictionary = e().marcas.contrato
	return Vector3(c.onde[0], 0, c.onde[1]) if passo == 1 else gente("Quitéria Lobo")

## Tres contratos por dia, os mesmos para todo mundo que olhar o quadro naquele dia.
func quadro() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("quadro%d" % e().dia)
	var l := []
	var usados := {}
	var tipos := ["cacada", "escolta", "entrega"]
	for i in 3:
		var t: String = tipos[i]
		var v: String = VILAS[r.randi() % VILAS.size()]
		while usados.has(v):
			v = VILAS[r.randi() % VILAS.size()]
		usados[v] = true
		var p := vila(v)
		var c := {tipo = t, vila = v, paga = roundi(PAGA[t] * (0.9 + 0.3 * r.randf())), dia = e().dia}
		match t:
			"cacada":
				var k: Array = CACAS[r.randi() % CACAS.size()]
				var a := r.randf() * TAU
				c.bicho = k[0]
				c.quantos = k[1]
				c.onde = [p.x + cos(a) * 260.0, p.z + sin(a) * 260.0]
				c.titulo = "Caçada: " + k[2]
				c.texto = "Vença ou espante %s perto de %s." % [k[2], v]
			"escolta":
				c.onde = [p.x, p.z]
				c.titulo = "Escolta até " + v
				c.texto = "Leve o viajante em segurança até %s." % v
			"entrega":
				var f := _fogo_isolado(p)
				c.onde = [f.x, f.z]
				c.titulo = "Entrega de óleo"
				c.texto = "Leve 2 frascos ao acampamento perto de %s antes que o fogo apague." % v
		l.append(c)
	return l

func _fogo_isolado(p: Vector3) -> Vector3:
	var melhor := Vector3.ZERO
	var m2 := INF
	for i in Dados.mundo.lugares.size():
		var l: Array = Dados.mundo.lugares[i]
		if l[2] == "acampamento" and int(l[3]) == 0 and i != Secundarias.CAMPO_DE_ROSALVO:
			var d := Vector2(l[0] - p.x, l[1] - p.z).length()
			if d < m2:
				m2 = d
				melhor = Vector3(l[0], 0, l[1])
	return melhor

func aceitar(c: Dictionary) -> void:
	if not e().marcas.get("contrato", {}).is_empty() and not m.feita("contrato"):
		jogo().hud.avisar("Um contrato por vez", "", 2.4)
		return
	c.resta = 600.0
	e().marcas["contrato"] = c
	e().marcas.missoes["contrato"] = 0
	m.ir("contrato", 1)

func preparar(id: String, passo: int) -> void:
	if id != "contrato" or passo != 1:
		return
	var c: Dictionary = e().marcas.contrato
	var p := Vector3(c.onde[0], 0, c.onde[1])
	match c.tipo:
		"cacada":
			m.gatilho("contrato.caca", p, 75.0, func() -> void:
				_caca = jogo().nascer(c.bicho, firme(p, 30.0, 4.0), int(c.quantos), 4.0)
				for b: Criatura in _caca:
					b.mansa = false)
		"escolta":
			_comecar_escolta(p)
		"entrega":
			if not c.has("frascos"):
				c.frascos = 2
			var f := Obra.new()
			f.torno(Vector3.ZERO, [[.35, 0], [.40, .1], [.30, .35]], 10, "pedra", "cinza")
			m.pontos.por("contrato.fogo", no_chao(p + Vector3(2.5, 0, 1)), "Entregar o óleo", func() -> void: _cumpriu(), f.erguer())

func _comecar_escolta(p: Vector3) -> void:
	if is_instance_valid(m.seguindo):
		return
	var b := Boneco.new("morador2")
	b.cores(Color("#a6663d"), Color("#4b5a6b"), Color(Boneco.PELES[3]))
	var s := Companhia.new(jogo(), b, "O viajante")
	jogo().add_child(s)
	s.global_position = no_chao(jog().global_position + Vector3(2, 0, 2))
	s.vel = 5.2
	m.seguindo = s
	var de := jog().global_position
	m.gatilho("contrato.meio", Trilha.em(de, p, 0.5), 55.0, func() -> void:
		jogo().hud.fala("O viajante", "Tem gente no escuro. Está ouvindo?")
		for c in jogo().nascer("sem_nome" if randf() < .5 else "bandoleiro", jog().global_position + jog().frente() * 24.0, 3, 4.0):
			c.acordar())
	m.gatilho("contrato.chegou", p, 45.0, func() -> void:
		if is_instance_valid(m.seguindo) and m.seguindo.global_position.distance_to(jog().global_position) < 30.0:
			jogo().hud.fala("O viajante", "Cheguei. Cheguei mesmo. Deus lhe pague, que eu só pago metade.")
			m.seguindo.queue_free()
			m.seguindo = null
			_cumpriu())

func _cumpriu() -> void:
	m.ir("contrato", 2)

func receber() -> void:
	var c: Dictionary = e().marcas.contrato
	e().marcas.fama[QUEM[c.tipo]] = int(e().marcas.fama.get(QUEM[c.tipo], 0)) + 1
	jogo().jog.ficha.vintens += int(c.paga)
	jogo().hud.ganhou("vinténs", int(c.paga))
	jogo().ganhar(12 * Jogo.nivel_em(vila(c.vila)))
	jogo().hud.avisar(c.titulo, "Pago. %s agradece." % FACCAO[QUEM[c.tipo]], 3.4)
	m.limpar("contrato")
	e().marcas.missoes.erase("contrato")
	e().marcas["contrato"] = {}
	var f: Array = e().marcas.get("feitos_hoje", [])
	if not f.is_empty() and int(f[0]) != e().dia:
		f.clear()
	f.append(e().dia)
	e().marcas["feitos_hoje"] = f

func desistir() -> void:
	m.limpar("contrato")
	if is_instance_valid(m.seguindo) and m.seguindo.nome == "O viajante":
		m.seguindo.queue_free()
		m.seguindo = null
	e().marcas.missoes.erase("contrato")
	e().marcas["contrato"] = {}

func evento(tipo: String, o_que: Variant) -> void:
	if tipo in ["matou", "espantou"] and o_que in _caca:
		_caca.erase(o_que)
		if _caca.is_empty() and m.em("contrato") == 1:
			_cumpriu()
	elif tipo == "morreu":
		_caca.clear()
		_encontro = ""
		if m.em("contrato") == 1:
			m.limpar("contrato")
			preparar("contrato", 1)

func passar(dt: float) -> void:
	var c: Dictionary = e().marcas.get("contrato", {})
	if not c.is_empty() and c.tipo == "entrega" and m.em("contrato") == 1:
		c.resta -= dt
		if c.resta <= 0.0:
			jogo().hud.avisar("O fogo apagou", "O contrato foi perdido", 4.0)
			desistir()
	_proximo -= dt
	if _proximo <= 0.0:
		_proximo = 60.0
		if _encontro == "" and m.feita("legua") and m.seguindo == null and jog().em_combate <= 0.0 and Graus.na_estrada(Vector2(jog().global_position.x, jog().global_position.z), 12.0) and not Graus.luz_forte(Vector2(jog().global_position.x, jog().global_position.z), e()):
			_proximo = randf_range(260.0, 420.0)
			_sortear()

# ---------------------------------------------------------------- acontecimentos de estrada
func _sortear() -> void:
	var escuro := jogo().breu.grau > 0
	var vistos: Array = e().marcas.get("encontros", [])
	var bons := []
	for k: String in ENCONTROS:
		if (not ENCONTROS[k][1] or escuro) and (k == "pedagio" or k not in vistos):
			for i in ENCONTROS[k][0]:
				bons.append(k)
	if bons.is_empty():
		return
	encontrar(bons[randi() % bons.size()])

func encontrar(qual: String) -> void:
	_encontro = qual
	var d := Vector3(jog().velocity.x, 0, jog().velocity.z).normalized() if jog().velocity.length() > 1.0 else jog().frente()
	var p := no_chao(jog().global_position + d * 48.0 + d.cross(Vector3.UP) * 3.5)
	var nome: String = {"saci": "O Saci", "tropeiro": "Um tropeiro dormindo", "sentado": "Um Sem-Nome sentado", "pedagio": "Um bandoleiro", "velha": "Uma velha de cachimbo", "mascate": "Um mascate de estrada"}[qual]
	m.ator(nome, p, atan2(-(jog().global_position.x - p.x), -(jog().global_position.z - p.z)))
	var l: Array = e().marcas.get("encontros", [])
	l.append(qual)
	e().marcas["encontros"] = l
	m.gatilho("encontro.longe", p, 0.1, Callable())
	m.acoes_depois(150.0, func() -> void: _sumir(nome))

func _sumir(nome: String) -> void:
	m.sai(nome)
	_encontro = ""

func assuntos(nome: String) -> Array:
	var l := []
	match nome:
		"Quitéria Lobo":
			if m.feita("legua"):
				l.append(["Ver o quadro de contratos", jogo().menu.abrir.bind("Contratos")])
		"O Saci":
			l.append(["O que você tem aí?", func() -> void: m.dizer(nome, ["Coisa achada. Coisa perdida é a mesma coisa, só muda quem conta.", "Um anel que escuta cobra antes de você. Cem vinténs. Ou pechincha, que eu gosto."], Callable(), [
				["Pago cem.", _saci.bind(100)], ["Dou quarenta, e conto uma piada.", _saci.bind(40)], ["Não quero nada.", func() -> void:
					if jog().mochila.tirar("Óleo de Mamona"):
						jogo().hud.avisar("Falta um frasco de óleo na mochila", "", 3.6)
					_sumir.call_deferred(nome)]])])
		"Um tropeiro dormindo":
			l.append(["Dar meia medida de óleo", func() -> void:
				jog().ficha.oleo = maxf(0.0, jog().ficha.oleo - 0.5)
				var i := jogo().lugar_por_ver(jog().global_position)
				m.dizer(nome, ["Hã? Ah, luz. Deus lhe pague. A minha apagou e eu achei melhor não abrir os olhos.", "Em troca lhe conto uma coisa: vi pedra amontoada para aqueles lados. Marquei no seu mapa."], func() -> void:
					if i >= 0:
						e().vistos["l%d" % i] = true
					_sumir(nome))])
		"Um Sem-Nome sentado":
			l.append(["Sentar ao lado por um instante", func() -> void: m.dizer(nome, ["(Ele segura um sapato de criança com as duas mãos. Não olha para a luz. Olha para o sapato.)", "(Passa um tempo. Quando você se levanta, ele levanta o sapato um pouco, como quem mostra.)"], func() -> void:
				jogo().ganhar(10)
				_sumir(nome))])
		"Uma velha de cachimbo":
			l.append(["Dar fogo", func() -> void: m.dizer(nome, ["Obrigada, %s." % jog().ficha.nome, "(Você não disse o seu nome.)"], func() -> void:
				jog().ficha.brasa = jog().ficha.brasa_max()
				_sumir(nome))])
		"Um bandoleiro":
			var q := 10 * Jogo.nivel_em(jog().global_position)
			l.append(["Pagar %d vinténs" % q, func() -> void:
				if jog().ficha.vintens < q:
					m.dizer(nome, ["Com esse bolso? Passe logo, antes que eu tenha pena."], func() -> void: _sumir(nome))
				else:
					jog().ficha.vintens -= q
					m.dizer(nome, ["Gente fina. Boa estrada."], func() -> void: _sumir(nome))])
			if e().marcas.get("anistia", false):
				l.append(["Rosalvo agora é da ronda.", func() -> void: m.dizer(nome, ["O Trinca? De farda?", "Então eu não estive aqui."], func() -> void: _sumir(nome))])
			l.append(["Não pago nada.", func() -> void:
				var p := jogo().moradores.onde_esta(nome)
				_sumir(nome)
				jogo().menu.fechar()
				for c in jogo().nascer("bandoleiro", p, 3, 3.0):
					c.acordar()])
		"Um mascate de estrada":
			l.append(["O que é isso de óleo que não acaba?", func() -> void: m.dizer(nome, ["Óleo que não acaba! Fórmula do meu avô. Vinte e cinco o frasco, e só tenho três.", "(É sebo com corante. Dá para ver a fumaça daqui.)"], Callable(), [
				["Comprar mesmo assim.", func() -> void:
					if jog().ficha.vintens >= 25:
						jog().mochila.comprar("Óleo de Sebo", 25)
					_sumir.call_deferred(nome)], ["Isso é sebo.", func() -> void: m.dizer(nome, ["Fale baixo! Tome, leve um, e esqueça a minha cara."], func() -> void:
						jog().mochila.por("Óleo de Sebo")
						_sumir(nome))]])])
	return l

func _saci(q: int) -> void:
	if jog().ficha.vintens < q:
		m.dizer("O Saci", ["Fiado, só amanhã. E amanhã, por aqui, anda sumindo."], func() -> void: _sumir("O Saci"))
		return
	jog().ficha.vintens -= q
	jog().mochila.por_peca("Anel de Chocalho" if not _tem("Anel de Chocalho") else "Presa no Barbante")
	m.dizer("O Saci", ["Feito." if q == 100 else "Quarenta e uma piada ruim. Faz tempo que ninguém me contava uma ruim.", "Vá pela direita no próximo marco. Ou pela esquerda. Eu nunca acerto."], func() -> void: _sumir("O Saci"))

func _tem(n: String) -> bool:
	return jog().ficha.usa(n) or jog().mochila.pecas.any(func(p: Dictionary) -> bool: return p.nome == n)
