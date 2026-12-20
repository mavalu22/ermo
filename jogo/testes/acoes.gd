extends SceneTree
## Cada magia, habilidade, tecnica e mecanica de classe da primeira versao, usada de verdade contra um alvo.

var falhas := 0
var feitos := 0
var arena: Node3D
var jog: Jogador
var negas: Array = []

func certo(nome: String, ok: bool, extra: Variant = "") -> void:
	feitos += 1
	if not ok:
		falhas += 1
		print("FALHA %s %s" % [nome, extra])

func _initialize() -> void:
	seed(11)
	Boneco.ossos = Dados.ler_json("res://gerado/figuras/ossos.json").ossos
	Boneco.material = ShaderMaterial.new()
	await process_frame
	for t: Callable in [_magias, _magias_de_alvo, _vaqueiro, _mateiro, _acendedor, _passivas, _tecnicas, _arco, _engenhos, _avivar, _montar_no_burro, _tudo_tem_efeito]:
		await t.call()
		if is_instance_valid(arena):
			arena.queue_free()
		Zonas.limpar()
		Criatura._na_vez.clear()
		await process_frame
	print("acoes: %d verificacoes, %d falhas" % [feitos, falhas])
	if falhas == 0:
		print("PRONTO")
	quit(0 if falhas == 0 else 1)

func _nova(classe: String, familia := "") -> void:
	if is_instance_valid(arena):
		arena.queue_free()
	Zonas.limpar()
	Criatura._na_vez.clear()
	arena = Node3D.new()
	root.add_child(arena)
	var chao := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	chao.add_child(c)
	arena.add_child(chao)
	var f := Jogo.ficha_de_partida(classe)
	if familia:
		f.armas.assign([{mao = {familia = familia, nivel = 1, nome = ""}}, {mao = {familia = "facao", nivel = 1, nome = ""}}])
	f.nivel = 6
	f.atributos.tino = 12
	f.atributos.destreza = 0
	f.encher()
	jog = Jogador.new(f, Jogo.mochila_de_partida(f))
	jog.manda = false
	arena.add_child(jog)
	negas = []
	jog.acoes.negou.connect(func(t: String) -> void: negas.append(t))

func _alvo(z: float, especie := "sem_nome", x := 0.0, vida := 9999.0) -> Criatura:
	var c := Especies.criar(especie, 1)
	c.position = Vector3(x, 0, z)
	arena.add_child(c)
	c.set_physics_process(false)
	if vida > 0.0:
		c.vida = vida
		c.vida_max = vida
	c.viu = true
	return c

func _q(n: int) -> void:
	for i in n:
		await physics_frame

## Faz a acao e espera o gesto acabar.
func _usa(n: String, quadros := 110) -> void:
	jog.conjurar(n)
	await _q(quadros)

