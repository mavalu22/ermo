class_name Menu
extends Control
## Mapa, mochila, oficio, acoes e caderno; e, junto de alguem, conversa, loja e estacao de oficio.

signal fechou

const ABAS := ["Mapa", "Mochila", "Ofício", "Ações", "Caderno", "Fama"]
const ATRIBUTOS := {
	"forca": ["Força", "+3% de dano com Malho, Machado e Porrete; +3 kg de carga"],
	"destreza": ["Destreza", "+3% de dano com Faca, Arco e Bacamarte; +0,5% de crítico"],
	"vigor": ["Vigor", "+10 de vida"],
	"fibra": ["Fibra", "+4 de fôlego; +1% de estabilidade ao bloquear"],
	"tino": ["Tino", "+3% de poder em Raiz, Toada e Breu; +2,5 de Brasa"],
	"chama": ["Chama", "+3% de poder em Candeia e Têmpera; +0,1 m de luz; +2,5 de Brasa"],
}
var jogo: Jogo
var aba := ""
var _corpo: Control
var _escolhido := ""
var _modo := ""
var papel_titulo := ""
var papel_texto := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Estilo.tema()
	visible = false

func abrir(qual: String, extra := "") -> void:
	aba = qual
	_modo = extra
	_escolhido = ""
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if aba == "Papel" and extra == "teclas":
		papel_titulo = "Teclas"
		papel_texto = Telas.TECLAS
	jogo.pausar(aba not in ["Conversa", "Espelho"])
	if aba == "Conversa" and not jogo.moradores.com_nome.get(extra, null) == null:
		jogo.camera.olhar_para(jogo.moradores.com_nome[extra].global_position)
	jogo.som.tocar("clique", -8.0)
	_montar()

## Mostra um texto achado.
func papel(t: String, texto: String) -> void:
	papel_titulo = t
	papel_texto = texto
	abrir("Papel")

func fechar() -> void:
	if not visible:
		return
	visible = false
	for c in get_children():
		c.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if jogo.conduz else Input.MOUSE_MODE_VISIBLE
	jogo.pausar(false)
	fechou.emit()

func _unhandled_input(e: InputEvent) -> void:
	if not visible or aba in Telas.PRESAS:
		return
	for par in [["mapa", "Mapa"], ["mochila", "Mochila"], ["caderno", "Caderno"]]:
		if e.is_action_pressed(par[0]):
			get_viewport().set_input_as_handled()
			if aba == par[1]:
				fechar()
			else:
				abrir(par[1])
			return
	if e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		fechar()

# ---------------------------------------------------------------- moldura
func _montar() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if aba == "Conversa":
		_conversa()
		return
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, .55 if aba != "Espelho" else 0.0)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	if Telas.tem(aba):
		Telas.montar(self)
		return
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.offset_left = 110
	p.offset_right = -110
	p.offset_top = 60
	p.offset_bottom = -60
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	v.add_child(topo)
	if aba in ABAS:
		for a: String in ABAS:
			var b := Estilo.botao(a, abrir.bind(a))
			if a == aba:
				b.add_theme_color_override("font_color", Estilo.OURO)
			topo.add_child(b)
	else:
		topo.add_child(Estilo.titulo(_nome_da_tela(), 30))
	var meio := Control.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(meio)
	topo.add_child(Estilo.etiqueta("%d vinténs" % jogo.jog.ficha.vintens, Estilo.OURO, 21))
	topo.add_child(Estilo.botao("Fechar", fechar))
	_corpo = HBoxContainer.new()
	_corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corpo.add_theme_constant_override("separation", 30)
	v.add_child(_corpo)
	match aba:
		"Mapa":
			var m := TelaDeMapa.new()
			m.jogo = jogo
			m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			m.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_corpo.add_child(m)
			v.add_child(Estilo.nota("Arraste para mover, use a roda para aproximar e o botão direito para marcar um destino: o mapa calcula o óleo da ida."))
		"Mochila":
			_mochila()
		"Ofício":
			_oficio()
		"Ações":
			_acoes()
		"Caderno":
			_caderno()
		"Fama":
			_fama()
		"Loja":
			_loja()
		"Estação":
			_estacao()
		"Mestre":
			_mestre()
		"Fogo":
			_fogo()

