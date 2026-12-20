class_name Missoes
extends Node
## O motor das missoes: em que passo cada uma esta, o que aparece no caderno, as conversas, os gatilhos e as recompensas.
## O conteudo fica em principais.gd, secundarias.gd e contratos.gd.

signal mudou

const FEITA := 99

var jogo: Jogo
var pontos: Pontos
var cadernos: Array = []                    ## os blocos de conteudo, na ordem em que aparecem
var gatilhos := {}                          ## id -> {onde, raio, faz, quando}
var atores := {}                            ## nome -> {no, dados}: gente posta por uma missao
var seguindo: Companhia                     ## quem anda com o jogador
var _linhas: Array = []
var _depois: Callable
var _opcoes: Array = []
var _vez := 0.0

## Faz alguma coisa daqui a pouco.
func acoes_depois(seg: float, faz: Callable) -> void:
	jogo.daqui_a(seg, faz)

func abrir(j: Jogo) -> void:
	jogo = j
	pontos = j.pontos
	if not estado().marcas.has("missoes"):
		estado().marcas["missoes"] = {}
	cadernos = [Principais.new(self), Secundarias.new(self), Contratos.new(self)]
	for c: Caderno in cadernos:
		for id: String in c.lista():
			if em(id) > 0 and em(id) < FEITA:
				c.preparar(id, em(id))
		c.abriu()

func estado() -> Estado:
	return jogo.estado

# ---------------------------------------------------------------- passos
func em(id: String) -> int:
	return int(estado().marcas.missoes.get(id, 0))

func feita(id: String) -> bool:
	return em(id) >= FEITA

func de(id: String) -> Caderno:
	for c: Caderno in cadernos:
		if c.lista().has(id):
			return c
	return null

func ir(id: String, passo: int) -> void:
	var nova := em(id) == 0
	estado().marcas.missoes[id] = passo
	limpar(id)
	var m: Dictionary = de(id).lista()[id]
	if passo >= FEITA:
		jogo.hud.avisar(m.nome, "Concluída", 4.5, id)
		jogo.som.tocar("missao")
	elif nova:
		jogo.hud.avisar(m.nome, m.passos.get(passo, ""), 5.0, id)
		jogo.som.tocar("anotar")
	else:
		jogo.hud.avisar(m.passos.get(passo, ""), m.nome, 4.2, id)
	if passo < FEITA:
		de(id).preparar(id, passo)
	else:
		de(id).terminou(id)
		jogo.rever_vilas()
		jogo.salvar_sozinho()
	mudou.emit()

func fechar(id: String, vintens := 0, itens := {}, pecas: Array = []) -> void:
	if feita(id):
		return
	var f := jogo.jog.ficha
	f.vintens += vintens
	for n: String in itens:
		jogo.jog.mochila.por(n, itens[n])
		jogo.hud.ganhou(n, itens[n])
	for n: String in pecas:
		jogo.jog.mochila.por_peca(n)
		jogo.hud.ganhou(n, 1)
	if vintens > 0:
		jogo.hud.ganhou("vinténs", vintens)
	ir(id, FEITA)
	var principal: bool = de(id).lista()[id].get("tipo", "") == "principal"
	jogo.ganhar((60 if principal else 25) * Jogo.nivel_em(jogo.jog.global_position))

## Tira do mundo o que a missao tinha posto.
func limpar(id: String) -> void:
	pontos.tirar_de(id + ".")
	for g: String in gatilhos.keys():
		if g.begins_with(id + "."):
			gatilhos.erase(g)

func gatilho(id: String, onde: Vector3, raio: float, faz: Callable, quando := Callable()) -> void:
	gatilhos[id] = {onde = onde, raio = raio, faz = faz, quando = quando}

func passo_do_tempo(dt: float) -> void:
	for c: Caderno in cadernos:
		c.passar(dt)
	if is_instance_valid(seguindo):
		seguindo.passo(dt)
	_vez -= dt
	if _vez > 0.0 or jogo.jog.estado == Jogador.MORTO:
		return
	_vez = 0.2
	var p := jogo.jog.global_position
	for g: String in gatilhos.keys():
		var t: Dictionary = gatilhos[g]
		if Vector2(p.x - t.onde.x, p.z - t.onde.z).length() < t.raio and (not t.quando.is_valid() or t.quando.call()):
			gatilhos.erase(g)
			t.faz.call()
			return

func evento(tipo: String, o_que: Variant) -> void:
	for c: Caderno in cadernos:
		c.evento(tipo, o_que)

