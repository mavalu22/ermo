extends SceneTree
## Mochila, receitas, comercio, melhoria e salvamento contra o documento.

var falhas := 0
var feitos := 0

func certo(nome: String, deu: Variant, espera: Variant = true, folga := 0.01) -> void:
	feitos += 1
	var ok: bool = absf(float(deu) - float(espera)) <= folga if typeof(espera) in [TYPE_INT, TYPE_FLOAT] and typeof(deu) in [TYPE_INT, TYPE_FLOAT] else deu == espera
	if not ok:
		falhas += 1
		print("FALHA %s: deu %s, esperava %s" % [nome, deu, espera])

func _initialize() -> void:
	var f := _pronta()
	_carregar(f)
	_receitas()
	_comercio()
	_melhoria()
	_vestir()
	_consumo()
	_guardar()
	_tudo_se_consegue()
	print("itens: %d verificacoes, %d falhas" % [feitos, falhas])
	if falhas == 0:
		print("PRONTO")
	quit(0 if falhas == 0 else 1)

func _pronta() -> Mochila:
	var f := Ficha.nova("vaqueiro")
	f.armas.assign([{mao = Tabelas.arma("Guiada de Vaqueiro")}, {mao = Tabelas.arma("Facão de Roçado")}])
	for p: String in Ficha.PARTES:
		f.armadura[p] = {categoria = "media", nivel = 1}
	return Mochila.new(f)

func _carregar(m: Mochila) -> void:
	certo("peso vestido: 5 + 2 + 14", m.peso(), 21.0)
	certo("carga com Forca 7", m.ficha.carga_max(), 61.0)
	certo("so cabem 3 frascos", m.por("Óleo de Mamona", 5), 3)
	certo("e nem um a mais", m.por("Óleo de Sebo", 1), 0)
	certo("peso com oleo", m.peso(), 22.5)
	m.por("Ferro Pardo", 400)
	certo("acima do limite nao corre", m.faixa_de_carga(), 3)
	m.tirar("Ferro Pardo", 400)
	certo("leve outra vez", m.faixa_de_carga(), 0)
	certo("nao tira o que nao tem", m.tirar("Sebo"), false)

func _receitas() -> void:
	var m := _pronta()
	m.ficha.vintens = 1000
	var r := Tabelas.receita("Óleo de Mamona")
	certo("receita de fase 1 ja vem sabida", m.receitas.has("Óleo de Sebo"))
	certo("a do óleo de mamona se aprende com Ambrósio", m.receitas.has("Óleo de Mamona"), false)
	m.receitas["Óleo de Mamona"] = true
	certo("Tora Suspensa nao", m.receitas.has("Tora Suspensa"), false)
	certo("sem material nao faz", m.fazer(r), false)
	m.por("Mamona", 3)
	certo("com 3 Mamona faz", m.fazer(r))
	certo("gastou a mamona", m.quantos("Mamona"), 0)
	certo("ganhou um frasco", m.quantos("Óleo de Mamona"), 1)
	m.por("Lenha", 2)
	m.por("Osso", 1)
	certo("flechas", m.fazer(Tabelas.receita("Flecha de Caça")))
	certo("rendem dez", m.quantos("Flecha de Caça"), 10)
	# nenhuma receita pode dar lucro fabricando e revendendo, nem com material comprado na loja
	var pior := -INF
	for q: Dictionary in Tabelas.t().receitas:
		var custo: float = q.vintens
		var compravel := true
		for mat: String in q.materiais:
			compravel = compravel and not Tabelas.item(mat).get("unico", false)
			custo += Tabelas.preco(mat) * q.materiais[mat]
		if compravel:
			pior = maxf(pior, Mochila.valor_de_venda(q.nome, true) * q.rende - custo)
	certo("nenhuma receita da lucro", pior < 0.0)
	# quase toda receita custa entre 40% e 70% do preco do que rende
	for q: Dictionary in Tabelas.t().receitas:
		if q.equipamento or q.nome.begins_with("Lasca"):
			continue
		var k: float = Mochila.custo_dos_materiais(q.nome) / Tabelas.preco(q.nome)
		certo("custo de %s (%.0f%%)" % [q.nome, k * 100], k >= 0.395 and k <= 0.705)
	var raiz := Ficha.nova("raizeiro")
	var mr := Mochila.new(raiz)
	for mat: String in Tabelas.receita("Garrafada de Arnica").materiais:
		mr.por(mat, 9)
	mr.fazer(Tabelas.receita("Garrafada de Arnica"))
	certo("raizeiro rende 3 doses", mr.quantos("Garrafada de Arnica"), 3)

