class_name Historia
extends Node
## Joga a historia dos Campos do comeco ao fim pelos mesmos caminhos de quem joga: conversa, ponto, luta e fogo.
## Anda por teletransporte para caber em minutos. Uso: --historia=pasta (com janela, fotografa).

const FALAS_MAX := 14

var jogo: Jogo
var pasta := ""
var de := 0                                 ## capitulo em que comeca
var ate := 99
var falhas := 0
var feitos := 0
var _t0 := 0

func certo(nome: String, ok: bool, extra: Variant = "") -> void:
	feitos += 1
	if not ok:
		falhas += 1
	print("%s %s %s" % ["  ok " if ok else "FALHA", nome, "" if ok else extra])

func comecar(j: Jogo, p: String) -> void:
	jogo = j
	pasta = p
	_t0 = Time.get_ticks_msec()
	jogo.jog.manda = false
	await _q(30)
	var partes: Array[Callable] = [_abertura, _legua, _pistas, _vilas, _gente, _contrato, _galope, _dia_seguinte, _guardar_e_abrir]
	if de > 0:
		await _ja_fez(de)
	for i in range(de, mini(ate, partes.size())):
		await partes[i].call()
		print("     %d s" % ((Time.get_ticks_msec() - _t0) / 1000))
	print("historia: %d verificacoes, %d falhas, %.0f s, nivel %d, %d vintens" % [feitos, falhas, (Time.get_ticks_msec() - _t0) / 1000.0, jogo.jog.ficha.nivel, jogo.jog.ficha.vintens])
	print("PRONTO" if falhas == 0 else "COM FALHAS")
	get_tree().quit(0 if falhas == 0 else 1)

# ---------------------------------------------------------------- ajudantes
func m() -> Missoes:
	return jogo.missoes

func jog() -> Jogador:
	return jogo.jog

func no(p: Vector3) -> Vector3:
	return Vector3(p.x, jogo.mundo.altura(p.x, p.z), p.z)

func _q(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ate(cond: Callable, seg: float) -> bool:
	for i in int(seg * 60):
		if cond.call():
			return true
		await get_tree().physics_frame
	return false

func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not is_instance_valid(jog().alvo) and not jogo.menu.visible:
		jogo.camera.altura = -0.12
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [pasta, nome], .9)
	print("     foto ", nome)

func _ir(p: Vector3, recua := 1.4) -> void:
	var q := p + Vector3(recua, 0, 0)
	if p.y > 900.0:
		jogo._colocar(q + Vector3(0, .1, 0), PI / 2)
	else:
		jogo.por_em(q.x, q.z, PI / 2)
	await _q(50)

## Aperta o primeiro botao da conversa que contenha um destes textos; sem nenhum, continua.
func _responde(escolhas: Array) -> void:
	for i in FALAS_MAX:
		await _q(2)
		if not jogo.menu.visible or jogo.menu.aba != "Conversa":
			return
		var c := jogo.conversa(jogo.menu._modo)
		var qual: Dictionary = {}
		for o: Dictionary in c.opcoes:
			for t: String in escolhas:
				if o.texto.contains(t):
					qual = o
		if qual.is_empty():
			for o: Dictionary in c.opcoes:
				if o.texto in ["Continuar", "Está bem"]:
					qual = o
		if qual.is_empty():
			jogo.menu.fechar()
			return
		qual.quando.call()

func _fala(nome: String, escolhas: Array) -> void:
	await _ir(jogo.moradores.onde_esta(nome))
	var achou := jogo.moradores.mais_perto(jog().global_position)
	if achou != nome:
		print("     perto de %s achei '%s'" % [nome, achou])
	jogo.missoes._linhas.clear()
	jogo.menu.abrir("Conversa", nome)
	await _responde(escolhas)
	if jogo.menu.visible and jogo.menu.aba == "Conversa":
		jogo.menu.fechar()
	await _q(5)

func _usa(ponto: String) -> void:
	if not jogo.pontos.tem(ponto):
		certo("ponto " + ponto, false, "não existe")
		return
	var p: Pontos.Ponto = jogo.pontos.todos[ponto]
	await _ir(p.onde, 1.0)
	if p.oculto and not p.visto:
		jog().ficha.brasa = 100
		jog().acoes.recargas.clear()
		jog().conjurar("Revelar")
		await _q(80)
	var perto := jogo.pontos.mais_perto(jog().global_position)
	certo("alcança " + ponto, perto == p, perto.id if perto else "nada")
	p.usar.call()
	await _q(6)

func _fecha_papel() -> void:
	if jogo.menu.visible:
		jogo.menu.fechar()
	await _q(5)