# ---------------------------------------------------------------- caderno e bussola
func anotadas() -> Array:
	var l := []
	for c: Caderno in cadernos:
		for id: String in c.lista():
			if em(id) > 0:
				var m: Dictionary = c.lista()[id]
				l.append({id = id, nome = m.nome, feita = feita(id), agora = c.agora(id) if not feita(id) else m.get("fim", "Concluída.") + c.depois_de_feita(id), principal = m.tipo == "principal"})
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.feita) < int(b.feita) if a.feita != b.feita else int(a.principal) > int(b.principal))
	return l

## A missao que a tela acompanha: a escolhida no caderno, ou a principal em aberto.
func marcada() -> String:
	var m: String = estado().marcas.get("marcada", "")
	if m and em(m) > 0 and not feita(m):
		return m
	for c: Caderno in cadernos:
		for id: String in c.lista():
			if em(id) > 0 and not feita(id):
				return id
	return ""

func marcas() -> Array:
	var l := []
	for id: String in Secundarias.LISTA:        # missao feita, vila ainda sem gente: mostra o que falta acender
		var s: Dictionary = Secundarias.LISTA[id]
		if s.has("vila") and em(id) > 0 and estado().vila(s.vila) != Estado.HABITADA:
			var lume := jogo._lume_da_vila(s.vila)
			if not lume.aceso:
				l.append({nome = "Lume de " + s.vila, onde = lume.onde, id = "lume_" + s.vila})
	for a: Dictionary in anotadas():
		if not a.feita:
			var o: Vector3 = de(a.id).onde(a.id, em(a.id))
			if o != Vector3.INF:
				l.append({nome = a.nome, onde = o, id = a.id})
	return l

# ---------------------------------------------------------------- conversa
## Diz uma fala por vez; no fim, chama `depois` ou mostra as opcoes: [texto, o que faz, muda o mundo?].
func dizer(nome: String, linhas: Array, depois := Callable(), opcoes: Array = []) -> void:
	_linhas = linhas.duplicate()
	_depois = depois
	_opcoes = opcoes
	if jogo.menu.aba != "Conversa" or not jogo.menu.visible or jogo.menu._modo != nome:
		jogo.menu.abrir("Conversa", nome)
	else:
		jogo.menu.refazer()

func conversa(nome: String) -> Dictionary:
	if not _linhas.is_empty():
		var ultima := _linhas.size() == 1
		var ops := []
		if ultima and not _opcoes.is_empty():
			for o: Array in _opcoes:
				ops.append({texto = o[0], muda = o.size() > 2 and o[2], quando = func() -> void:
					_linhas.clear()
					_opcoes = []
					o[1].call()
					if jogo.menu.visible and jogo.menu.aba == "Conversa" and _linhas.is_empty():
						jogo.menu.fechar()})
		else:
			ops.append({texto = "Continuar" if not ultima else "Está bem", quando = _avancar})
		return {fala = _linhas[0], opcoes = ops}
	var l := []
	for c: Caderno in cadernos:
		for a: Array in c.assuntos(nome):
			l.append({texto = a[0], muda = false, quando = a[1]})
	var g := Gente.dados(nome)
	if g.has("loja"):
		l.append({texto = "Ver o que tem para vender", quando = jogo.menu.abrir.bind("Loja", g.loja)})
	if g.has("mestre"):
		l.append({texto = "Aprender magia", quando = jogo.menu.abrir.bind("Mestre", nome)})
	l.append({texto = "Até logo", quando = jogo.menu.fechar})
	return {fala = _saudacao(nome), opcoes = l.slice(maxi(0, l.size() - 5))}

func _avancar() -> void:
	_linhas.pop_front()
	if not _linhas.is_empty():
		jogo.menu.refazer()
		return
	var d := _depois
	_depois = Callable()
	if d.is_valid():
		d.call()
	if jogo.menu.visible and jogo.menu.aba == "Conversa" and _linhas.is_empty():
		jogo.menu.fechar()

func _saudacao(nome: String) -> String:
	for c: Caderno in cadernos:
		var s := c.saudacao(nome)
		if s:
			return s
	var f: Array = Gente.dados(nome).get("falas", ["..."])
	return f[estado().dia % f.size()]

## Alguem que nao e morador fixo: posto e tirado pelas missoes.
func ator(nome: String, onde: Vector3, olhando: float) -> Boneco:
	return jogo.moradores.por(nome, onde, olhando)

func sai(nome: String) -> void:
	jogo.moradores.tirar(nome)

## "Candeeiro" ou "Candeeira", conforme a escolha do jogador.
func trato() -> String:
	return "Candeeira" if jogo.jog.ficha.candeeira else "Candeeiro"