func _comercio() -> void:
	var m := _pronta()
	m.ficha.vintens = 100
	certo("preco cheio", Mochila.preco_na_loja("Óleo de Mamona"), 20)
	certo("mascate cobra metade a mais", Mochila.preco_na_loja("Óleo de Mamona", 0, true), 30)
	certo("cinco vilas habitadas: 10%", Mochila.preco_na_loja("Óleo de Mamona", 5), 18)
	certo("o desconto para em 10%", Mochila.preco_na_loja("Óleo de Mamona", 40), 18)
	certo("compra", m.comprar("Óleo de Mamona", 20))
	certo("pagou", m.ficha.vintens, 80)
	certo("sem dinheiro nao compra", m.comprar("Arco de Caça", 120), false)
	certo("vende por 40%", m.vender("Óleo de Mamona"), 8)
	m.por("Óleo de Mamona", 1, true)
	certo("o que fez vale 40% dos materiais", m.vender("Óleo de Mamona"), floori(0.4 * 3 * Tabelas.preco("Mamona")))
	m.por("Ferradura da Mula")
	certo("resto unico nao se vende", m.vender("Ferradura da Mula"), 0)
	certo("e continua na mochila", m.quantos("Ferradura da Mula"), 1)
	m.por_peca("Leitoa de Latão")
	certo("reliquia nao se vende", m.vender_peca(0), 0)

func _melhoria() -> void:
	var m := _pronta()
	m.ficha.vintens = 150
	m.por("Ferro Pardo", 15)
	m.por("Chocalho de Cascavel", 6)
	m.por("Garra de Arranca-Línguas")
	var a: Dictionary = m.ficha.armas[0].mao
	var antes := m.ficha.dano(1.0)
	for i in 5:
		certo("melhoria +%d" % (i + 1), m.melhorar(a))
	certo("custou 150 vintens", m.ficha.vintens, 0)
	certo("e todo o ferro", m.quantos("Ferro Pardo"), 0)
	certo("+5 da 15% de dano", m.ficha.dano(1.0) / antes, 1.15, 0.001)
	certo("nao passa de +5", m.melhorar(a), false)
	certo("couro melhora na Selaria", Mochila.custo_da_melhoria({nome = "Terno de Couro Campeiro", melhoria = 0}).estacao, "Selaria")

func _vestir() -> void:
	var m := _pronta()
	m.por_peca("Rabo de Galo")
	m.vestir(0, 1)
	certo("vestiu", m.ficha.armas[1].mao.nome, "Rabo de Galo")
	certo("a antiga voltou", m.pecas[0].nome, "Facão de Roçado")
	m.por_peca("Rodela de Sola")
	m.vestir(1, 1)
	m.ficha.conjunto = 1
	certo("escudo na outra mao", m.ficha.secundaria(), "escudo")
	certo("estabilidade de 60% mais Fibra", m.ficha.estabilidade(), 0.65)
	m.por_peca("Arco de Caça")
	m.vestir(m.pecas.size() - 1, 1)
	certo("arma de duas maos solta o escudo", m.ficha.secundaria(), "")
	for p: String in Ficha.PARTES:
		m.por_peca("Terno de Couro Campeiro", p)
	while m.pecas.any(func(q: Dictionary) -> bool: return q.nome == "Terno de Couro Campeiro"):
		for i in m.pecas.size():
			if m.pecas[i].nome == "Terno de Couro Campeiro":
				m.vestir(i)
				break
	certo("defesa do terno Boa de nivel 4", m.ficha.defesa(), (14 + 2 * 4) * 1.05, 0.01)
	m.por_peca("Fivela de Arreio")
	m.vestir(m.pecas.size() - 1)
	certo("acessorio", m.ficha.acessorios.fivela, "Fivela de Arreio")
	certo("carga 6 kg maior", m.ficha.carga_max(), 67.0)
	m.por_peca("Leitoa de Latão")
	m.vestir(m.pecas.size() - 1)
	certo("a Leitoa abre o quinto espaco rapido", m.rapidos.size(), 5)

