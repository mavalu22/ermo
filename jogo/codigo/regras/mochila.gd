class_name Mochila
extends RefCounted
## O que se carrega, se usa, se fabrica, se compra e se vende (design/4-itens.md).

signal mudou
signal fabricou(nome: String)

const OLEOS_MAX := 3
const VENDA := 0.40
const ESTOQUE_DIA := 5
## Minerio, material da forja, material da selaria, material do +5 e vintens, por faixa e grau
const MELHORIA := {
	"De Roça": {minerio = ["Ferro Pardo", "Ferro Pardo", "Ferro Pardo", "Ferro Pardo", "Ferro Pardo"], forja = "Chocalho de Cascavel", selaria = "Pelo de Guará", ultimo = ["Garra de Arranca-Línguas"], vintens = [10, 20, 30, 40, 50]},
	"De Tropa": {minerio = ["Carvão de Pedra", "Carvão de Pedra", "Carvão de Pedra", "Pedra-Rubra", "Pedra-Rubra"], forja = "Ferrão de Escorpião", selaria = "Couro de Leão-Baio", ultimo = ["Chifre de Boi-Vaquim", "Dente de Gorjala"], vintens = [50, 100, 160, 210, 280]},
	"De Ofício": {minerio = ["Salitre", "Salitre", "Salitre", "Ferro de Brejo", "Ferro de Brejo"], forja = "Garra de Carcará", selaria = "Couro de Jacaré", ultimo = ["Saco do Papa-Figo", "Anel de Minhocão"], vintens = [100, 200, 320, 430, 550]},
	"De Mestre": {minerio = ["Estanho", "Estanho", "Estanho", "Sal Grosso", "Sal Grosso"], forja = "Casca de Siri", selaria = "Presa de Onça", ultimo = ["Pelo de Capelobo", "Barbatana de Ipupiara"], vintens = [250, 500, 800, 1100, 1350]},
	"De Ouro Frio": {minerio = ["Ouro Frio", "Ouro Frio", "Ouro Frio", "Ouro Frio", "Ouro Frio"], forja = "Pena de Penacho", selaria = "Pelo de Onça-Preta", ultimo = ["Olho de Mão-Pelada"], vintens = [400, 800, 1200, 1600, 2000]},
}

var itens := {}                             ## nome -> quantidade
var feitos := {}                            ## nome -> quantas destas o proprio jogador fez
var pecas: Array[Dictionary] = []           ## equipamento guardado: {nome, parte, melhoria, feita}
var receitas := {}                          ## receitas aprendidas
var rapidos := ["Garrafada de Arnica", "", "", ""]
var ficha: Ficha
var alforje_livre := 0.0                   ## kg que o burro leva quando esta por perto
var flechas_max := 20                      ## a mao; o Mateiro parte com 30, e a Aljava de Palha leva 40
var oleos_max := OLEOS_MAX                 ## 3 na mochila e mais 3 no alforje

func _init(f: Ficha = null) -> void:
	ficha = f
	if f and f.classe == "mateiro":
		flechas_max = 30
	for r: Dictionary in Tabelas.t().receitas:
		if not r.equipamento and r.nome != "Tora Suspensa" and int(Tabelas.item(r.nome).get("fase", 9)) == 1 and r.nome != "Óleo de Mamona":
			receitas[r.nome] = true

func quantos(nome: String) -> int:
	return itens.get(nome, 0)

## Poe na mochila e devolve quantos couberam. So o oleo tem limite de frascos.
func por(nome: String, q := 1, feita := false) -> int:
	if Tabelas.item(nome).get("tipo", "") == "oleo":
		q = mini(q, oleos_max - _frascos())
	elif nome.begins_with("Flecha"):
		q = mini(q, flechas_max - quantos("Flecha de Caça") - quantos("Flecha de Estopa"))
	if q <= 0:
		return 0
	itens[nome] = quantos(nome) + q
	if feita:
		feitos[nome] = feitos.get(nome, 0) + q
	mudou.emit()
	return q

func _frascos() -> int:
	var n := 0
	for i: String in itens:
		if Tabelas.item(i).tipo == "oleo":
			n += itens[i]
	return n

func tirar(nome: String, q := 1) -> bool:
	if quantos(nome) < q:
		return false
	itens[nome] -= q
	if feitos.has(nome):
		feitos[nome] = mini(feitos[nome], itens[nome])
		if feitos[nome] <= 0:
			feitos.erase(nome)
	if itens[nome] <= 0:
		itens.erase(nome)
	mudou.emit()
	return true

func por_peca(nome: String, parte := "", melhoria := 0, feita := false) -> void:
	pecas.append({nome = nome, parte = parte, melhoria = melhoria, feita = feita})
	mudou.emit()