func _nome_da_tela() -> String:
	if aba == "Loja":
		return Gente.LOJAS[_modo].nome
	if aba == "Mestre":
		return "Aprender com " + _modo
	return _modo if aba == "Estação" else "Junto ao fogo"

func _coluna(larg := 0, peso := 1.0) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if larg > 0:
		s.custom_minimum_size.x = larg
	else:
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_stretch_ratio = peso
	_corpo.add_child(s)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	s.add_child(v)
	return v

func _linha(col: Control, texto: String, direita: String, quando: Callable, ligado := true, marcado := false) -> Button:
	var b := Estilo.botao(texto, quando, ligado)
	if marcado:
		b.add_theme_color_override("font_color", Estilo.OURO)
	if direita:
		var l := Estilo.nota(direita, Estilo.APAGADO, 17)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		l.offset_left = -260
		l.offset_right = -14
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	col.add_child(b)
	return b

func _escolher(n: String) -> void:
	_escolhido = n
	_montar()

# ---------------------------------------------------------------- mochila
func _mochila() -> void:
	var m := jogo.jog.mochila
	var f := jogo.jog.ficha
	var e := _coluna()
	var carga := m.peso()
	e.add_child(Estilo.nota("Peso %s de %.0f kg, %s" % [Estilo.num(carga), f.carga_max(), ["esquiva longa", "esquiva normal", "esquiva curta", "carregado demais para correr"][m.faixa_de_carga()]], Estilo.OURO))
	for g: Array in [["Óleos", "oleo"], ["Comida", "comida"], ["Preparos", "preparo"], ["Munição e engenhos", "engenho"], ["Materiais", "material"]]:
		var nomes := m.itens.keys().filter(func(n: String) -> bool: return Tabelas.item(n).tipo == g[1])
		if nomes.is_empty():
			continue
		nomes.sort()
		e.add_child(Estilo.titulo(g[0], 21))
		for n: String in nomes:
			_linha(e, n, "%d" % m.itens[n], _escolher.bind(n), true, n == _escolhido)
	if not m.pecas.is_empty():
		e.add_child(Estilo.titulo("Equipamento guardado", 21))
		for i in m.pecas.size():
			var q: Dictionary = m.pecas[i]
			_linha(e, _nome_da_peca(q), "", _escolher.bind("#%d" % i), true, _escolhido == "#%d" % i)
	var d := _coluna()
	if _escolhido.begins_with("#"):
		_detalhe_da_peca(d, int(_escolhido.trim_prefix("#")))
	elif _escolhido and m.itens.has(_escolhido):
		_detalhe_do_item(d, _escolhido)
	var v := _coluna(430)
	v.add_child(Estilo.titulo("%s, nível %d" % [f.nome_da_classe(), f.nivel], 24))
	for i in f.armas.size():
		var a: Dictionary = f.armas[i].get("mao", {})
		v.add_child(Estilo.nota("%s  %s" % ["Em uso:" if i == f.conjunto else "Na troca:", _nome_da_arma(a) + (" e " + f.armas[i].secundaria_nome if f.armas[i].get("secundaria_nome", "") else "")], Estilo.CREME))
	for p: String in ["cabeca", "tronco", "maos", "pes"]:
		var a: Dictionary = f.armadura.get(p, {})
		v.add_child(Estilo.nota("%s  %s" % [{"cabeca": "Cabeça:", "tronco": "Tronco:", "maos": "Mãos:", "pes": "Pés:"}[p], a.get("nome", "roupa de partida") if not a.is_empty() else "nada"], Estilo.CREME))
	for a: String in ["cordao", "anel", "fivela"]:
		v.add_child(Estilo.nota("%s  %s" % [{"cordao": "Cordão:", "anel": "Anel:", "fivela": "Fivela:"}[a], f.acessorios.get({"cordao": "cordão"}.get(a, a), "nada")], Estilo.CREME))
	v.add_child(Estilo.nota("Dano do golpe leve %d\nDefesa %d, reduz %d%%\nBloqueio %d%%\nCrítico %s%%" % [roundi(f.dano(1.0)), roundi(f.defesa()), roundi(100.0 - Ficha.reduzir(100.0, f.defesa())), roundi(f.estabilidade() * 100), Estilo.num(f.chance_critica() * 100)], Estilo.APAGADO))