var _parado_ha := 0
var _contorna := 0
var _lado := 1.0
var _vezes := 0

## Contorna o que estiver na frente, como faria quem olha a tela.
func _rumo_livre(quer: Vector2) -> Vector2:
	if _contorna > 0:
		_contorna -= 1
		return quer.rotated(1.4 * _lado)
	_parado_ha = _parado_ha + 1 if Vector2(jog().velocity.x, jog().velocity.z).length() < 1.2 and jog().estado == Jogador.LIVRE else 0
	if _parado_ha > 25:
		_parado_ha = 0
		_contorna = 60 + 70 * (_vezes % 6)
		_vezes += 1
		_lado = -_lado
	return quer

## Luta simples: anda, bate, esquiva do aviso e bebe da cabaca.
func _luta(seg: float, ajuda := 1.0) -> bool:
	var t := 0.0
	var g := jog()
	while t < seg:
		if g.estado == Jogador.MORTO:
			print("     morreu em %.0f s" % t)
			return false
		var vivas := get_tree().get_nodes_in_group("criaturas").filter(func(c: Criatura) -> bool: return not c.morta and c.estado not in [Criatura.RENDIDA, Criatura.CENA, Criatura.FOGE] and not c is Leitao and c.global_position.distance_to(g.global_position) < 70.0)
		if vivas.is_empty():
			break
		vivas.sort_custom(func(a: Criatura, b: Criatura) -> bool: return a.global_position.distance_to(g.global_position) < b.global_position.distance_to(g.global_position))
		var c: Criatura = vivas[0]
		c.acordar()
		g.travar(c)
		var d := c.global_position - g.global_position
		var alc: float = Armas.FAMILIAS[g.ficha.arma().familia].alcance + c.raio
		var perto := Vector2(d.x, d.z).length()
		g.comando.mover = _rumo_livre(Vector2(0, 1)) if perto > alc * .85 else Vector2.ZERO
		g.comando.correr = perto > 9.0
		if vivas.any(func(o: Criatura) -> bool: return (o.avisando() and o.aviso_em() > .75 or o.estado == Criatura.INVESTE) and o.global_position.distance_to(g.global_position) < 4.0 + o.raio) and g.ficha.folego > 25.0:
			g.comando.mover = Vector2(1, 0.2)
			g.comando.pedir("esquivar")
		elif perto < alc + .1 and g.ficha.folego > 15.0:
			g.comando.pedir("leve")
		if g.ficha.vida < g.ficha.vida_max() * .45 and g.ficha.goles > 0:
			g.comando.pedir("cabaca")
		if ajuda > 1.0 and g.ficha.vida < g.ficha.vida_max() * (.4 if ajuda < 3.0 else .75):
			g.ficha.vida = g.ficha.vida_max()
		await get_tree().physics_frame
		t += 1.0 / 60.0
	g.comando.mover = Vector2.ZERO
	g.comando.correr = false
	g.travar(null)
	if t >= seg:
		for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
			if not c.morta:
				print("     resta %s: vida %.0f de %.0f, estado %d, a %.1f m, golpes do jogador %s" % [c.dados.nome, c.vida, c.vida_max, c.estado, c.global_position.distance_to(g.global_position), g.ficha.pratica])
	return t < seg

## Da ao roteiro o nivel que quem joga ja teria, sem mexer nas missoes.
func _cresce(nivel: int) -> void:
	var f := jog().ficha
	while f.nivel < nivel:
		f.ganhar_xp(Ficha.custo_do_nivel(f.nivel))
	while f.por_ponto("forca") or f.por_ponto("vigor"):
		pass
	f.encher()
	f.oleo = f.reservatorio()

func _noite() -> void:
	jogo.estado.hora = 0.75

func _acende_lume(i: int) -> void:
	for f in jogo.fogos.lista:
		if f.tipo == "lume_menor" and int(f.id) == i and not f.aceso:
			await _acende(f)
			return

func _acende(f: Fogos.Fogo) -> void:
	for vez in 5:                           # pode vir mais gente do escuro: limpa e tenta de novo
		jog().ficha.oleo = jog().ficha.reservatorio()
		jogo.por_em(f.onde.x + 3.5, f.onde.z, PI / 2)
		await _q(60)
		await _luta(70.0, 2.0)
		jog().ficha.oleo = jog().ficha.reservatorio()
		jogo.por_em(f.onde.x + 2.0, f.onde.z, PI / 2)
		await _ate(func() -> bool: return jogo.convite().begins_with("Acender"), 3.0)
		if not jogo.convite().begins_with("Acender"):
			print("     %s ainda não: '%s', estado %d" % [str(f.id), jogo.convite(), jog().estado])
			continue
		jog().comando.pedir("interagir")
		await _q(20)
		if f.aceso:
			break
	certo("acendeu %s" % str(f.id), f.aceso)
	await _responde([])

