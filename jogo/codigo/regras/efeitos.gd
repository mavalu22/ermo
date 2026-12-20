class_name Efeitos
extends RefCounted
## Estados que passam com o tempo (design/README.md, "Efeitos de estado"). Serve a jogador e criaturas.

signal comecou(nome: String)
signal acabou(nome: String)

## faixa da criatura: em chefe a duracao cai pela metade e a porcentagem da vida para um quarto
const DURACAO := {"Queimando": 5.0, "Envenenado": 12.0, "Gelado": 8.0, "Molhado": 20.0, "Ofuscado": 2.0, "Aberto": 3.0, "Preso": 3.0, "Assombrado": 10.0, "Guardado": 10.0, "Animado": 15.0, "Alimentado": 1200.0, "Descansado": 1200.0, "Sumindo": 10.0, "Dormindo": 10.0, "Manso": 6.0, "Caido": 1.1, "Calado": 8.0, "Devagar": 4.0}
const ABERTO := {"comum": 3.0, "forte": 3.0, "elite": 2.0, "chefe": 1.5, "jogador": 1.5}
const TETO_VENENO := {"comum": 1.0, "forte": 1.0, "elite": 0.02, "chefe": 0.004, "jogador": 1.0}

var faixa := "jogador"
var ativos := {}                            # nome -> {resta, valor}
var sangue := 0.0                           # 0 a 1; cheio, estoura
var _sangue_espera := 0.0

func tem(nome: String) -> bool:
	return ativos.has(nome)

func aplicar(nome: String, valor := 0.0, duracao := -1.0) -> void:
	if nome == "Queimando" and tem("Molhado"):
		return
	if nome == "Molhado":
		tirar("Queimando")
	var d: float = duracao if duracao > 0 else DURACAO[nome]
	if nome == "Aberto" and duracao <= 0:
		d = ABERTO[faixa]
	elif faixa == "chefe" and nome not in ["Aberto", "Molhado", "Caido"]:    # cair no chao nao e efeito de estado
		d *= 0.5
	var novo := not tem(nome)
	var antes: Dictionary = ativos.get(nome, {resta = 0.0, valor = 0.0})
	ativos[nome] = {resta = maxf(antes.resta, d), valor = maxf(antes.valor, valor)}
	if novo:
		comecou.emit(nome)

func tirar(nome: String) -> void:
	if ativos.erase(nome):
		acabou.emit(nome)

func limpar() -> void:
	for n: String in ativos.keys():
		tirar(n)
	sangue = 0.0

## Enche o sangramento. Devolve a fracao da vida maxima a tirar se estourar.
func sangrar(quanto: float) -> float:
	sangue += quanto
	_sangue_espera = 10.0
	if sangue < 1.0:
		return 0.0
	sangue = 0.0
	return 0.12 * (0.25 if faixa == "chefe" else 1.0)

## Passa o tempo e devolve o dano a tirar agora.
func passar(dt: float, vida_max: float) -> float:
	var dano := 0.0
	for n: String in ativos.keys():
		var e: Dictionary = ativos[n]
		var t := minf(dt, e.resta)
		if n == "Queimando":
			dano += e.valor * 0.20 * t
		elif n == "Envenenado":
			var taxa := 0.01 * (0.25 if faixa == "chefe" else 1.0) * maxf(e.valor, 1.0)
			dano += minf(taxa, TETO_VENENO[faixa]) * vida_max * t
		e.resta -= dt
		if e.resta <= 0.0:
			tirar(n)
	if _sangue_espera > 0.0:
		_sangue_espera -= dt
		if _sangue_espera <= 0.0:
			sangue = 0.0
	return dano

func velocidade() -> float:
	if tem("Preso") or tem("Aberto"):
		return 0.0
	return (0.75 if tem("Gelado") else 1.0) * (0.5 if tem("Devagar") else 1.0)

func dano_causado() -> float:
	return (0.15 if tem("Animado") else 0.0) - (0.20 if tem("Assombrado") else 0.0)

func dano_recebido(tipo: String) -> float:
	var m := 1.0
	if tem("Guardado"):
		m *= 0.70
	if tem("Molhado"):
		m *= {"fogo": 0.5, "frio": 1.5}.get(tipo, 1.0)
	return m
