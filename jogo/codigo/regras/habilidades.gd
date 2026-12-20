class_name Habilidades
extends RefCounted
## O que cada classe aprende e o que cada acao custa (design/1-classes.md e design/2-magias.md).

## circulo maximo de cada escola, por classe
const CIRCULO := {
	"vaqueiro": {"candeia": 1, "tempera": 2, "raiz": 0, "toada": 2, "breu": 2},
	"mateiro": {"candeia": 1, "tempera": 0, "raiz": 2, "toada": 0, "breu": 4},
	"ferreiro": {"candeia": 2, "tempera": 4, "raiz": 0, "toada": 0, "breu": 2},
	"acendedor": {"candeia": 4, "tempera": 2, "raiz": 0, "toada": 2, "breu": 0},
	"raizeiro": {"candeia": 1, "tempera": 0, "raiz": 4, "toada": 2, "breu": 2},
	"cantador": {"candeia": 2, "tempera": 0, "raiz": 0, "toada": 4, "breu": 2},
}
const NIVEL_DO_CIRCULO := [0, 1, 8, 16, 26]
const ESCOLAS := {"candeia": "Candeia", "tempera": "Têmpera", "raiz": "Raiz", "toada": "Toada", "breu": "Breu"}
const ATRIBUTO := {"candeia": "chama", "tempera": "chama", "raiz": "tino", "toada": "tino", "breu": "tino"}
const GESTO := {"lançar": "lancar", "erguer a candeia": "erguer", "bater no chão": "bater_chao", "fincar no chão": "fincar", "gritar ou cantar": "gritar", "cantar ou gritar": "gritar", "beber": "beber"}
## recargas das magias que tem uma
const RECARGA := {"Clarão": 12.0, "Chá de Arnica": 20.0}

static func do_tronco(classe: String) -> Array:
	var h: Dictionary = Tabelas.t().habilidades
	var l := h.keys().filter(func(n: String) -> bool: return h[n].classe == classe and h[n].caminho == "" and h[n].v1)
	l.sort_custom(func(a: String, b: String) -> bool: return h[a].ordem < h[b].ordem)
	return l

static func aprender(f: Ficha, n: String) -> bool:
	var h: Dictionary = Tabelas.t().habilidades[n]
	if f.pontos_oficio <= 0 or grau(f, n) >= 3 or f.nivel < int(h.nivel) or h.classe != f.classe:
		return false
	f.pontos_oficio -= 1
	f.habilidades[n] = grau(f, n) + 1
	if h.ativa and grau(f, n) == 1 and f.acoes.find("") >= 0 and f.acoes.find("") < vagas(f):
		f.acoes[f.acoes.find("")] = n
	return true

static func grau(f: Ficha, n: String) -> int:
	return int(f.habilidades.get(n, 0))

## Valor de uma habilidade pelo grau: [grau 1, grau 2, grau 3]. Zero se nao tem.
static func valor(f: Ficha, n: String, v: Array) -> float:
	var g := grau(f, n)
	return float(v[g - 1]) if g > 0 else 0.0

static func vagas(f: Ficha) -> int:
	return 6 if f.nivel >= 30 else 5 if f.nivel >= 15 else 4

static func tecnicas(f: Ficha) -> Array:
	var t: Dictionary = Tabelas.t().tecnicas
	return t.keys().filter(func(n: String) -> bool: return t[n].v1 and f.grau_de_pratica(t[n].familia) >= int(t[n].pratica))

## Tudo o que cabe num espaco de acao.
static func conhecidas(f: Ficha) -> Array:
	var h: Dictionary = Tabelas.t().habilidades
	return f.magias + f.habilidades.keys().filter(func(n: String) -> bool: return h[n].ativa and grau(f, n) > 0) + tecnicas(f)

static func tipo(n: String) -> String:
	for t: String in ["magias", "habilidades", "tecnicas"]:
		if Tabelas.t()[t].has(n):
			return t
	return ""

static func info(n: String) -> Dictionary:
	var d: Dictionary = Tabelas.t()[tipo(n)][n]
	match tipo(n):
		"magias":
			return {custo = "%d de Brasa" % d.custo + (", %d por segundo" % d.por_segundo if d.por_segundo else ""), efeito = d.efeito, brasa = float(d.custo), folego = 0.0, oleo = float(d.oleo), recarga = RECARGA.get(n, 0.0), gesto = GESTO[d.gesto], familia = ""}
		"habilidades":
			return {custo = d.custo, efeito = d.efeito, brasa = float(d.brasa), folego = float(d.folego), oleo = float(d.oleo), recarga = float(d.recarga), gesto = GESTO.get(d.gesto, ""), familia = ""}
	return {custo = "%d de fôlego, com %s" % [d.folego, Armas.FAMILIAS[d.familia].nome], efeito = d.efeito, brasa = 0.0, folego = float(d.folego), oleo = 3.0 if n == "Fincar" else 0.0, recarga = 0.0, gesto = "", familia = d.familia}

## Vazio se pode aprender; senao, o motivo.
static func pode_aprender_magia(f: Ficha, n: String) -> String:
	var m: Dictionary = Tabelas.t().magias[n]
	if int(CIRCULO[f.classe][m.escola]) < int(m.circulo):
		return "sua classe não usa " + ESCOLAS[m.escola]
	if f.nivel < NIVEL_DO_CIRCULO[int(m.circulo)]:
		return "pede nível %d" % NIVEL_DO_CIRCULO[int(m.circulo)]
	return ""

## Poder de uma magia: foco certo, candeia em punho, ou 60% da arma em uso.
static func poder(f: Ficha, escola: String, em_punho: bool) -> float:
	var a := f.arma()
	var p: float = (10.0 + 2.0 * a.nivel) * Armas.RARIDADES[a.get("raridade", "Simples")] * (1.0 + 0.03 * a.get("melhoria", 0))
	if escola == "candeia" and a.familia == "vara" or escola == "tempera":
		pass
	elif escola == "candeia" and em_punho:
		p = 10.0 + 2.0 * f.nivel
	elif {"raiz": "cuia", "toada": "viola", "breu": "abafador"}.get(escola, "-") != f.secundaria():
		p *= 0.60
	return p * (1.0 + 0.03 * f.atributos[ATRIBUTO[escola]])

## Referencia de 100% das habilidades cujo gesto nao e golpe da arma.
static func poder_da_classe(f: Ficha) -> float:
	var a := f.arma()
	var m := 0.0
	for k: String in Ficha.CLASSES[f.classe].atributos:
		m = maxf(m, f.atributos[k])
	return (10.0 + 2.0 * a.nivel) * Armas.RARIDADES[a.get("raridade", "Simples")] * (1.0 + 0.03 * a.get("melhoria", 0)) * (1.0 + 0.03 * m)