func _nome_da_arma(a: Dictionary) -> String:
	if a.is_empty():
		return "nada"
	var g := int(a.get("melhoria", 0))
	return a.get("nome", Armas.FAMILIAS[a.familia].nome) + (" +%d" % g if g else "")

func _nome_da_peca(q: Dictionary) -> String:
	return q.nome + (" (%s)" % {"tronco": "tronco", "pes": "pés", "cabeca": "cabeça", "maos": "mãos"}[q.parte] if q.parte else "") + (" +%d" % q.melhoria if q.melhoria else "")

func _detalhe_do_item(d: VBoxContainer, n: String) -> void:
	var i := Tabelas.item(n)
	d.add_child(Estilo.titulo(n, 28))
	if i.efeito:
		d.add_child(Estilo.nota(i.efeito, Estilo.CREME, 19))
	if i.get("duracao", ""):
		d.add_child(Estilo.nota("Dura: " + i.duracao))
	if i.get("onde", ""):
		d.add_child(Estilo.nota("Onde se junta mais: " + i.onde))
		d.add_child(Estilo.nota("Serve para: " + i.usado))
	d.add_child(Estilo.nota("Pesa %s kg. Vale %d vinténs." % [Estilo.num(i.peso, 2), i.preco]))
	if i.tipo in ["oleo", "comida", "preparo", "engenho"]:
		var porque := Consumo.da_para(n, jogo.jog)
		d.add_child(Estilo.botao("Usar" if not porque else porque, func() -> void:
			var r := Consumo.usar(n, jogo.jog)
			if r:
				jogo.hud.avisar(n, r, 2.4)
			_montar(), not porque))
	if i.tipo in ["preparo", "engenho", "comida", "oleo"]:
		d.add_child(Estilo.nota("Acesso rápido (tecla Q troca com a roda):"))
		for k in jogo.jog.mochila.rapidos.size():
			d.add_child(Estilo.botao("Espaço %d: %s" % [k + 1, jogo.jog.mochila.rapidos[k] if jogo.jog.mochila.rapidos[k] else "vazio"], func() -> void:
				jogo.jog.mochila.rapidos[k] = n
				_montar()))

func _detalhe_da_peca(d: VBoxContainer, i: int) -> void:
	var m := jogo.jog.mochila
	if i >= m.pecas.size():
		return
	var q: Dictionary = m.pecas[i]
	_ficha_da_peca(d, q.nome)
	var g := Tabelas.grupo(q.nome)
	if g == "armas" or g == "focos":
		for c in 2:
			d.add_child(Estilo.botao("Vestir no conjunto %d" % (c + 1), _vestir.bind(i, c)))
	elif g != "selas":
		d.add_child(Estilo.botao("Vestir", _vestir.bind(i, 0)))

func _ficha_da_peca(d: VBoxContainer, nome: String) -> void:
	var t := Tabelas.peca(nome)
	d.add_child(Estilo.titulo(nome, 28))
	d.add_child(Estilo.nota("%s, %s" % [t.faixa, t.raridade], Estilo.OURO))
	if t.has("dano"):
		d.add_child(Estilo.nota("%s de nível %d. Dano leve %d." % [Armas.FAMILIAS[t.familia].nome, t.nivel, t.dano], Estilo.CREME))
	if t.has("categoria"):
		d.add_child(Estilo.nota("Armadura %s. %s" % [{"leve": "leve", "media": "média", "pesada": "pesada"}[t.categoria], t.como], Estilo.CREME))
		d.add_child(Estilo.nota("Com 2 peças: %s\nCom 4 peças: %s" % [t.com2, t.com4], Estilo.CREME))
	if t.has("efeito"):
		d.add_child(Estilo.nota(t.efeito, Estilo.CREME))