## Deixa o mundo como estaria no comeco do capitulo.
func _ja_fez(cap: int) -> void:
	var p := m().cadernos[0] as Principais
	p.escolheu("vaqueiro")
	jog().ficha.nome = "Aroeira"
	m().limpar("batismo")
	jogo.sair_do_interior()
	p._interior.queue_free()
	p._interior = null
	var mi: Dictionary = jogo.estado.marcas.missoes
	mi["batismo"] = Missoes.FEITA
	if cap == 1:
		m().ir("legua", 1)
		return
	mi["legua"] = Missoes.FEITA
	p.lume().aceso = true
	jogo.estado.lumes[Principais.CAPELINHA] = true
	jog().ficha.fagulhas = 1
	p._abrir_investigacao()
	_cresce(3)
	if cap >= 3:
		for id: String in ["linha", "cangalha", "leitoes", "moda"]:
			m().limpar(id)
			mi[id] = Missoes.FEITA
		for x: String in ["pista_oficio", "pista_sobrenome", "pista_nome", "cincerro"]:
			jogo.estado.marcas[x] = true
		_cresce(5)
	if cap >= 4:
		jogo.estado.marcas["rosalvo"] = "ferido"
		for id: String in Secundarias.LISTA:
			if Secundarias.LISTA[id].has("vila"):
				mi[id] = Missoes.FEITA
				jogo.fogos.da_vila(Secundarias.LISTA[id].vila).aceso = true
				jogo.estado.vilas[Secundarias.LISTA[id].vila] = Estado.ACESA
		for f in jogo.fogos.lista:
			if f.tipo == "lume_menor" and f.regiao == 0:
				f.aceso = true
				jogo.estado.lumes[f.id] = true
		jogo.rever_vilas()
		(m().cadernos[1] as Secundarias).abriu()
	if cap >= 5:
		for id: String in Secundarias.LISTA:
			mi[id] = Missoes.FEITA
		jogo.estado.marcas["anistia"] = true
		_cresce(6)
	await _q(20)
	jogo.hud._avisos.clear()

# ---------------------------------------------------------------- 1 e 2
func _abertura() -> void:
	print("-- cripta")
	certo("começa na cripta", jogo.fechado and m().em("batismo") == 1)
	await _foto("01-cripta")
	await _ir(jogo.pontos.todos["batismo.espelho"].onde, 1.4)
	jogo.pontos.todos["batismo.espelho"].usar.call()
	await _q(5)
	certo("espelho abre", jogo.menu.visible and jogo.menu.aba == "Espelho")
	await _foto("02-espelho")
	jogo.menu.fechar()
	await _usa("batismo.nicho0")
	certo("tela da classe", jogo.menu.aba == "Classe")
	await _foto("03-classe")
	jogo.menu.fechar()
	(m().cadernos[0] as Principais).escolheu("vaqueiro")
	await _q(10)
	certo("virou vaqueiro", jog().ficha.classe == "vaqueiro" and jog().ficha.secundaria() == "escudo")
	certo("candeia com 30 medidas", absf(jog().ficha.oleo - 30.0) < 0.1, jog().ficha.oleo)
	await _usa("batismo.escada")
	await _q(30)
	certo("subiu para a nave", m().em("batismo") == 3 and get_tree().get_nodes_in_group("criaturas").size() == 1)
	await _foto("04-nave")
	certo("venceu o primeiro Sem-Nome", await _luta(60.0))
	await _q(30)
	await _usa("batismo.porta")
	await _foto("05-belinha")
	await _responde([])
	certo("pergunta o nome", jogo.menu.visible and jogo.menu.aba == "Nome")
	await _foto("06-nome")
	jog().ficha.nome = "Aroeira"
	jogo.menu.fechar()
	(m().cadernos[0] as Principais).disse_o_nome()
	await _responde([])
	await _q(60)
	certo("saiu para a praça, de noite", not jogo.fechado and jogo.estado.noite() and m().em("legua") == 1)
	await _foto("07-praca")