# ---------------------------------------------------------------- peso
func peso() -> float:
	var p := 0.0
	for i: String in itens:
		p += Tabelas.peso(i) * itens[i]
	for q in pecas:
		p += Tabelas.peso(q.nome, q.parte)
	p -= minf(alforje_livre, p)               # o que vai no alforje nao pesa nas costas
	if ficha:
		for c in ficha.armas:
			if c.has("mao") and not c.mao.is_empty():
				p += PESO_DA_FAMILIA(c.mao.familia)
			if c.get("secundaria", ""):
				p += 2.0 if c.get("secundaria_nome", "") == "Rodela de Sola" else 4.0 if c.secundaria == "escudo" else 1.0
		for parte: String in ficha.armadura:
			p += Tabelas.PESO_CONJUNTO[ficha.armadura[parte].categoria] * Ficha.PARTES[parte]
	return p

static func PESO_DA_FAMILIA(f: String) -> float:
	return Tabelas.PESO_ARMA[Armas.FAMILIAS[f].maos]

## 0 esquiva longa, 1 normal, 2 curta, 3 nao corre nem esquiva
func faixa_de_carga() -> int:
	var k := peso() / ficha.carga_max()
	return 0 if k <= 0.5 else 1 if k <= 0.8 else 2 if k <= 1.0 else 3

# ---------------------------------------------------------------- vestir
## Veste a peca guardada e devolve para a mochila o que estava no lugar.
func vestir(i: int, conjunto := 0) -> void:
	var q: Dictionary = pecas[i]
	match Tabelas.grupo(q.nome):
		"armas":
			pecas.remove_at(i)
			while ficha.armas.size() <= conjunto:
				ficha.armas.append({mao = {}})
			var velha: Dictionary = ficha.armas[conjunto].get("mao", {})
			if velha.get("nome", ""):
				por_peca(velha.nome, "", velha.get("melhoria", 0), velha.get("feita", false))
			var a := Tabelas.arma(q.nome, q.melhoria)
			a.feita = q.feita
			ficha.armas[conjunto].mao = a
			if Armas.FAMILIAS[a.familia].maos == 2 and a.familia != "lanca":
				_soltar_secundaria(conjunto)
		"focos":
			pecas.remove_at(i)
			_soltar_secundaria(conjunto)
			ficha.armas[conjunto].secundaria = Tabelas.peca(q.nome).tipo
			ficha.armas[conjunto].secundaria_nome = q.nome
		"armaduras":
			pecas.remove_at(i)
			var antes: Dictionary = ficha.armadura.get(q.parte, {})
			if antes.get("nome", ""):
				por_peca(antes.nome, q.parte, antes.get("melhoria", 0), antes.get("feita", false))
			var n := Tabelas.parte_de_armadura(q.nome, q.melhoria)
			n.feita = q.feita
			ficha.armadura[q.parte] = n
		"acessorios":
			pecas.remove_at(i)
			var e: String = Tabelas.peca(q.nome).espaco
			if ficha.acessorios.get(e, ""):
				por_peca(ficha.acessorios[e])
			ficha.acessorios[e] = q.nome
			rapidos.resize(5 if ficha.usa("Leitoa de Latão") else 4)
			for i2 in rapidos.size():
				if rapidos[i2] == null:
					rapidos[i2] = ""
	mudou.emit()

func _soltar_secundaria(conjunto: int) -> void:
	var c: Dictionary = ficha.armas[conjunto]
	if c.get("secundaria_nome", ""):
		por_peca(c.secundaria_nome)
	c.erase("secundaria")
	c.erase("secundaria_nome")

# ---------------------------------------------------------------- fabricar e melhorar
func falta_para(r: Dictionary) -> Dictionary:
	var f := {}
	for m: String in r.materiais:
		if quantos(m) < r.materiais[m]:
			f[m] = r.materiais[m] - quantos(m)
	return f

func pode_fazer(r: Dictionary) -> bool:
	return receitas.has(r.nome) and falta_para(r).is_empty() and ficha.vintens >= r.vintens and (Tabelas.item(r.nome).get("tipo", "") != "oleo" or _frascos() < oleos_max)

func fazer(r: Dictionary) -> bool:
	if not pode_fazer(r):
		return false
	for m: String in r.materiais:
		tirar(m, r.materiais[m])
	ficha.vintens -= int(r.vintens)
	fabricou.emit(r.nome)
	if r.equipamento:
		if Tabelas.grupo(r.nome) == "armaduras":
			for p: String in Ficha.PARTES:
				por_peca(r.nome, p, 0, true)
		else:
			por_peca(r.nome, "", 0, true)
	else:
		por(r.nome, int(r.rende) * (3 if ficha.classe == "raizeiro" and Tabelas.item(r.nome).tipo == "preparo" else 1), true)
	return true