func _magias() -> void:
	_nova("vaqueiro")
	var c := _alvo(-3.0)
	await _q(3)
	jog.na_luz = false
	var b := jog.ficha.brasa
	await _usa("Clarão")
	certo("Clarão ofusca", c.efeitos.tem("Ofuscado") or c.postura < 40.0)
	certo("Clarão tira 25 de postura do Breu", absf(c.postura - 15.0) < 0.6, c.postura)
	certo("Clarão custa 10 de Brasa", absf(b - jog.ficha.brasa - 10.0) < 0.01, b - jog.ficha.brasa)
	certo("Clarão tem recarga de 12 s", jog.acoes.porque_nao("Clarão") == "Ainda não")
	await _usa("Lâmina Acesa")
	certo("Lâmina Acesa dura 30 s", jog.acoes.lamina > 27.0, jog.acoes.lamina)
	c.global_position = Vector3(0, 0, -1.9)
	c.efeitos.limpar()
	c.vida = 9999.0
	jog.comando.pedir("leve")
	await _q(45)
	var d := 9999.0 - c.vida
	var base := jog.ficha.dano(1.0)
	var espera := base + base * 0.25 * 1.5          # Sem-Nome e fraco contra Fogo
	certo("lâmina soma 25% em Fogo", absf(d - espera) < 0.5 or absf(d - base * 1.5 - base * 0.375) < 0.5, [d, espera])
	jog.ficha.brasa = 100
	await _usa("Revelar")
	certo("Revelar dura 15 s", jog.acoes.revela > 12.0)
	jog.ficha.vida = 30.0
	jog.ficha.brasa = 100
	jog.efeitos.sangue = 0.5
	await _usa("Chá de Arnica", 480)
	certo("Chá cura 20%", absf(jog.ficha.vida - 30.0 - jog.ficha.vida_max() * 0.2) < 1.0, jog.ficha.vida)
	certo("Chá tira Sangrando", jog.efeitos.sangue == 0.0)
	jog.ficha.brasa = 100
	await _usa("Toada de Mutirão", 80)
	certo("toada anima", jog.efeitos.tem("Animado"))
	b = jog.ficha.brasa
	jog.na_luz = false
	await _q(60)
	certo("toada custa 3 por segundo", absf(b - jog.ficha.brasa - 3.0) < 0.3, b - jog.ficha.brasa)
	await _usa("Toada de Mutirão", 80)
	certo("cantar de novo encerra", jog.acoes.sustenta == "")
	jog.ficha.brasa = 5.0
	jog.conjurar("Lâmina Acesa")
	certo("sem Brasa não lança", negas.has("Falta Brasa"))

func _magias_de_alvo() -> void:
	_nova("acendedor")
	var c := _alvo(-9.0)
	await _q(3)
	jog.travar(c)
	var poder := Habilidades.poder(jog.ficha, "candeia", false)
	certo("vara é foco de Candeia", absf(poder - 12.0 * (1 + 0.03 * jog.ficha.atributos.chama)) < 0.01, poder)
	await _usa("Tição", 90)
	var d := 9999.0 - c.vida
	certo("Tição causa 1,8 de Fogo", d >= poder * 1.8 * 1.5 - 0.5, [d, poder * 1.8 * 1.5])
	certo("Tição deixa Queimando", c.efeitos.tem("Queimando"))
	c.efeitos.limpar()
	c.vida = 9999.0
	jog.ficha.brasa = 100
	await _usa("Baga de Mamona", 90)
	certo("Baga envenena", c.efeitos.tem("Envenenado") and c.vida < 9999.0)
	jog.ficha.brasa = 100
	c.global_position = Vector3(0, 0, -6)
	var e := _alvo(-10.0)
	await _usa("Rastilho", 90)
	certo("Rastilho pega a fila", c.vida < 9999.0 - 10.0 and e.vida < 9999.0)
	jog.ficha.brasa = 100
	await _usa("Pirilampo", 70)
	certo("Pirilampo atrai", Zonas.de("pirilampo").size() == 1 and Zonas.de("pirilampo")[0].atrai)
	e.queue_free()
	c.queue_free()
	var g := _alvo(-5.0, "queixada")
	jog.travar(g)
	jog.ficha.brasa = 100
	await _usa("Cantiga de Ninar", 90)
	certo("Cantiga adormece bicho comum", g.efeitos.tem("Dormindo"))
	var v := g.vida
	var r := g.receber({de = jog, tipo = "corte", dano = 10.0, critico = 0.0})
	certo("golpe em quem dorme é crítico e acorda", r.critico and not g.efeitos.tem("Dormindo"), v - g.vida)