func _legua() -> void:
	print("-- primeira légua")
	await _fala("Anselmo Brandão", ["Belinha me trouxe"])
	certo("Anselmo deu a tarefa", m().em("legua") == 2)
	await _fala("Ambrósio Tosta", ["buscar óleo"])
	await _fala("Lica Prates", ["de saída"])
	certo("passou no mercado", m().em("legua") == 3 and is_instance_valid(m().seguindo), m().em("legua"))
	var l := (m().cadernos[0] as Principais).lume().onde
	var c := Caderno.vila("Candelária")
	jog().ficha.oleo = 80
	var rota := Trilha.caminho(c, l)
	print("     a primeira legua tem %.0f m" % Trilha.comprimento(rota))
	var meio := Trilha.a_metros(rota, 400.0)
	var adiante := Trilha.a_metros(rota, 440.0)
	var rumo := atan2(-(adiante.x - meio.x), -(adiante.z - meio.z))
	jogo.por_em(meio.x, meio.z, rumo)
	await _q(40)
	certo("está no Breu", jogo.breu.grau > 0, jogo.breu.grau)
	var perto: bool = await _ate(func() -> bool: return get_tree().get_nodes_in_group("criaturas").any(func(x: Criatura) -> bool: return x.especie == "vulto"), 4.0)
	certo("dois Vultos na saída", perto)
	jogo.camera.giro = rumo
	await _foto("08-breu-com-belinha")
	await _luta(60.0, 2.0)
	_cresce(2)
	await _acende_lume(Principais.CAPELINHA)
	await _q(60)
	certo("a primeira légua avançou", m().em("legua") == 5, m().em("legua"))
	certo("primeira Fagulha", jog().ficha.fagulhas == 1)
	await _foto("09-lume-aceso")
	await _fala("Anselmo Brandão", ["está aceso"])
	certo("missão concluída", m().feita("legua"))
	certo("abriu a investigação", m().em("linha") == 1 and m().em("cangalha") == 1 and m().em("leitoes") == 1 and m().em("galope") == 1)

# ---------------------------------------------------------------- 3 a 6
func _pistas() -> void:
	print("-- as três pistas")
	_cresce(3)
	await _fala("Quina Barreto", ["cuidava do Lume"])
	certo("Quina mostra o livro", m().em("linha") == 2)
	await _usa("linha.livro")
	await _foto("10-livro")
	await _fecha_papel()
	certo("vai a Pouso do Tropeiro", m().em("linha") == 3)
	await _usa("linha.mourao0")
	await _usa("linha.mourao1")
	await _fecha_papel()
	certo("pista do ofício", (m().cadernos[0] as Principais).pista("oficio") and m().feita("linha"))
	await _fala("Nhô Quim Rezende", ["viu a Mula"])
	certo("Nhô Quim contou", m().em("cangalha") == 2)
	_noite()
	var p := m().cadernos[0] as Principais
	var t := p._tocaia()
	jogo.por_em(t.x, t.z, 0.0)
	jog().acoes.abafar(true)
	await _q(90)
	await _foto("11-tocaia")
	var viu: bool = await _ate(func() -> bool: return m().em("cangalha") == 3, 12.0)
	certo("a Mula passou", viu, m().em("cangalha"))
	jog().acoes.abafar(false)
	jogo._limpar_criaturas()
	await _usa("cangalha.achado")
	await _fecha_papel()
	certo("pista do sobrenome", p.pista("sobrenome") and m().feita("cangalha"))
	await _fala("Dita Carmo", ["Me fale da Porca"])
	certo("Dita contou", m().em("leitoes") == 2)
	_cresce(5)
	jog().mochila.ficha.armas[0].mao.melhoria = 3
	_noite()
	var c := p.curral()
	jogo.por_em(c.x + 12, c.z + 4, PI / 2)
	await _q(60)
	certo("a Porca apareceu", is_instance_valid(p._porca) and m().em("leitoes") == 3)
	await _foto("12-porca")
	for l in p._porca.leitoes.slice(0, 3):      # tres no chiqueiro, como faria quem seguiu o conselho de Dita
		l.global_position = p._chiqueiro + Vector3(0, .5, 0)
	await _q(30)
	certo("três leitões presos", p._porca.presos >= 3, p._porca.presos)
	certo("venceu a Porca", await _luta(240.0, 2.0))
	await _ate(func() -> bool: return m().em("leitoes") == 4, 6.0)
	await _usa("leitoes.cincerro")
	await _fecha_papel()
	certo("tem o cincerro", m().feita("leitoes") and m().em("moda") == 1)
	await _fala("Mestre Bené", ["cincerro"])
	certo("pista do nome", p.pista("nome") and m().feita("moda"))

