class_name Tabelas
extends RefCounted
## As tabelas do documento de design, geradas por ferramentas/tabelas.py.

const FAIXAS := ["De Roça", "De Tropa", "De Ofício", "De Mestre", "De Ouro Frio"]
const PESO_ARMA := {1: 2.0, 2: 5.0}
const PESO_CONJUNTO := {"leve": 6.0, "media": 14.0, "pesada": 26.0}
static var _t: Dictionary

static func t() -> Dictionary:
	if _t.is_empty():
		_t = JSON.parse_string(FileAccess.get_file_as_string("res://dados/tabelas.json"))
		for r: Dictionary in _t.receitas:
			for m: String in r.materiais:
				r.materiais[m] = int(r.materiais[m])
	return _t

static func item(nome: String) -> Dictionary:
	return t().itens.get(nome, {})

## Onde mora uma peca de equipamento: armas, focos, armaduras, acessorios ou selas.
static func grupo(nome: String) -> String:
	for g: String in ["armas", "focos", "armaduras", "acessorios", "selas"]:
		if t()[g].has(nome):
			return g
	return ""

static func peca(nome: String) -> Dictionary:
	var g := grupo(nome)
	return t()[g][nome] if g else {}

## Uma arma pronta para a ficha.
static func arma(nome: String, melhoria := 0) -> Dictionary:
	var a: Dictionary = t().armas[nome]
	return {nome = nome, familia = a.familia, nivel = int(a.nivel), raridade = a.raridade, melhoria = melhoria}

static func parte_de_armadura(conjunto: String, melhoria := 0) -> Dictionary:
	var a: Dictionary = t().armaduras[conjunto]
	return {nome = conjunto, categoria = a.categoria, nivel = int(a.nivel), raridade = a.raridade, melhoria = melhoria}

## Preco de compra de qualquer coisa. Armadura e vendida por parte; o preco da tabela ja e o da parte.
static func preco(nome: String) -> float:
	var i := item(nome)
	if not i.is_empty():
		return i.preco
	var p := peca(nome)
	return p.preco if not p.is_empty() else 0.0

static func peso(nome: String, parte := "") -> float:
	var i := item(nome)
	if not i.is_empty():
		return i.peso
	var p := peca(nome)
	match grupo(nome):
		"armas":
			return PESO_ARMA[Armas.FAMILIAS[p.familia].maos]
		"focos":
			return (2.0 if nome == "Rodela de Sola" else 4.0) if p.tipo == "escudo" else 1.0
		"armaduras":
			return PESO_CONJUNTO[p.categoria] * Ficha.PARTES.get(parte, 0.25)
	return 0.1

static func receita(nome: String) -> Dictionary:
	for r: Dictionary in t().receitas:
		if r.nome == nome:
			return r
	return {}

static func receitas_da(estacao: String) -> Array:
	return t().receitas.filter(func(r: Dictionary) -> bool: return r.estacao == estacao)
