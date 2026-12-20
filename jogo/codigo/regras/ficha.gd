class_name Ficha
extends RefCounted
## Tudo o que o personagem e: atributos, nivel, recursos e o que veste. So contas, nenhum desenho.

signal subiu_de_nivel(nivel: int)

const CLASSES := {
	"vaqueiro": {nome = ["Vaqueiro", "Vaqueira"], atributos = ["vigor", "forca"], familias = ["lanca", "facao", "porrete"], armaduras = ["media", "leve"]},
	"mateiro": {nome = ["Mateiro", "Mateira"], atributos = ["destreza", "fibra"], familias = ["arco", "faca", "facao", "lanca"], armaduras = ["leve", "media"]},
	"ferreiro": {nome = ["Ferreiro", "Ferreira"], atributos = ["forca", "fibra"], familias = ["malho", "machado", "porrete", "bacamarte"], armaduras = ["pesada", "media"]},
	"acendedor": {nome = ["Acendedor", "Acendedora"], atributos = ["chama", "tino"], familias = ["vara", "faca"], armaduras = ["leve"]},
	"raizeiro": {nome = ["Raizeiro", "Raizeira"], atributos = ["tino", "vigor"], familias = ["machado", "vara", "faca"], armaduras = ["leve", "media"]},
	"cantador": {nome = ["Cantador", "Cantadora"], atributos = ["tino", "destreza"], familias = ["faca", "facao", "bacamarte"], armaduras = ["leve"]},
}
const ARMADURAS := {"leve": [8, 1], "media": [14, 2], "pesada": [20, 3]}
const PARTES := {"tronco": 0.40, "pes": 0.25, "cabeca": 0.20, "maos": 0.15}
const PRATICA := [100, 300, 700, 1300, 2000]
const NIVEL_MAX := 40
const TETO_ATRIBUTO := 30

var classe := "vaqueiro"
var feminino := false
var pele := 0
var candeeira := false                      # como o povo chama: Candeeiro ou Candeeira
var nome := "Candeeiro"
var nivel := 1
var xp := 0
var atributos := {"forca": 5, "destreza": 5, "vigor": 5, "fibra": 5, "tino": 5, "chama": 5}
var pontos_atributo := 0
var pontos_oficio := 0
var pratica := {}                           # familia -> golpes contados
var armas: Array[Dictionary] = []           # ate dois conjuntos: {mao, secundaria}
var conjunto := 0
var armadura := {}                          # parte -> {categoria, nivel, raridade, melhoria}
var acessorios := {}                       # cordao, anel, fivela -> nome
var comida := {}                           # {nome, resta}: um prato por vez
var comida2 := {}                          # o segundo prato, de quem guarda o Cheiro de Café Coado
var ponta_acesa := false                   # Sete Leguas
var dedal := false                         # o proximo golpe nao fere
var segurou_na_sela := false
var sumindo := false                       # a barra de Esquecimento encheu
var descansado := 0.0                      # segundos com 10% a mais de experiencia
var unto := {}                             # {efeito, resta}: passado na arma
var resiste_por := {}                      # {valores, resta}: resistencia de um preparo
var fumaca := 0.0                          # medidas de oleo de sebo que ainda faltam queimar
var magias := ["Clarão", "Lâmina Acesa", "Revelar"]
var habilidades := {}                      # nome -> grau
var acoes := ["Clarão", "Lâmina Acesa", "", "", "", ""]
var lembrancas := []
var melhorias := {"reservatorio": 0, "alcance": 0, "goles": 0, "clarao": 0}
var fagulhas := 0
var vintens := 30

var vida := 0.0
var folego := 0.0
var brasa := 0.0
var oleo := 100.0
var esquecimento := 0.0
var goles := 3

static func nova(c: String, fem := false) -> Ficha:
	var f := Ficha.new()
	f.classe = c
	f.feminino = fem
	for a: String in CLASSES[c].atributos:
		f.atributos[a] += 2
	if c == "acendedor":
		f.magias.append("Tição")
		f.acoes = ["Clarão", "Tição", "", "", "", ""]
	elif c == "mateiro":
		f.acoes = ["Clarão", "Revelar", "", "", "", ""]
	f.encher()
	return f

func nome_da_classe() -> String:
	return CLASSES[classe].nome[int(feminino)]

# ---------------------------------------------------------------- recursos
func vida_max() -> float:
	return (60.0 + 10.0 * atributos.vigor + 5.0 * nivel + comeu("vida")) * (0.75 if sumindo else 1.0)

func folego_max() -> float:
	return 60.0 + 4.0 * atributos.fibra

func brasa_max() -> float:
	return 50.0 + 2.5 * (atributos.chama + atributos.tino)

func reservatorio() -> float:
	return (100.0 + 25.0 * melhorias.reservatorio) * (1.5 if classe == "acendedor" else 1.0)

func goles_max() -> int:
	return 3 + int(melhorias.goles)

## Alcance da candeia na cintura, em metros, antes do grau do Breu.
func alcance_da_luz() -> float:
	return 12.0 + 2.0 * melhorias.alcance + 0.1 * (atributos.chama - 5) - (2.0 if fumaca > 0.0 else 0.0)

func carga_max() -> float:
	return 40.0 + 3.0 * atributos.forca + comeu("carga") + (6.0 if usa("Fivela de Arreio") else 0.0)

func usa(acessorio: String) -> bool:
	return acessorio in acessorios.values()

## O que a comida da vez acrescenta a um valor.
func comeu(o_que: String) -> float:
	return Consumo.COMIDA.get(comida.get("nome", ""), {}).get(o_que, 0.0) + Consumo.COMIDA.get(comida2.get("nome", ""), {}).get(o_que, 0.0)