# ---------------------------------------------------------------- as cinco vilas
func _vilas() -> void:
	print("-- vilas")
	var s := m().cadernos[1] as Secundarias
	await _fala("Zefa Mourão", ["a sua forja"])
	jog().ficha.vintens = 300
	var c := Caderno.lugar(Secundarias.CAMPO_DE_ROSALVO)
	jogo.por_em(c.x + 22, c.z, PI / 2)
	await _q(40)
	certo("Rosalvo fala", jogo.menu.visible and jogo.menu._modo == "Rosalvo Trinca")
	await _foto("13-rosalvo")
	await _responde(["Vou levar sem pagar"])
	certo("a luta com Rosalvo", is_instance_valid(s._rosalvo))
	await _ate(func() -> bool: return is_instance_valid(s._rosalvo), 1.0)
	await _luta(120.0, 2.0)
	await _q(20)
	await _responde([])
	certo("Rosalvo entregou a bigorna", m().em("bigorna") == 2, [m().em("bigorna"), jogo.estado.marcas.get("rosalvo"), is_instance_valid(s._rosalvo), jogo.menu.visible, jogo.menu.aba])
	await _fala("Zefa Mourão", ["bigorna"])
	certo("Bigorna Fria", m().feita("bigorna"))
	await _fala("Nhô Quim Rezende", ["o gado"])
	certo("o gado está no pasto", s._gado.size() == 5)
	var pasto := s._pasto()
	var curral := s._curral()
	jogo.estado.hora = 0.3
	jogo.por_em(pasto.x, pasto.z, atan2(-(curral.x - pasto.x), -(curral.z - pasto.z)))
	await _q(60)
	jog().ficha.oleo = 100
	jogo.camera.giro = atan2(-(curral.x - pasto.x), -(curral.z - pasto.z))
	jog().comando.mover = Vector2(0, 1)
	var fotos := 0
	for i in 220 * 60:
		var d := curral - jog().global_position
		jogo.camera.giro = atan2(-d.x, -d.z)
		jog().comando.mover = _rumo_livre(Vector2(0, 0.85)) if Vector2(d.x, d.z).length() > 1.5 else Vector2.ZERO
		jog().ficha.oleo = 100
		jog().ficha.vida = jog().ficha.vida_max()
		if i % 120 == 0:
			jogo._limpar_criaturas()
		if i == 600 and fotos == 0:
			fotos = 1
			await _foto("14-gado")
		if m().em("gado") == 2:
			break
		await get_tree().physics_frame
	jog().comando.mover = Vector2.ZERO
	certo("cinco bois em casa", m().em("gado") == 2, [jogo.estado.marcas.get("bois_em_casa"), "jogador a %.0f m" % jog().global_position.distance_to(no(curral)), s._gado.map(func(b: Companhia) -> String: return "%.0f" % b.global_position.distance_to(no(curral)))])
	await _fala("Nhô Quim Rezende", ["no curral"])
	certo("Gado na Luz", m().feita("gado"))
	await _fala("Maria Preá", ["Três Porteiras"])
	for i in 4:
		jogo._limpar_criaturas()
		await _usa("roca.marco%d" % i)
	await _fala("Maria Preá", ["quatro marcos", "Repartir"])
	certo("De Quem É a Roça", m().feita("roca") and jogo.estado.marcas.roca_repartida)
	await _fala("Dita Carmo", ["não ronda"])
	jog().mochila.por("Pequi", 5)
	await _acende(jogo.fogos.da_vila("Arraial do Pequi"))
	await _q(90)
	certo("pode cozinhar", m().em("panela") == 2)
	await _usa("panela.fogo")
	await _q(60 * 14)
	await _usa("panela.fogo")
	await _responde([])
	certo("a panela ficou no ponto", m().em("panela") == 3, m().em("panela"))
	await _fala("Dita Carmo", ["abriu as portas"])
	certo("Primeira Panela", m().feita("panela"))
	await _fala("Belinha Souto", ["Boa Esperança"])
	await _usa("mesa.mesa")
	await _fecha_papel()
	await _fala("A moça do poço", ["Tereza?"])
	certo("a moça descansou", m().em("mesa") == 3, m().em("mesa"))
	await _fala("Belinha Souto", ["Trouxe isto"])
	certo("Mesa Posta", m().feita("mesa"))
	for v: String in ["Pouso do Tropeiro", "Curral Velho", "Três Porteiras", "Boa Esperança"]:
		await _acende(jogo.fogos.da_vila(v))
	for i: int in [63, 76, 111]:
		await _acende_lume(i)
	jogo.rever_vilas()
	certo("as cinco vilas têm gente", jogo.vilas_habitadas() == 5, jogo.estado.vilas)
	var p := Caderno.vila("Arraial do Pequi")
	jogo.estado.hora = 0.75
	jogo.por_em(p.x + 14, p.z + 10, 0.9)
	await _q(120)
	certo("há quem atenda no Arraial", jogo.moradores.com_nome.has("A cozinheira do Arraial"), jogo.moradores.com_nome.keys())
	await _foto("15-vila-habitada")