func _vaqueiro() -> void:
	_nova("vaqueiro")
	for h: String in Habilidades.do_tronco("vaqueiro"):
		jog.ficha.habilidades[h] = 1
	var c := _alvo(-10.0)
	await _q(3)
	jog.travar(c)
	jog.comando.pedir("classe")
	await _q(60)
	certo("Laço prende comum", c.efeitos.tem("Preso"))
	certo("Laço recarrega em 8 s", jog.acoes.recargas.get("Laço", 0.0) > 6.0)
	c.global_position = Vector3(0, 0, -1.8)
	await _usa("Derrubada", 75)
	certo("Derrubada abre quem está Preso", c.efeitos.tem("Aberto") or c.estado == Criatura.ABERTA)
	c.abrir(0.01)
	await _q(6)
	c.vida = 9999.0
	jog.ficha.folego = 100
	await _usa("Ferro de Marcar", 80)
	certo("Ferro marca por 20 s", jog.acoes.marcado == c and jog.acoes.marcado_resta > 15.0)
	certo("marcado recebe 10% a mais", absf(jog.acoes.bonus_contra(c) - 0.10) < 0.001)
	var b := _alvo(-4.0, "queixada", 2.0)
	jog.ficha.brasa = 100
	await _usa("Aboio", 70)
	certo("Aboio amansa bicho comum", b.efeitos.tem("Manso"))
	certo("e não mexe com Esquecido", not c.efeitos.tem("Manso"))

func _mateiro() -> void:
	_nova("mateiro")
	for h: String in Habilidades.do_tronco("mateiro"):
		jog.ficha.habilidades[h] = 1
	var c := _alvo(-8.0)
	await _q(3)
	jog.travar(c)
	var n := jog.mochila.quantos("Flecha de Caça")
	await _usa("Tiro de Espera", 170)
	certo("Tiro de Espera acerta", 9999.0 - c.vida >= jog.ficha.dano(2.2) * 0.5 - 0.5, [9999.0 - c.vida, jog.ficha.dano(2.2)])
	certo("gasta uma flecha", jog.mochila.quantos("Flecha de Caça") == n - 1)
	jog.ficha.folego = 100
	jog.acoes.recargas.clear()
	jog.conjurar("Tiro de Espera")
	await _q(30)
	jog.comando.mover = Vector2(1, 0)
	await _q(5)
	certo("mover-se cancela e gasta o fôlego", jog.estado == Jogador.LIVRE and jog.ficha.folego < 85.0, [jog.estado, jog.ficha.folego])
	jog.comando.mover = Vector2.ZERO
	jog.ficha.brasa = 100
	await _usa("Arapuca", 160)
	certo("Arapuca armada", jog.acoes._arapucas.size() == 1)
	c.vida = 9999.0
	c.global_position = jog.acoes._arapucas[0].onde
	await _q(5)
	certo("Arapuca prende e fere", c.efeitos.tem("Preso") and c.vida < 9999.0 and jog.acoes._arapucas.is_empty())
	jog.ficha.oleo = 50
	c.efeitos.limpar()
	c.global_position = Vector3(0, 0, -20)
	c.set_physics_process(true)
	c.acordar()
	jog.travar(null)
	await _usa("Isca de Luz", 60)
	var z := Zonas.de("isca")
	certo("Isca gasta 3 medidas", absf(jog.ficha.oleo - 47.0) < 0.1 and z.size() == 1)
	if z.size() == 1:
		var antes := c.global_position.distance_to(z[0].a)
		await _q(150)
		certo("o Esquecido vai até a isca", c.global_position.distance_to(z[0].a) < antes - 1.5, [antes, c.global_position.distance_to(z[0].a)])
	jog.comando.pedir("classe")
	await _q(3)
	certo("F abafa a candeia", jog.acoes.abafada)
	var q := _alvo(-1.6, "queixada")
	q.viu = false
	var r := q.receber({de = jog, tipo = "corte", dano = 10.0, critico = 0.0})
	certo("primeiro golpe abafado é crítico", r.critico)
	certo("Mateiro luta abafado", jog.acoes.abafada)