func _consumo() -> void:
	for n: String in Tabelas.t().itens:
		var i := Tabelas.item(n)
		if not i.get("v1", false) or i.tipo in ["oleo", "material"] or n.begins_with("Flecha"):
			continue
		certo(n + " da v1 tem efeito programado", Consumo.COMIDA.has(n) or Consumo.PREPARO.has(n) or Consumo.ENGENHO.has(n))
	var f := Ficha.nova("vaqueiro")
	f.comida = {nome = "Caldo de Mocotó", resta = 60.0}
	certo("caldo da 30 de vida maxima", f.vida_max(), 135.0 + 30.0)
	f.passar(61.0)
	certo("e passa", f.vida_max(), 135.0)

func _guardar() -> void:
	var m := _pronta()
	m.por("Trapo", 7)
	m.por("Óleo de Sebo", 2, true)
	m.por_peca("Presa no Barbante")
	m.ficha.ganhar_xp(900)
	var e := Estado.new()
	e.lumes[12] = true
	e.grandes[0] = true
	e.vilas["Curral Velho"] = Estado.HABITADA
	e.hora = 0.4
	e.dia = 3
	e.ultimo_fogo = Vector3(10, 2, -30)
	certo("grava", Salvo.gravar("_teste", {ficha = m.ficha.salvar(), mochila = m.salvar(), estado = e.salvar()}))
	var d := Salvo.ler("_teste")
	var f2 := Ficha.abrir(d.ficha)
	var m2 := Mochila.abrir(d.mochila, f2)
	var e2 := Estado.abrir(d.estado)
	certo("nivel", f2.nivel, m.ficha.nivel)
	certo("dano igual", f2.dano(1.8), m.ficha.dano(1.8), 0.001)
	certo("defesa igual", f2.defesa(), m.ficha.defesa(), 0.001)
	certo("itens", m2.itens, m.itens)
	certo("pecas", m2.pecas.size(), 1)
	certo("peso igual", m2.peso(), m.peso(), 0.001)
	certo("lume aceso", e2.lumes.has(12))
	certo("regiao acesa", e2.grandes.has(0))
	certo("vila", e2.vila("Curral Velho"), Estado.HABITADA)
	certo("dia e hora", e2.dia + e2.hora, 3.4, 0.0001)
	certo("ultimo fogo", e2.ultimo_fogo, Vector3(10, 2, -30))
	certo("regrava por cima", Salvo.gravar("_teste", d))
	Salvo.apagar("_teste")
	certo("apaga", Salvo.ler("_teste").is_empty())

## Nada da primeira versao pode existir so na tabela: cada coisa tem de vir de loja, bau, queda, receita ou missao.
func _tudo_se_consegue() -> void:
	var fontes := ""
	for a: String in ["historia/gente", "historia/principais", "historia/secundarias", "historia/contratos", "mundo/achados", "jogo", "tela/menu"]:
		fontes += FileAccess.get_file_as_string("res://codigo/%s.gd" % a)
	var t := Tabelas.t()
	for g: String in ["armas", "focos", "armaduras", "acessorios", "selas", "magias"]:
		for n: String in t[g]:
			if t[g][n].v1:
				certo("se consegue " + n, fontes.contains("\"%s\"" % n))
	var quedas := []
	for c: String in t.quedas:
		if t.quedas[c].v1:
			for q: Array in t.quedas[c].itens:
				quedas.append(q[0])
	for n: String in t.itens:
		if t.itens[n].get("v1", false):
			certo("se consegue " + n, n in quedas or fontes.contains("\"%s\"" % n) or not Tabelas.receita(n).is_empty() and Tabelas.receita(n).v1)
	var m := _pronta()
	certo("cabem 20 flechas a mao", m.por("Flecha de Caça", 50), 20)
	certo("30 para o Mateiro", Mochila.new(Ficha.nova("mateiro")).flechas_max, 30)
	m.flechas_max = 40
	certo("e 40 com a Aljava", m.por("Flecha de Caça", 50), 20)