# ---------------------------------------------------------------- as outras sete
func _gente() -> void:
	print("-- gente de Candelária")
	var s := m().cadernos[1] as Secundarias
	jogo._limpar_criaturas()
	await _fala("Ambrósio Tosta", ["trabalho dá"])
	jog().mochila.por("Mamona", 3)
	await _q(10)
	certo("juntou a mamona", m().em("azeite") == 2)
	var r := Tabelas.receita("Óleo de Mamona")
	jog().mochila.itens.erase("Óleo de Mamona")
	jog().mochila.mudou.emit()
	certo("prensa um frasco", jog().mochila.fazer(r))
	await _fala("Ambrósio Tosta", ["eu prensei"])
	certo("Azeite de Primeira", m().feita("azeite"))
	await _fala("Tibúrcio Cal", ["bate treze"])
	_noite()
	await _usa("hora.torre")
	await _responde(["Deixar o relógio"])
	await _fala("Tibúrcio Cal", ["Descobri"])
	certo("Hora Errada", m().feita("hora"))
	await _fala("Quitéria Lobo", ["precisa de alguma coisa"])
	await _usa("cancela.lugar")
	await _fala("Quitéria Lobo", ["Sobre a cancela"])
	certo("Cancela", m().feita("cancela") and jogo.fama("camara") > 0)
	await _fala("Irmão Malaquias", ["lampiões"])
	for i in 12:
		await _usa("lampioes.l%d" % i)
	await _foto("16-rua-dos-lampioes")
	await _fala("Irmão Malaquias", ["Os doze"])
	certo("Rua dos Lampiões", m().feita("lampioes") and "Pirilampo" in jog().ficha.magias)
	await _fala("Lica Prates", ["seu marido"])
	await _usa("sanfona.achado")
	await _responde([])
	await _fala("Lica Prates", ["Achei a sanfona", "ainda toca"])
	certo("Oito Baixos", m().feita("sanfona"))
	await _fala("Rosalvo Trinca", ["foi guarda"])
	certo("Rosalvo pede perdão", m().em("trinca") == 1, m().em("trinca"))
	await _fala("Quitéria Lobo", ["pede perdão", "Anistia"])
	await _fala("Rosalvo Trinca", ["ronda"])
	certo("Trinca de Paus", m().feita("trinca"))
	await _fala("Nhô Quim Rezende", ["boi sem língua"])
	await _fala("Dita Carmo", ["boi de pano"])
	certo("tem o boi de pano", m().em("lingua") == 2)
	_cresce(6)
	_noite()
	await _usa("lingua.isca")
	await _ate(func() -> bool: return is_instance_valid(s._arranca), 10.0)
	certo("o Arranca-Línguas veio", is_instance_valid(s._arranca))
	await _foto("17-arranca")
	certo("venceu o Arranca-Línguas", await _luta(200.0, 2.0))
	await _q(20)
	await _fala("Nhô Quim Rezende", ["está morto"])
	certo("Língua de Boi", m().feita("lingua"))

func _contrato() -> void:
	print("-- chuva")
	var campo := Vector3(400, 0, 1000)
	jogo.por_em(campo.x, campo.z, 0.0)
	jogo.estado.hora = 0.3
	await _q(90)
	var seco := jogo.breu.alcance
	jogo.chover(12.0)
	await _q(330)
	certo("a chuva encolhe a luz em 2 m", absf(seco - jogo.breu.alcance - 2.0) < 0.3, [seco, jogo.breu.alcance])
	certo("e molha quem está ao relento", jog().efeitos.tem("Molhado"))
	certo("o fogo perde um quarto", Acoes.fogo_na_chuva == 0.75 and Acoes.chove())
	await _foto("18-chuva")
	await _q(480)
	certo("e passa", jogo.chuva == 0.0 and Acoes.fogo_na_chuva == 1.0)
	print("-- contrato")
	var c := m().cadernos[2] as Contratos
	var q := c.quadro()
	certo("três contratos no quadro", q.size() == 3)
	await _fala("Quitéria Lobo", ["quadro de contratos"])
	certo("quadro abre", jogo.menu.aba == "Contratos")
	await _foto("18-contratos")
	jogo.menu.fechar()
	c.aceitar(q[2])
	await _usa("contrato.fogo")
	certo("óleo entregue", m().em("contrato") == 2)
	var v := jog().ficha.vintens
	c.receber()
	certo("contrato pago", jog().ficha.vintens == v + int(q[2].paga) and m().em("contrato") == 0)
	for k: String in Contratos.ENCONTROS:
		c._encontro = ""
		var e := Vector3(400, 0, 1000)
		jogo.por_em(e.x, e.z, 0.0)
		await _q(5)
		c.encontrar(k)
		await _q(10)
		var nome: String = jogo.moradores._lugares.keys()[-1]
		jogo.missoes._linhas.clear()
		jogo.menu.abrir("Conversa", nome)
		await _responde(["O que você", "Dou quarenta", "meia medida", "Sentar", "Dar fogo", "ronda", "óleo que não acaba", "Isso é sebo"])
		if jogo.menu.visible:
			jogo.menu.fechar()
		certo("encontro: " + nome, not jogo.moradores.tem(nome), nome)
		if k == "saci":
			await _foto("19-estrada")