func _acendedor() -> void:
	_nova("acendedor")
	for h: String in Habilidades.do_tronco("acendedor"):
		jog.ficha.habilidades[h] = 1
	await _q(3)
	jog.ficha.oleo = 100
	jog.comando.pedir("classe")
	await _q(80)
	var z := Zonas.de("pavio")
	certo("Pavio fincado por 5 medidas", z.size() == 1 and absf(jog.ficha.oleo - 95.0) < 0.1)
	certo("Torcida Longa: 80 s", z[0].resta > 77.0, z[0].resta)
	certo("o pavio abriga", Zonas.abrigo(jog.global_position))
	certo("Candeia custa 30% menos dentro dele", absf(jog.acoes.custo_de_brasa("Tição") - 12 * 0.7) < 0.01)
	certo("outras escolas não", jog.acoes.custo_de_brasa("Toada de Mutirão") == 12.0)
	var c := _alvo(-3.6)
	jog.travar(c)
	await _usa("Estocada de Acender", 70)
	certo("Estocada alcança 5 m e queima", c.vida < 9999.0 and c.efeitos.tem("Queimando"))
	c.vida = 9999.0
	c.efeitos.limpar()
	c.global_position = z[0].a + Vector3(0, 0, -1)
	jog.ficha.brasa = 100
	await _usa("Puxar a Chama", 80)
	certo("Puxar a Chama estoura o pavio", Zonas.de("pavio").is_empty() and c.vida < 9999.0 - 20.0, 9999.0 - c.vida)
	jog.ficha.brasa = 100
	await _usa("Cordão de Luz", 90)
	var l := Zonas.de("cordao")
	certo("Cordão de 8 m", l.size() == 1 and absf(l[0].a.distance_to(l[0].b) - 8.0) < 0.2)
	if l.size() == 1:
		c.global_position = l[0].a + Vector3(0, 0, 9)
		await _q(3)
		c.efeitos.limpar()
		c.global_position = l[0].a.lerp(l[0].b, 0.5)
		await _q(3)
		certo("quem é do Breu fica Ofuscado no cordão", c.efeitos.tem("Ofuscado"))
	for i in 4:
		jog.global_position = Vector3(i * 8.0, 0, 20)
		jog.comando.pedir("classe")
		await _q(80)
	certo("no máximo 3 pavios", Zonas.de("pavio").size() == 3, Zonas.de("pavio").size())

func _passivas() -> void:
	_nova("vaqueiro")
	jog.ficha.habilidades["Mão de Rédea"] = 2
	certo("Mão de Rédea: laço de 16 m", jog.acoes.alcance_do_laco() == 16.0)
	jog.ficha.habilidades["Nó Cego"] = 3
	var c := _alvo(-2.0, "sem_nome", 0.0, 20.0)
	await _q(2)
	c.efeitos.aplicar("Preso")
	jog.acoes.recargas["Laço"] = 8.0
	c.receber({de = jog, tipo = "corte", dano = 99.0})
	jog.acoes.morreu_uma(c)
	certo("Nó Cego devolve 4 s", absf(jog.acoes.recargas.get("Laço", 0.0) - 4.0) < 0.1, jog.acoes.recargas)
	jog.ficha.habilidades["Pé no Estribo"] = 1
	jog._desde_apear = 0.5
	certo("Pé no Estribo: 40% a mais", absf(jog._bonus(_alvo(-3.0)) - 0.40) < 0.001)
	_nova("mateiro")
	jog.ficha.habilidades["Passo de Onça"] = 1
	await _q(3)
	jog.comando.abaixar = true
	jog.comando.mover = Vector2(0, 1)
	await _q(60)
	certo("Passo de Onça anda no passo normal", Vector2(jog.velocity.x, jog.velocity.z).length() > 4.0, jog.velocity.length())
	jog.ficha.habilidades["Tampa Rápida"] = 1
	var longe := _alvo(-34.0)
	longe.estado = Criatura.PERSEGUE
	var morto := _alvo(-2.0, "sem_nome", 1.0, 5.0)
	morto.viu = false
	jog.acoes.abafar(true)
	morto.receber({de = jog, tipo = "corte", dano = 99.0})
	jog.acoes.morreu_uma(morto)
	certo("Tampa Rápida: quem está longe perde o rastro", not longe.viu)