func _vestir(i: int, c: int) -> void:
	jogo.jog.mochila.vestir(i, c)
	jogo.jog.vestir_arma()
	_escolhido = ""
	_montar()

# ---------------------------------------------------------------- oficio
func _oficio() -> void:
	var f := jogo.jog.ficha
	var perto := jogo.junto_ao_fogo()
	var a := _coluna(520)
	a.add_child(Estilo.titulo("Nível %d" % f.nivel, 28))
	a.add_child(Estilo.nota("%d de %d de experiência" % [f.xp, Ficha.custo_do_nivel(f.nivel)]))
	a.add_child(Estilo.nota("%d pontos de atributo%s" % [f.pontos_atributo, "" if perto else ". Só se distribuem junto a um fogo aceso"], Estilo.OURO))
	for k: String in ATRIBUTOS:
		var b := _linha(a, ATRIBUTOS[k][0], "%d" % f.atributos[k], func() -> void:
			f.por_ponto(k)
			_montar(), perto and f.pontos_atributo > 0 and f.atributos[k] < Ficha.TETO_ATRIBUTO)
		b.tooltip_text = ATRIBUTOS[k][1]
		a.add_child(Estilo.nota(ATRIBUTOS[k][1], Estilo.APAGADO, 15))
	var h := _coluna()
	h.add_child(Estilo.titulo("Tronco de " + f.nome_da_classe(), 26))
	h.add_child(Estilo.nota("%d pontos de ofício" % f.pontos_oficio, Estilo.OURO))
	for n: String in Habilidades.do_tronco(f.classe):
		var t: Dictionary = Tabelas.t().habilidades[n]
		var g := int(f.habilidades.get(n, 0))
		var pode: bool = perto and f.pontos_oficio > 0 and g < 3 and f.nivel >= int(t.nivel)
		_linha(h, n, ("nível %d" % t.nivel if f.nivel < int(t.nivel) else "grau %d de 3" % g) + (", ativa" if t.ativa else ""), func() -> void:
			Habilidades.aprender(f, n)
			_montar(), pode, g > 0)
		h.add_child(Estilo.nota(t.efeito + (" Custo: " + t.custo + "." if t.ativa else ""), Estilo.APAGADO, 15))
	var p := _coluna(400)
	p.add_child(Estilo.titulo("Prática das armas", 24))
	for fam: String in Ficha.CLASSES[f.classe].familias:
		p.add_child(Estilo.nota("%s: grau %d, %d golpes" % [Armas.FAMILIAS[fam].nome, f.grau_de_pratica(fam), f.pratica.get(fam, 0)], Estilo.CREME))
	p.add_child(Estilo.titulo("Candeia", 24))
	p.add_child(Estilo.nota("%d Fagulhas" % f.fagulhas, Estilo.OURO))
	for m: Array in [["reservatorio", "Reservatório", "%d medidas" % f.reservatorio(), 4], ["alcance", "Alcance da luz", Estilo.num(f.alcance_da_luz()) + " m", 4], ["goles", "Goles da cabaça", "%d" % f.goles_max(), 5], ["clarao", "Força do Clarão", "degrau %d" % f.melhorias.clarao, 4]]:
		var g := int(f.melhorias[m[0]])
		_linha(p, m[1], m[2] + ("" if g >= m[3] else "  (%d)" % (g + 1)), func() -> void:
			f.fagulhas -= g + 1
			f.melhorias[m[0]] = g + 1
			_montar(), perto and g < m[3] and f.fagulhas >= g + 1)