# ---------------------------------------------------------------- 7 e 8
func _galope() -> void:
	print("-- galope")
	var p := m().cadernos[0] as Principais
	_noite()
	jogo._limpar_criaturas()
	jog().ficha.encher()
	var c := p.encruzilhada()
	jogo.por_em(c.x + 6, c.z, PI / 2)
	await _q(60)
	certo("a Mula veio", is_instance_valid(p._mula) and m().em("galope") == 2)
	p._mula.set_physics_process(false)
	p._mula.global_position = no(jog().global_position + Vector3(-6.5, 0, 1.5))
	p._mula.boneco.rotation.y = -PI / 2 - 0.5
	jogo.camera.giro = atan2(6.5, -1.5)
	await _foto("20-mula")
	p._mula.set_physics_process(true)
	jog().ficha.oleo = 100
	await _usa("galope.lampiao0")
	var bateu: bool = await _ate(func() -> bool:
		jog().ficha.vida = jog().ficha.vida_max()
		return p._mula.lampioes[0].gasto, 25.0)
	certo("ela bate no lampião aceso", bateu)
	# cai uma vez de proposito: quem perde para um chefe tem de conseguir voltar e tentar de novo
	jog().ficha.vintens = 200
	jog()._ferir(1e6)
	await _q(280)
	certo("morreu, e acordou no último fogo", jog().estado == Jogador.LIVRE and jog().ficha.vida == jog().ficha.vida_max() and jog().global_position.distance_to(c) > 60.0, [jog().estado, jog().ficha.vida])
	certo("metade dos vinténs ficou na trouxa", jog().ficha.vintens == 100 and int(jogo.estado.trouxa.get("vintens", 0)) == 100, [jog().ficha.vintens, jogo.estado.trouxa])
	certo("a Mula foi embora e a missão espera", not is_instance_valid(p._mula) and m().em("galope") == 1, m().em("galope"))
	_noite()
	jogo.por_em(jogo.estado.trouxa.onde[0] + 1.0, jogo.estado.trouxa.onde[2], PI / 2)
	await _q(30)
	certo("a Mula volta quando você volta", is_instance_valid(p._mula) and m().em("galope") == 2, m().em("galope"))
	var pegou: bool = await _ate(func() -> bool:
		jog().ficha.vida = jog().ficha.vida_max()
		if not jogo.estado.trouxa.is_empty() and jogo._da_trouxa().distance_to(jog().global_position) > 2.0 and jog().estado == Jogador.LIVRE:
			jog().global_position = jogo._da_trouxa() + Vector3(.8, .1, 0)
		if jogo.convite() == "Pegar a trouxa":
			jog().comando.pedir("interagir")
		return jogo.estado.trouxa.is_empty(), 12.0)
	certo("pegou a trouxa de volta", pegou and jog().ficha.vintens >= 200, jog().ficha.vintens)
	await _luta(420.0, 3.0)
	var parou: bool = await _ate(func() -> bool: return jogo.pontos.tem("galope.nome"), 4.0)
	certo("ela parou e espera o nome", parou, [p._mula.estado if is_instance_valid(p._mula) else "sumiu", m().em("galope")])
	await _foto("21-ela-para")
	await _usa("galope.nome")
	await _responde(["Todas as sete"])
	certo("Inácia entra no fogo", m().em("galope") == 4, m().em("galope"))
	await _q(120)
	await _foto("22-inacia")
	await _ate(func() -> bool: return jogo.estado.grandes.has(0), 20.0)
	certo("o Lume Velho acendeu", jogo.estado.grandes.has(0))
	await _ate(func() -> bool: return jogo.menu.visible and jogo.menu.aba == "Lembrança", 10.0)
	certo("oferece a Lembrança", jogo.menu.aba == "Lembrança")
	await _foto("23-lembranca")
	jog().ficha.lembrancas.append("O Peso da Enxada")
	jogo.menu.fechar()
	p.guardou_lembranca()
	await _q(10)
	certo("aprendeu Rastilho", "Rastilho" in jog().ficha.magias)
	certo("e a receita da Sete Léguas", jog().mochila.receitas.has("Sete Léguas") and jog().mochila.quantos("Ferradura da Mula") == 1)
	var g := p.grande().onde
	jogo.por_em(g.x - 62, g.z + 78, atan2(-62, 78))
	jogo.camera.altura = 0.28
	await _q(150)
	await _foto("24-lume-velho")