func _tecnicas() -> void:
	var t: Dictionary = Tabelas.t().tecnicas
	for n: String in t:
		if not t[n].v1:
			continue
		_nova("vaqueiro", t[n].familia)
		jog.mochila.por("Flecha de Caça", 20)
		jog.ficha.pratica[t[n].familia] = 9999
		jog.ficha.atributos.fibra = 30
		jog.ficha.folego = jog.ficha.folego_max()
		var longe: float = {"arco": -9.0, "lanca": -2.6}.get(t[n].familia, -1.7)
		if n == "Arremetida":
			longe = -6.0
		var c := _alvo(longe)
		await _q(3)
		jog.travar(c)
		var antes := jog.ficha.folego
		var menor := [antes]
		jog.conjurar(n)
		for i in (230 if n == "Mira Longa" else 170):
			await physics_frame
			menor[0] = minf(menor[0], jog.ficha.folego)
		var d := 9999.0 - c.vida
		var base: float = jog.ficha.dano(t[n].mult) if n != "Fincar" else 0.0
		certo(n + " acerta", d > base * (0.15 if n == "Chuva Curta" else 0.45) and d > 0.0, ["deu", d, "referência", base, "estado", jog.estado, negas])
		certo(n + " gasta %d de fôlego" % t[n].folego, absf(antes - menor[0] - t[n].folego) < 0.6, antes - menor[0])
		certo(n + " volta ao controle", jog.estado == Jogador.LIVRE, jog.estado)
	_nova("mateiro", "faca")
	jog.ficha.pratica = {"facao": 300, "faca": 99}
	certo("grau 1 só com 100 golpes", Habilidades.tecnicas(jog.ficha) == ["Meia-Lua"], Habilidades.tecnicas(jog.ficha))

func _arco() -> void:
	_nova("mateiro")
	var c := _alvo(-12.0)
	await _q(3)
	jog.travar(c)
	var n := jog.mochila.quantos("Flecha de Caça")
	var acertos := [0]
	jog.acertou.connect(func(_c: Node3D, _d: float, _x: bool) -> void: acertos[0] += 1)
	for i in 5 * 60:
		jog.ficha.folego = 100
		jog.comando.pedir("leve")
		await physics_frame
	await _q(40)
	certo("perto de 0,8 tiro por segundo", absf(acertos[0] / 5.0 - 0.8) < 0.25, acertos[0] / 5.0)
	certo("uma flecha por tiro", n - jog.mochila.quantos("Flecha de Caça") >= acertos[0])
	await _q(60)
	c.vida = 9999.0
	c.efeitos.limpar()
	c.postura = 9999.0
	jog.comando.pesado_segura = true
	jog.comando.pedir("pesado")
	await _q(95)
	certo("segurar mantém a corda puxada", jog.estado == Jogador.ARCO and c.vida == 9999.0)
	jog.comando.pesado_segura = false
	await _q(50)
	var d := 9999.0 - c.vida
	certo("carregado vale 2,2 contra 1,3", absf(d - jog.ficha.dano(Jogador.ARCO_CARREGADO)) < 1.0 or absf(d - 1.5 * jog.ficha.dano(Jogador.ARCO_CARREGADO)) < 1.0, [d, jog.ficha.dano(Jogador.ARCO_CARREGADO)])
	jog.mochila.itens.erase("Flecha de Caça")
	jog.comando.pedir("leve")
	await _q(3)
	certo("sem flecha não atira", negas.has("Sem flechas"))

