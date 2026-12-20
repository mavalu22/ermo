extends SceneTree
## Confere as contas do jogo contra as tabelas do documento de design. Nenhum desenho, roda sem janela.

var falhas := 0
var feitos := 0

func certo(nome: String, deu: Variant, espera: Variant, folga := 0.51) -> void:
	feitos += 1
	var ok: bool = absf(float(deu) - float(espera)) <= folga if typeof(espera) in [TYPE_INT, TYPE_FLOAT] else deu == espera
	if not ok:
		falhas += 1
		print("FALHA %s: deu %s, o documento diz %s" % [nome, deu, espera])

func _initialize() -> void:
	_tabela_do_jogador()
	_golpes_para_vencer()
	_familias()
	_efeitos()
	_nivel_e_guardar()
	print("regras: %d contas, %d falhas" % [feitos, falhas])
	if falhas == 0:
		print("PRONTO")
	quit(0 if falhas == 0 else 1)

## nivel, atributo da arma, vigor, vida, defesa, dano de um golpe leve (README, "Tabela de referencia por nivel")
const REFERENCIA := [[1, 7, 5, 115, 16, 17], [6, 12, 7, 160, 26, 36], [10, 16, 9, 200, 34, 53], [14, 20, 11, 240, 42, 73], [19, 25, 14, 295, 52, 101], [24, 30, 16, 340, 62, 132], [30, 30, 19, 400, 74, 160], [35, 30, 22, 455, 84, 182], [40, 30, 24, 500, 94, 205]]

func _do_nivel(l: Array) -> Ficha:
	var f := Ficha.new()
	f.nivel = l[0]
	f.atributos.forca = l[1]
	f.atributos.vigor = l[2]
	f.armas.assign([{mao = {familia = "facao", nivel = l[0], raridade = "Fina", melhoria = 3}}])
	for p: String in Ficha.PARTES:
		f.armadura[p] = {categoria = "media", nivel = l[0]}
	return f

func _tabela_do_jogador() -> void:
	for l: Array in REFERENCIA:
		var f := _do_nivel(l)
		certo("vida no nivel %d" % l[0], f.vida_max(), l[3])
		certo("defesa no nivel %d" % l[0], f.defesa(), l[4])
		certo("dano no nivel %d" % l[0], f.dano(1.0), l[5], 0.6)      # o documento arredonda 1,10 x 1,09 = 1,199 para 1,2
	var f := Ficha.nova("vaqueiro")
	certo("vigor do vaqueiro", f.atributos.vigor, 7, 0)
	certo("folego inicial", f.folego_max(), 80, 0)
	certo("brasa do acendedor", Ficha.nova("acendedor").brasa_max(), 85, 0)
	certo("reservatorio do acendedor", Ficha.nova("acendedor").reservatorio(), 150, 0)

func _golpes_para_vencer() -> void:
	for l: Array in REFERENCIA:
		var n: int = l[0]
		var f := _do_nivel(l)
		for par in [["comum", 4 if n > 1 else 3], ["chefe", {1: 53, 6: 66, 10: 66, 14: 64, 19: 61, 24: 57, 30: 58, 35: 59, 40: 59}[n]], ["grande", {1: 107, 6: 132, 10: 132, 14: 128, 19: 121, 24: 114, 30: 116, 35: 118, 40: 119}[n]]]:
			certo("golpes para vencer %s no nivel %d" % [par[0], n], Especies.vida(par[0], n) / f.dano(1.0), par[1], 1.0)
	certo("vida de um comum nivel 1", Especies.vida("comum", 1), 58, 0)
	certo("golpe forte de um comum nivel 1", Especies.golpe("comum", 1), 16.5)
	certo("vida da Mula", Especies.vida("grande", 6), 4736, 0)
	certo("golpe forte da Mula", Especies.golpe("grande", 6), 81)
	certo("vida da Porca", Especies.vida("chefe", 4), 1792, 0)

func _familias() -> void:
	for nome: String in ["faca", "facao", "porrete", "machado", "malho", "lanca"]:
		var f: Dictionary = Armas.FAMILIAS[nome]
		certo("dano por segundo de " + nome, f.ritmo * f.mult, 1.48, 0.06)
		certo("folego de " + nome, f.folego, 12.0 * f.mult, 0.9)
	certo("teto de postura do malho", Armas.postura("malho", "pesado", 8.0), 210, 0)
	for nome: String in Armas.FAMILIAS:
		for g: String in Armas.FAMILIAS[nome].leves + [Armas.FAMILIAS[nome].forte]:
			certo("gesto %s existe" % g, Pose.GESTOS.has(g), true)
		certo("guarda de %s existe" % nome, Pose.GUARDAS.has(Armas.FAMILIAS[nome].guarda), true)

func _efeitos() -> void:
	var e := Efeitos.new()
	e.faixa = "comum"
	e.aplicar("Queimando", 100.0)
	certo("queimar tira 20% por segundo em 5 s", _somar(e, 100.0), 100.0, 0.6)
	e.aplicar("Envenenado")
	certo("veneno tira 12% em 12 s", _somar(e, 1000.0), 120.0, 1.0)
	var c := Efeitos.new()
	c.faixa = "chefe"
	c.aplicar("Envenenado", 9.0)
	certo("veneno em chefe nao passa de 0,4% por segundo", _somar(c, 10000.0), 10000 * 0.004 * 6, 4.0)
	var estouros := 0
	for i in 8:
		estouros += int(e.sangrar(0.125) > 0)
	certo("oito golpes de facao enchem o sangramento", estouros, 1, 0)
	e.aplicar("Molhado")
	e.aplicar("Queimando", 50.0)
	certo("molhado nao queima", e.tem("Queimando"), false)

func _somar(e: Efeitos, vida: float) -> float:
	var s := 0.0
	for i in 1500:
		s += e.passar(0.01, vida)
	return s

func _nivel_e_guardar() -> void:
	var f := Ficha.nova("mateiro", true)
	var soma := 0
	for n in range(1, 40):
		soma += Ficha.custo_do_nivel(n)
	certo("experiencia do 1 ao 40", soma, 312000, 0)
	f.ganhar_xp(6000)
	certo("6.000 de experiencia levam ao nivel", f.nivel, 6, 0)
	certo("pontos de atributo", f.pontos_atributo, 10, 0)
	certo("por ponto", f.por_ponto("vigor"), true)
	f.armas.assign([{mao = {familia = "arco", nivel = 1}}])
	var g := Ficha.abrir(JSON.parse_string(JSON.stringify(f.salvar())))
	certo("guardar e abrir: nivel", g.nivel, 6, 0)
	certo("guardar e abrir: vida", g.vida_max(), f.vida_max(), 0)
	certo("guardar e abrir: arma", g.arma().familia, "arco")
	certo("guardar e abrir: classe", g.nome_da_classe(), "Mateira")
	certo("criatura 5 niveis abaixo", Ficha.xp_de_criatura("forte", 2, 7), 6, 0)