# ---------------------------------------------------------------- acoes
func _acoes() -> void:
	var f := jogo.jog.ficha
	var perto := jogo.junto_ao_fogo()
	var vagas := Habilidades.vagas(f)
	var a := _coluna(480)
	a.add_child(Estilo.titulo("Espaços", 26))
	if not perto:
		a.add_child(Estilo.nota("Só se trocam junto a um fogo aceso.", Estilo.OURO))
	for i in vagas:
		_linha(a, "%d   %s" % [i + 1, f.acoes[i] if f.acoes[i] else "vazio"], "", func() -> void:
			_escolhido = str(i)
			_montar(), perto, _escolhido == str(i))
	var b := _coluna()
	b.add_child(Estilo.titulo("O que você sabe fazer", 26))
	for n: String in Habilidades.conhecidas(f):
		var i := Habilidades.info(n)
		_linha(b, n, i.custo, func() -> void:
			var k := int(_escolhido) if _escolhido else f.acoes.find("")
			if k < 0 or k >= vagas:
				k = 0
			for j in f.acoes.size():
				if f.acoes[j] == n:
					f.acoes[j] = ""
			f.acoes[k] = n
			_escolhido = ""
			_montar(), perto, n in f.acoes)
		b.add_child(Estilo.nota(i.efeito, Estilo.APAGADO, 15))

# ---------------------------------------------------------------- caderno
func _caderno() -> void:
	var a := _coluna()
	a.add_child(Estilo.titulo("Missões", 26))
	var l := jogo.missoes_do_caderno()
	if l.is_empty():
		a.add_child(Estilo.nota("Nada anotado ainda."))
	for m: Dictionary in l:
		if m.feita:
			a.add_child(Estilo.nota("Feita: " + m.nome, Estilo.APAGADO, 21))
		else:
			a.add_child(Estilo.botao(("●  " if m.id == jogo.missoes.marcada() else "○  ") + m.nome, func() -> void:
				jogo.estado.marcas["marcada"] = m.id
				_montar()))
		a.add_child(Estilo.nota(m.agora, Estilo.APAGADO if m.feita else Estilo.CREME))
	var b := _coluna()
	b.add_child(Estilo.titulo("Campos do Lume Velho", 26))
	var e := jogo.estado
	var acesos := 0
	var todos := 0
	for f in jogo.fogos.lista:
		if f.tipo == "lume_menor" and f.regiao == 0:
			todos += 1
			acesos += int(f.aceso)
	b.add_child(Estilo.nota("Lumes menores: %d de %d" % [acesos, todos], Estilo.CREME))
	for v: String in Tabelas.t().vilas:
		if Tabelas.t().vilas[v].regiao == "Campos do Lume Velho":
			b.add_child(Estilo.nota("%s: %s" % [v, ["abandonada", "acesa", "habitada"][e.vila(v)]], [Estilo.APAGADO, Estilo.OURO, Estilo.CREME][e.vila(v)]))
	b.add_child(Estilo.titulo("Tempo", 24))
	b.add_child(Estilo.nota("Dia %d, %s" % [e.dia, "noite" if e.noite() else "dia claro"], Estilo.CREME))

func _fama() -> void:
	var a := _coluna(700)
	a.add_child(Estilo.titulo("Fama", 28))
	var abre := {"irmandade": "Conhecido: óleo de graça na matriz e a roupa Brim da Matriz. Amigo: mestres de Candeia cobram metade.", "camara": "Conhecido: contratos e uma arca maior. Amigo: 10% de desconto nas lojas.", "tropeiros": "Conhecido: viagem pela tropa e o facão Terçado de Tropeiro. Amigo: viagem por 10 vinténs."}
	for q: String in Contratos.FACCAO:
		a.add_child(Estilo.nota("%s: %s" % [Contratos.FACCAO[q], Jogo.grau_de_fama(jogo.fama(q))], Estilo.OURO, 22))
		a.add_child(Estilo.nota(abre[q]))
	var b := _coluna()
	b.add_child(Estilo.titulo("Lembranças", 28))
	for n: String in jogo.jog.ficha.lembrancas:
		b.add_child(Estilo.nota(n, Estilo.OURO, 21))
		b.add_child(Estilo.nota(Tabelas.t().lembrancas[n].efeito, Estilo.CREME))
	if jogo.jog.ficha.lembrancas.is_empty():
		b.add_child(Estilo.nota("Nenhuma ainda. Cada Grande Lume devolve uma."))

