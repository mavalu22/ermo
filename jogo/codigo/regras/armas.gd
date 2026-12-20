class_name Armas
extends RefCounted
## Familias de arma, faixas, raridades e a conta de dano (design/README.md, secoes 4 e 7).

## mult: dano em relacao ao facao | postura: golpe leve e pesado | corte: gestos do golpe leve, do pesado e a guarda
const FAMILIAS := {
	"faca": {nome = "Faca", maos = 1, tipo = "perfuracao", alcance = 1.2, ritmo = 2.4, mult = 0.6, folego = 7, pesado = 25, postura = [5, 12], atributos = ["destreza"], leves = ["corte1", "corte2"], forte = "corte3", guarda = "uma_mao", critico = 0.10},
	"facao": {nome = "Facão", maos = 1, tipo = "corte", alcance = 1.8, ritmo = 1.5, mult = 1.0, folego = 12, pesado = 25, postura = [10, 22], atributos = ["forca", "destreza"], leves = ["corte1", "corte2", "corte3"], forte = "pesado", guarda = "uma_mao", critico = 0.0},
	"porrete": {nome = "Porrete", maos = 1, tipo = "impacto", alcance = 1.6, ritmo = 1.3, mult = 1.1, folego = 13, pesado = 25, postura = [16, 32], atributos = ["forca"], leves = ["corte1", "corte2", "corte3"], forte = "pesado", guarda = "uma_mao", critico = 0.0},
	"machado": {nome = "Machado", maos = 2, tipo = "corte", alcance = 2.2, ritmo = 0.9, mult = 1.7, folego = 20, pesado = 35, postura = [22, 45], atributos = ["forca"], leves = ["corte1", "corte3"], forte = "pesado", guarda = "vara", critico = 0.0},
	"malho": {nome = "Malho", maos = 2, tipo = "impacto", alcance = 2.2, ritmo = 0.65, mult = 2.2, folego = 26, pesado = 35, postura = [35, 70], atributos = ["forca"], leves = ["corte1", "corte3"], forte = "pesado", guarda = "vara", critico = 0.0},
	"lanca": {nome = "Lança", maos = 2, tipo = "perfuracao", alcance = 3.0, ritmo = 1.2, mult = 1.2, folego = 14, pesado = 25, postura = [12, 26], atributos = ["forca", "destreza"], leves = ["estocada1", "estocada2"], forte = "estocada_pesada", guarda = "lanca", critico = 0.0},
	"vara": {nome = "Vara", maos = 2, tipo = "impacto", alcance = 2.6, ritmo = 1.4, mult = 0.9, folego = 11, pesado = 25, postura = [14, 28], atributos = ["chama", "tino"], leves = ["estocada2", "estocada1"], forte = "pesado", guarda = "vara", critico = 0.0},
	"arco": {nome = "Arco", maos = 2, tipo = "perfuracao", alcance = 40.0, ritmo = 0.8, mult = 1.3, folego = 10, pesado = 25, postura = [8, 20], atributos = ["destreza"], leves = ["soltar_arco"], forte = "soltar_arco", guarda = "arco", critico = 0.0},
	"bacamarte": {nome = "Bacamarte", maos = 2, tipo = "perfuracao", alcance = 12.0, ritmo = 0.25, mult = 3.5, folego = 10, pesado = 25, postura = [45, 45], atributos = ["destreza"], leves = ["soltar_arco"], forte = "soltar_arco", guarda = "arco", critico = 0.0},
}
const RARIDADES := {"Simples": 1.0, "Boa": 1.05, "Fina": 1.10, "De Lei": 1.15, "Relíquia": 1.20}
const GOLPE := {leve = 1.0, pesado = 1.8, carregado = 2.5}
const BRASA := {leve = 2.0, pesado = 5.0, carregado = 5.0}

## Dano base de um item, antes de atributo e tipo de golpe.
static func base(arma: Dictionary) -> float:
	return (10.0 + 2.0 * arma.nivel) * FAMILIAS[arma.familia].mult * RARIDADES[arma.get("raridade", "Simples")] * (1.0 + 0.03 * arma.get("melhoria", 0))

static func atributo(arma: Dictionary, atributos: Dictionary) -> float:
	var maior := 0.0
	for a: String in FAMILIAS[arma.familia].atributos:
		maior = maxf(maior, atributos[a])
	return maior

static func dano(arma: Dictionary, atributos: Dictionary, golpe: float, somados := 0.0) -> float:
	return base(arma) * (1.0 + 0.03 * atributo(arma, atributos)) * golpe * (1.0 + somados)

## Um golpe so nunca tira mais do que 3 vezes a postura do golpe pesado da arma.
static func postura(familia: String, golpe: String, mult := 1.0) -> float:
	var p: Array = FAMILIAS[familia].postura
	return minf((p[0] if golpe == "leve" else p[1]) * mult, p[1] * 3.0)

## Quanto o gesto precisa acelerar para a familia bater no ritmo da tabela.
static func ritmo_do_gesto(familia: String, gesto: String) -> float:
	return Pose.GESTOS[gesto][0] * FAMILIAS[familia].ritmo * Jogador.CANCELA