## Quantas partes do mesmo conjunto de armadura esta vestindo.
func pecas_do(conjunto_de: String) -> int:
	return armadura.values().filter(func(p: Dictionary) -> bool: return p.get("nome", "") == conjunto_de).size()

## Veste alguma categoria em que a classe nao e proficiente?
func armadura_estranha() -> bool:
	return armadura.values().any(func(p: Dictionary) -> bool: return p.categoria not in CLASSES[classe].armaduras)

## Resistencia a um tipo de dano, de 0 a 0,75.
func resistencia(tipo: String) -> float:
	var r: float = Consumo.COMIDA.get(comida.get("nome", ""), {}).get("resiste", {}).get(tipo, 0.0) + Consumo.COMIDA.get(comida2.get("nome", ""), {}).get("resiste", {}).get(tipo, 0.0)
	r += resiste_por.get("valores", {}).get(tipo, 0.0)
	return minf(r, 0.75)

## Passa o tempo do que foi comido, passado ou bebido.
func passar(dt: float) -> void:
	descansado = maxf(0.0, descansado - dt)
	for c: String in ["comida", "comida2", "unto", "resiste_por"]:
		var d: Dictionary = get(c)
		if not d.is_empty():
			d.resta -= dt
			if d.resta <= 0.0:
				d.clear()
	vida = minf(vida, vida_max())

func encher() -> void:
	vida = vida_max()
	folego = folego_max()
	brasa = brasa_max()
	goles = goles_max()

# ---------------------------------------------------------------- nivel
static func custo_do_nivel(n: int) -> int:
	return 400 * n

## Ganha experiencia e sobe quantos niveis couberem.
func ganhar_xp(q: int) -> void:
	if nivel >= NIVEL_MAX:
		return
	xp += roundi(q * (1.1 if descansado > 0.0 else 1.0)) if not sumindo else 0
	while nivel < NIVEL_MAX and xp >= custo_do_nivel(nivel):
		xp -= custo_do_nivel(nivel)
		nivel += 1
		pontos_atributo += 2
		pontos_oficio += 1
		subiu_de_nivel.emit(nivel)

func por_ponto(a: String) -> bool:
	if pontos_atributo <= 0 or atributos[a] >= TETO_ATRIBUTO:
		return false
	var antes := vida_max()
	atributos[a] += 1
	pontos_atributo -= 1
	vida += vida_max() - antes
	return true

static func xp_de_criatura(faixa: String, n: int, do_jogador: int) -> int:
	var v: float = {"comum": 2, "forte": 6, "elite": 16, "chefe": 80, "grande": 200}[faixa] * n
	if faixa in ["chefe", "grande"]:
		return roundi(v)
	var acima := do_jogador - n
	return maxi(1, roundi(v * (0.1 if acima >= 10 else 0.5 if acima >= 5 else 1.0)))

# ---------------------------------------------------------------- ataque e defesa
func arma() -> Dictionary:
	return armas[conjunto].mao if conjunto < armas.size() else {familia = "facao", nivel = 1}

func secundaria() -> String:
	return armas[conjunto].get("secundaria", "") if conjunto < armas.size() else ""

func grau_de_pratica(familia: String) -> int:
	var g := 0
	for p: int in PRATICA:
		g += int(pratica.get(familia, 0) >= p)
	return g if familia in CLASSES[classe].familias else mini(g, 2)

func contar_golpe(familia: String) -> void:
	pratica[familia] = pratica.get(familia, 0) + (2 if familia in CLASSES[classe].familias else 1)

func dano(golpe: float, somados := 0.0) -> float:
	var a := arma()
	return Armas.dano(a, atributos, golpe, somados + 0.02 * grau_de_pratica(a.familia))

func chance_critica() -> float:
	return minf(0.05 + 0.005 * atributos.destreza + Armas.FAMILIAS[arma().familia].critico, 0.40)

func defesa() -> float:
	var d := 0.0
	for p: String in armadura:
		var i: Dictionary = armadura[p]
		var c: Array = ARMADURAS[i.categoria]
		d += (c[0] + c[1] * i.nivel) * PARTES[p] * Armas.RARIDADES[i.get("raridade", "Simples")] * (1.0 + 0.03 * i.get("melhoria", 0))
	return d

func estabilidade() -> float:
	var base := {"escudo": 0.60}.get(secundaria(), 0.30) as float
	return minf(base + 0.01 * atributos.fibra, 0.90)

static func reduzir(dano_bruto: float, def: float) -> float:
	return dano_bruto * 100.0 / (100.0 + def)

# ---------------------------------------------------------------- guardar
func salvar() -> Dictionary:
	var d := {}
	for c: String in ["classe", "feminino", "nome", "nivel", "xp", "atributos", "pontos_atributo", "pontos_oficio", "pratica", "armas", "conjunto", "armadura", "melhorias", "fagulhas", "vintens", "acessorios", "comida", "unto", "resiste_por", "fumaca", "comida2", "pele", "candeeira", "sumindo", "descansado", "magias", "habilidades", "acoes", "lembrancas", "vida", "folego", "brasa", "oleo", "esquecimento", "goles"]:
		d[c] = get(c)
	return d

static func abrir(d: Dictionary) -> Ficha:
	var f := Ficha.new()
	for c: String in d:
		if c == "armas":
			f.armas.assign(d.armas)
			for a in f.armas:
				if a.get("mao", {}).has("nivel"):
					a.mao.nivel = int(a.mao.nivel)
					a.mao.melhoria = int(a.mao.get("melhoria", 0))
		elif f.get(c) is int:
			f.set(c, int(d[c]))
		else:
			f.set(c, d[c])
	return f