# ---------------------------------------------------------------- conversa
func _conversa() -> void:
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 300
	p.offset_right = -300
	p.offset_top = -360
	p.offset_bottom = -50
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Estilo.titulo(_modo, 26))
	var c: Dictionary = jogo.conversa(_modo)
	var t := Estilo.nota(c.fala, Estilo.CREME, 22)
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(t)
	for o: Dictionary in c.opcoes:
		var b := Estilo.botao(("◆  " if o.get("muda", false) else "") + o.texto, func() -> void: o.quando.call())
		v.add_child(b)
	if v.get_child_count() > 2 and jogo.conduz:
		(v.get_child(2) as Button).grab_focus()

func refazer() -> void:
	if visible:
		_montar()

# ---------------------------------------------------------------- loja e oficios
func _loja() -> void:
	var l: Dictionary = Gente.LOJAS[_modo]
	var m := jogo.jog.mochila
	var f := jogo.jog.ficha
	var hab := jogo.vilas_habitadas()
	var a := _coluna()
	a.add_child(Estilo.titulo("Comprar", 25))
	for n: String in l.itens:
		var custo := Mochila.preco_na_loja(n, hab, l.get("mascate", false))
		if jogo.fama("camara") >= Jogo.FAMA_AMIGO:
			custo = maxi(1, roundi(custo * 0.9))
		var resta := jogo.estoque(_modo, n)
		_linha(a, n, "%d vinténs%s" % [custo, ", %d" % resta if resta < 99 else ""], func() -> void:
			if m.comprar(n, custo):
				jogo.baixar_estoque(_modo, n)
			_escolher(n), f.vintens >= custo and resta > 0)
	for n: String in l.pecas:
		if Tabelas.grupo(n) == "armaduras":
			for p: String in Ficha.PARTES:
				_comprar_peca(a, n, p, hab)
		else:
			_comprar_peca(a, n, "", hab)
	for n: String in l.receitas:
		if not m.receitas.has(n):
			_linha(a, "Receita: " + n, "%d vinténs" % Gente.PRECO_RECEITA, func() -> void:
				f.vintens -= Gente.PRECO_RECEITA
				m.receitas[n] = true
				_montar(), f.vintens >= Gente.PRECO_RECEITA)
	if _modo == "couro" and m.flechas_max < 40:
		_linha(a, "Aljava de Palha", "60 vinténs", func() -> void:
			f.vintens -= 60
			m.flechas_max = 40
			jogo.hud.ganhou("Aljava de Palha", 1)
			_montar(), f.vintens >= 60)
	if l.has("burro"):
		var tem: bool = jogo.estado.marcas.has("burro")
		var custo: int = int(l.burro) - (70 if jogo.estado.marcas.has("desconto_burro") else 0)
		_linha(a, "Burro", "comprado" if tem else "%d vinténs" % custo, func() -> void:
			f.vintens -= custo
			jogo.estado.marcas["burro"] = true
			jogo.hud.avisar("O burro é seu", "Chame com H fora da cidade")
			_montar(), not tem and f.vintens >= custo)
		_tropa(a)
	var b := _coluna()
	b.add_child(Estilo.titulo("Vender", 25))
	for n: String in m.itens:
		var v := floori(Mochila.valor_de_venda(n, m.feitos.get(n, 0) > 0))
		_linha(b, "%s  ×%d" % [n, m.itens[n]], "%d" % v if v > 0 else "não se vende", func() -> void:
			m.vender(n)
			_montar(), v > 0)
	for i in m.pecas.size():
		var v := floori(Mochila.valor_de_venda(m.pecas[i].nome, m.pecas[i].feita))
		_linha(b, _nome_da_peca(m.pecas[i]), "%d" % v if v > 0 else "não se vende", func() -> void:
			m.vender_peca(i)
			_montar(), v > 0)
	var d := _coluna(400)
	if _escolhido:
		if Tabelas.grupo(_escolhido):
			_ficha_da_peca(d, _escolhido)
		else:
			d.add_child(Estilo.titulo(_escolhido, 26))
			d.add_child(Estilo.nota(Tabelas.item(_escolhido).efeito if Tabelas.item(_escolhido).efeito else "Serve para: " + Tabelas.item(_escolhido).get("usado", ""), Estilo.CREME))
	if l.estacao:
		d.add_child(Estilo.botao("Usar: " + l.estacao, abrir.bind("Estação", l.estacao)))
	if _modo == "couro":
		d.add_child(Estilo.botao("Bancada", abrir.bind("Estação", "Bancada")))