func _dia_seguinte() -> void:
	print("-- dia seguinte")
	certo("última missão", m().em("dia") == 1, m().em("dia"))
	_noite()
	var f := jogo.fogos.da_vila("Candelária")
	jogo.por_em(f.onde.x + 2, f.onde.z, PI / 2)
	await _q(40)
	jog().comando.pedir("interagir")
	await _q(10)
	certo("descansa na praça", jogo.menu.visible and jogo.menu.aba == "Fogo")
	await _foto("25-fogo")
	jogo.menu.fechar()
	jogo.esperar()
	await _q(30)
	certo("amanheceu", m().em("dia") == 2 and not jogo.estado.noite())
	for n: String in ["Quina Barreto", "Mestre Bené", "Belinha Souto"]:
		await _fala(n, ["se lembra de Inácia"])
	certo("ninguém se lembra", m().em("dia") == 3, m().em("dia"))
	var c := (m().cadernos[0] as Principais)._marco()
	jogo.por_em(c.x + 12, c.z, PI / 2)
	await _q(30)
	certo("a mulher de capuz", jogo.menu.visible and jogo.menu._modo == "Uma mulher de capuz")
	await _foto("26-capuz")
	await _responde([])
	await _q(90)
	await _usa("dia.marco")
	await _responde(["Gravar"])
	await _q(5)
	certo("fim da primeira parte", jogo.menu.aba == "Fim" and m().feita("dia") and jogo.estado.marcas.gravou_inacia)
	await _foto("27-fim")
	jogo.menu.fechar()
	for id: String in Principais.LISTA.keys() + Secundarias.LISTA.keys():
		certo("feita: " + id, m().feita(id), m().em(id))

func _guardar_e_abrir() -> void:
	print("-- menus e salvamento")
	jogo.estado.marcas["marca_x"] = Caderno.vila("Arraial do Pequi").x
	jogo.estado.marcas["marca_z"] = Caderno.vila("Arraial do Pequi").z
	for a: String in Menu.ABAS + ["Pausa", "Opções"]:
		jogo.menu.abrir(a)
		await _q(3)
		var tela := jogo.menu.get_viewport_rect()
		var fora := jogo.menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.get_global_rect().position.x >= tela.position.x or b.get_global_rect().end.x > tela.end.x + 1.0)
		certo("botões de %s cabem na tela" % a, fora.is_empty(), fora.map(func(b: Button) -> String: return b.text))
		await _foto("30-" + a.to_lower().replace("ç", "c").replace("õ", "o").replace("í", "i"))
		jogo.menu.fechar()
	for l: String in Gente.LOJAS:
		jogo.menu.abrir("Loja", l)
		await _q(2)
		jogo.menu.fechar()
	for e: String in ["Forja", "Selaria", "Pilão", "Prensa", "Fogão a Lenha", "Bancada"]:
		jogo.menu.abrir("Estação", e)
		await _q(2)
		jogo.menu.fechar()
	jogo.menu.abrir("Mestre", "Irmão Malaquias")
	await _q(2)
	jogo.menu.fechar()
	certo("grava", Salvo.gravar("_historia", jogo.retrato()))
	var d := Salvo.ler("_historia")
	Salvo.apagar("_historia")
	var e2 := Estado.abrir(d.estado)
	certo("as missões voltam do arquivo", int(e2.marcas.missoes.dia) == Missoes.FEITA and e2.grandes.has(0) and e2.vilas.size() == 5)
	var f2 := Ficha.abrir(d.ficha)
	certo("a ficha volta", f2.nome == "Aroeira" and f2.nivel == jog().ficha.nivel and f2.lembrancas == jog().ficha.lembrancas)
	var antes := jogo
	var novo := Jogo.new()
	novo.conduz = false
	antes.queue_free()
	await get_tree().process_frame
	get_parent().add_child(novo)
	jogo = novo
	novo.montar(f2, e2, Mochila.abrir(d.mochila, f2))
	novo.retomar(d)
	await _q(30)
	certo("retoma do arquivo", novo.missoes.feita("dia") and novo.vilas_habitadas() == 5 and novo.breu.grau == 0, [novo.missoes.em("dia"), novo.estado.vilas, novo.breu.grau, novo.jog.global_position, d.onde])