## O que pede o proximo grau de uma arma ou parte de armadura. Vazio se ja esta no +5.
static func custo_da_melhoria(peca: Dictionary) -> Dictionary:
	var g := int(peca.get("melhoria", 0))
	if g >= 5 or not peca.get("nome", ""):
		return {}
	var d := Tabelas.peca(peca.nome)
	var m: Dictionary = MELHORIA[d.faixa]
	var na_selaria: bool = d.has("categoria") and d.categoria != "pesada"
	var pede := {m.minerio[g]: g + 1}
	if g < 4:
		pede[m.selaria if na_selaria else m.forja] = [1, 1, 2, 2][g]
	else:
		pede[m.ultimo[0]] = 1
	return {materiais = pede, vintens = m.vintens[g], estacao = "Selaria" if na_selaria else "Forja"}

func melhorar(peca: Dictionary) -> bool:
	var c := custo_da_melhoria(peca)
	if c.is_empty() or ficha.vintens < c.vintens:
		return false
	var pede: Dictionary = c.materiais
	if int(peca.melhoria) == 4:            # no ultimo grau serve qualquer dos materiais de elite da faixa
		for alt: String in MELHORIA[Tabelas.peca(peca.nome).faixa].ultimo:
			if quantos(alt) > 0:
				var min_nome: String = MELHORIA[Tabelas.peca(peca.nome).faixa].minerio[4]
				pede = {min_nome: 5, alt: 1}
				break
	if not falta_para({materiais = pede}).is_empty():
		return false
	for m: String in pede:
		tirar(m, pede[m])
	ficha.vintens -= c.vintens
	peca.melhoria = int(peca.get("melhoria", 0)) + 1
	mudou.emit()
	return true

# ---------------------------------------------------------------- comprar e vender
static func custo_dos_materiais(nome: String) -> float:
	var r := Tabelas.receita(nome)
	var s := 0.0
	for m: String in r.get("materiais", {}):
		s += Tabelas.preco(m) * r.materiais[m]
	return s / maxf(r.get("rende", 1), 1)

## Quanto a loja paga por uma unidade. O que o jogador fez vale 40% dos materiais.
static func valor_de_venda(nome: String, feita: bool) -> float:
	if Tabelas.item(nome).get("unico", false) or Tabelas.peca(nome).get("raridade", "") == "Relíquia":
		return 0.0
	return VENDA * (custo_dos_materiais(nome) if feita else Tabelas.preco(nome))

func vender(nome: String, q := 1) -> int:
	q = mini(q, quantos(nome))
	if q <= 0:
		return 0
	var dele: int = mini(q, feitos.get(nome, 0))       # vende primeiro o que ele mesmo fez
	var v := floori(valor_de_venda(nome, true) * dele + valor_de_venda(nome, false) * (q - dele))
	if v <= 0 and valor_de_venda(nome, false) <= 0.0:
		return 0
	tirar(nome, q)
	ficha.vintens += v
	return v

func vender_peca(i: int) -> int:
	var v := floori(valor_de_venda(pecas[i].nome, pecas[i].feita))
	if v <= 0:
		return 0
	pecas.remove_at(i)
	ficha.vintens += v
	mudou.emit()
	return v

## Preco na loja, com o desconto de vilas habitadas e o acrescimo do mascate.
static func preco_na_loja(nome: String, habitadas := 0, mascate := false) -> int:
	return maxi(1, ceili(Tabelas.preco(nome) * (1.5 if mascate else 1.0) * (1.0 - minf(0.02 * habitadas, 0.10))))

func comprar(nome: String, custo: int, parte := "") -> bool:
	if ficha.vintens < custo:
		return false
	if Tabelas.grupo(nome):
		por_peca(nome, parte)
	elif por(nome) == 0:
		return false
	ficha.vintens -= custo
	return true

# ---------------------------------------------------------------- guardar
func salvar() -> Dictionary:
	return {itens = itens, feitos = feitos, pecas = pecas, receitas = receitas.keys(), rapidos = rapidos, flechas_max = flechas_max}

static func abrir(d: Dictionary, f: Ficha) -> Mochila:
	var m := Mochila.new(f)
	for n: String in d.itens:
		m.itens[n] = int(d.itens[n])
	for n: String in d.feitos:
		m.feitos[n] = int(d.feitos[n])
	for p: Dictionary in d.pecas:
		p.melhoria = int(p.melhoria)
		m.pecas.append(p)
	for r: String in d.receitas:
		m.receitas[r] = true
	m.rapidos = d.rapidos
	m.flechas_max = int(d.get("flechas_max", m.flechas_max))
	return m