## Viagem pela tropa e o que os Tropeiros guardam para conhecidos.
func _tropa(a: VBoxContainer) -> void:
	var f := jogo.jog.ficha
	if jogo.fama("tropeiros") >= Jogo.FAMA_CONHECIDO:
		_comprar_peca(a, "Terçado de Tropeiro", "", jogo.vilas_habitadas())
	if not jogo.estado.marcas.has("cangalha") and jogo.estado.marcas.has("burro"):
		_linha(a, "Cangalha Simples", "70 vinténs", func() -> void:
			f.vintens -= 70
			jogo.estado.marcas["cangalha"] = true
			_montar(), f.vintens >= 70)
	if not jogo.estado.grandes.has(0) and jogo.estado.marcas.get("cancela", "") != "perdida":
		return
	var custo := 0 if jogo.estado.marcas.get("cancela", "") == "perdida" else 10 if jogo.fama("tropeiros") >= Jogo.FAMA_AMIGO else 30
	for v: String in Gente.DAS_VILAS:
		if jogo.estado.vila(v) == Estado.HABITADA:
			_linha(a, "Viajar com a tropa até " + v, "%d vinténs" % custo, func() -> void:
				f.vintens -= custo
				fechar()
				jogo.viajar_pela_tropa(v), f.vintens >= custo)

func _comprar_peca(a: VBoxContainer, n: String, p: String, hab: int) -> void:
	var custo := Mochila.preco_na_loja(n, hab)
	_linha(a, _nome_da_peca({nome = n, parte = p, melhoria = 0}), "%d vinténs" % custo, func() -> void:
		jogo.jog.mochila.comprar(n, custo, p)
		_escolher(n), jogo.jog.ficha.vintens >= custo)

func _estacao() -> void:
	var m := jogo.jog.mochila
	var a := _coluna()
	a.add_child(Estilo.titulo("Fazer", 25))
	for r: Dictionary in Tabelas.receitas_da(_modo):
		if not m.receitas.has(r.nome):
			continue
		_linha(a, r.nome, "", func() -> void: _escolher(r.nome), true, r.nome == _escolhido)
	var d := _coluna()
	if _escolhido:
		var r := Tabelas.receita(_escolhido)
		d.add_child(Estilo.titulo(r.nome, 28))
		d.add_child(Estilo.nota(Tabelas.item(r.nome).get("efeito", Tabelas.peca(r.nome).get("efeito", "")), Estilo.CREME))
		for mat: String in r.materiais:
			d.add_child(Estilo.nota("%s: %d de %d" % [mat, m.quantos(mat), r.materiais[mat]], Estilo.CREME if m.quantos(mat) >= r.materiais[mat] else Color("#e07a5a")))
		if r.vintens > 0:
			d.add_child(Estilo.nota("%d vinténs" % r.vintens))
		d.add_child(Estilo.botao("Fazer %d" % r.rende, func() -> void:
			m.fazer(r)
			_montar(), m.pode_fazer(r)))
	if _modo in ["Forja", "Selaria"]:
		var g := _coluna()
		g.add_child(Estilo.titulo("Melhorar o que você usa", 25))
		var usadas: Array = jogo.jog.ficha.armas.map(func(c: Dictionary) -> Dictionary: return c.get("mao", {})) + jogo.jog.ficha.armadura.values()
		for q: Dictionary in usadas:
			var c := Mochila.custo_da_melhoria(q)
			if c.is_empty() or c.estacao != _modo:
				continue
			var pede := ", ".join(PackedStringArray(c.materiais.keys().map(func(x: String) -> String: return "%d %s" % [c.materiais[x], x])))
			_linha(g, "%s para +%d" % [_nome_da_arma(q) if q.has("familia") else q.nome, int(q.melhoria) + 1], "%d vinténs" % c.vintens, func() -> void:
				m.melhorar(q)
				_montar(), m.falta_para(c).is_empty() and jogo.jog.ficha.vintens >= c.vintens)
			g.add_child(Estilo.nota(pede, Estilo.APAGADO, 15))