func _engenhos() -> void:
	_nova("vaqueiro")
	jog.mochila.por("Laço de Chão")
	jog.mochila.por("Pote de Sebo")
	jog.mochila.por("Toco de Cera")
	var c := _alvo(-7.0)
	await _q(3)
	jog.travar(c)
	certo("usa o laço de chão", Consumo.usar("Laço de Chão", jog) != "")
	await _q(80)
	certo("laço armado", jog.acoes._arapucas.size() == 1)
	Consumo.usar("Pote de Sebo", jog)
	await _q(110)
	certo("pote queima o chão", Zonas.de("sebo").size() == 1 and c.efeitos.tem("Queimando"), [Zonas.de("sebo").size(), c.efeitos.ativos])
	Consumo.usar("Toco de Cera", jog)
	await _q(3)
	certo("toco dura 10 min e atrai", Zonas.de("toco").size() == 1 and Zonas.de("toco")[0].resta > 590.0)

func _avivar() -> void:
	_nova("vaqueiro")
	jog.na_luz = false
	await _q(3)
	jog.ficha.brasa = 0.0
	jog.ficha.oleo = 50.0
	jog.comando.pedir("avivar")
	await _q(130)
	certo("avivar: 5 medidas por 25 de Brasa em 2 s", absf(jog.ficha.brasa - 25.0) < 0.1 and absf(jog.ficha.oleo - 45.0) < 0.1, [jog.ficha.brasa, jog.ficha.oleo])
	jog.ficha.habilidades["Mão Econômica"] = 2
	jog.ficha.brasa = 0.0
	jog.comando.pedir("avivar")
	await _q(70)
	certo("Mão Econômica: 35 em 1 s", absf(jog.ficha.brasa - 35.0) < 0.1, jog.ficha.brasa)

func _montar_no_burro() -> void:
	_nova("vaqueiro")
	var m := Montaria.new()
	arena.add_child(m)
	m.global_position = Vector3(1.5, 0, 0)
	await _q(3)
	jog.montar(m)
	jog.comando.mover = Vector2(0, 1)
	jog.comando.correr = true
	await _q(240)
	certo("burro a 11 m/s", absf(Vector2(jog.velocity.x, jog.velocity.z).length() - 11.0) < 0.5, jog.velocity.length())
	certo("o burro vai junto", m.global_position.distance_to(jog.global_position) < 0.5)
	jog.comando.mover = Vector2.ZERO
	jog.comando.pedir("interagir")
	await _q(10)
	certo("apear", not jog.montado() and jog.boneco.position.y == 0.0)
	jog.montar(m)
	var c := _alvo(-2.0)
	jog.receber({de = c, dano = 5.0, tipo = "impacto", forte = true})
	certo("golpe derruba da sela", not jog.montado())

## Nenhuma acao da v1 pode cair no vazio: se o documento diz que existe, tem de estar programada.
func _tudo_tem_efeito() -> void:
	_nova("vaqueiro")
	var fonte := FileAccess.get_file_as_string("res://codigo/jogador/acoes.gd")
	var t := Tabelas.t()
	for g: String in ["magias", "tecnicas"]:
		for n: String in t[g]:
			if t[g][n].v1:
				certo(n + " está em acoes.gd", fonte.contains("\"%s\"" % n))
	var tudo := ""
	for pasta: String in ["jogador", "criaturas", "regras", "tela", "mundo"]:
		for a in DirAccess.get_files_at("res://codigo/" + pasta):
			if a.ends_with(".gd"):
				tudo += FileAccess.get_file_as_string("res://codigo/%s/%s" % [pasta, a])
	tudo += FileAccess.get_file_as_string("res://codigo/jogo.gd")
	for n: String in t.habilidades:
		if t.habilidades[n].v1:
			certo(n + " tem efeito", tudo.contains("\"%s\"" % n))
	for n: String in t.lembrancas:
		if t.lembrancas[n].v1:
			certo("Lembrança %s tem efeito" % n, tudo.contains("\"%s\"" % n))
	for n: String in t.acessorios:
		if t.acessorios[n].v1 and n not in ["Leitoa de Latão"]:
			certo("Acessório %s tem efeito" % n, tudo.contains("usa(\"%s\")" % n))