func _mestre() -> void:
	var f := jogo.jog.ficha
	var a := _coluna()
	for n: String in Gente.LISTA[_modo].mestre:
		var t: Dictionary = Tabelas.t().magias[n]
		var sabe: bool = n in f.magias
		var pode := Habilidades.pode_aprender_magia(f, n)
		var custo := 50 if t.escola == "candeia" and jogo.fama("irmandade") >= Jogo.FAMA_AMIGO else 100
		_linha(a, n, "você já sabe" if sabe else pode if pode else "%d vinténs" % custo, func() -> void:
			f.vintens -= custo
			f.magias.append(n)
			jogo.hud.avisar(n, "Equipe em Ações, junto a um fogo")
			_montar(), not sabe and not pode and f.vintens >= custo)
		a.add_child(Estilo.nota(t.efeito + " Custa %d de Brasa." % t.custo))

func _fogo() -> void:
	var f2 := jogo.jog.ficha
	var a := _coluna(520)
	a.add_child(Estilo.nota("Vida, fôlego, Brasa, cabaça e candeia cheias.", Estilo.OURO, 20))
	for n: String in ["Ofício", "Ações", "Mochila", "Mapa"]:
		a.add_child(Estilo.botao({"Ofício": "Distribuir pontos e melhorar a candeia", "Ações": "Trocar as ações", "Mochila": "Arrumar a mochila", "Mapa": "Ver o mapa"}[n], abrir.bind(n)))
	a.add_child(Estilo.botao("Esperar o amanhecer" if jogo.estado.noite() else "Esperar a noite", func() -> void:
		jogo.esperar()
		fechar()))
	a.add_child(Estilo.botao("Salvar", func() -> void:
		jogo.salvar("manual")
		fechar()))
	if _modo == "praca":
		var arca := int(jogo.estado.marcas.get("arca", 0))
		a.add_child(Estilo.nota("Arca: %d vinténs guardados. O que está na arca não se perde." % arca))
		a.add_child(Estilo.botao("Guardar tudo na arca", func() -> void:
			jogo.estado.marcas["arca"] = arca + f2.vintens
			f2.vintens = 0
			_montar(), f2.vintens > 0))
		a.add_child(Estilo.botao("Tirar tudo da arca", func() -> void:
			f2.vintens += arca
			jogo.estado.marcas["arca"] = 0
			_montar(), arca > 0))
	if jogo.fama("irmandade") >= Jogo.FAMA_CONHECIDO and not jogo.estado.marcas.has("brim") and _modo == "praca":
		a.add_child(Estilo.botao("Vestir o Brim da Matriz, presente da Irmandade", func() -> void:
			jogo.estado.marcas["brim"] = true
			for p: String in Ficha.PARTES:
				jogo.jog.mochila.por_peca("Brim da Matriz", p)
			jogo.hud.ganhou("Brim da Matriz", 4)
			_montar()))
	var b := _coluna()
	b.add_child(Estilo.titulo("Viajar pelos fogos", 26))
	var lista := jogo.fogos.lista.filter(func(f: Fogos.Fogo) -> bool: return f.aceso and f.tipo in ["lume_menor", "grande_lume"] and f.onde.distance_to(jogo.jog.global_position) > 30.0)
	if _modo == "praca":
		b.add_child(Estilo.nota("Só se parte de um Lume."))
	elif lista.is_empty():
		b.add_child(Estilo.nota("Nenhum outro Lume aceso ainda."))
	else:
		for f: Fogos.Fogo in lista:
			b.add_child(Estilo.botao("%s, a %s" % [jogo.nome_do_fogo(f), Estilo.distancia(f.onde.distance_to(jogo.jog.global_position))], func() -> void:
				fechar()
				jogo.viajar(f)))
