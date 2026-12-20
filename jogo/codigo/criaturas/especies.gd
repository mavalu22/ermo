class_name Especies
extends RefCounted
## O que cada criatura e e como bate (design/5-criaturas.md). Vida e dano saem das formulas do documento.

const FAIXAS := {comum = {vida = 1.0, golpe = 1.0, postura = 40}, forte = {vida = 2.5, golpe = 1.6, postura = 80}, elite = {vida = 6.0, golpe = 2.2, postura = 140}, chefe = {vida = 16.0, golpe = 2.4, postura = 250}, grande = {vida = 32.0, golpe = 2.8, postura = 400}}

## golpes: gesto, distancia em que comeca, alcance, arco em graus, forte ou rapido, tipo, se e agarrao, quanto avanca, espera ate repetir
const LISTA := {
	"sem_nome": {nome = "Sem-Nome", faixa = "comum", natureza = "esquecido", modelo = "sem_nome", cores = ["#8f8d88", "#6d6b66"], passo = 1.35, corrida = 2.1, raio = 0.35,
		fraco = ["luz", "fogo"], resiste = ["breu", "frio"], guarda = "nada", arma = "",
		golpes = [
			{nome = "Mão Estendida", gesto = "mao_estendida", perto = 1.9, alcance = 2.1, arco = 70, forte = false, tipo = "impacto", avanco = 0.7, espera = 2.2},
			{nome = "Agarrar a Luz", gesto = "agarrar", perto = 1.6, alcance = 1.7, arco = 90, forte = true, tipo = "breu", agarrao = true, avanco = 0.9, espera = 7.0}],
		deixa = [["Trapo", 0.40], ["Cinza de Breu", 0.30], ["Osso", 0.10]]},
	"bandoleiro": {nome = "Bandoleiro", faixa = "comum", natureza = "gente", modelo = "bandoleiro", cores = ["#d9c08a", "#5a4632"], passo = 1.7, corrida = 4.4, raio = 0.35,
		fraco = [], resiste = [], guarda = "uma_mao", arma = "facao", bloqueia = 0.45,
		golpes = [
			{nome = "Talho Alto", gesto = "talho_alto", perto = 2.2, alcance = 2.2, arco = 80, forte = false, tipo = "corte", avanco = 0.9, espera = 1.6},
			{nome = "Rasteira", gesto = "rasteira", perto = 1.9, alcance = 2.0, arco = 150, forte = true, tipo = "impacto", avanco = 0.5, espera = 5.0}],
		deixa = [["Trapo", 0.35]], vintens = 2},
}

static func vida(faixa: String, nivel: int) -> float:
	return (40.0 + 18.0 * nivel) * FAIXAS[faixa].vida

## Dano do golpe forte. O rapido causa 60% dele.
static func golpe(faixa: String, nivel: int) -> float:
	return (14.0 + 2.5 * nivel) * FAIXAS[faixa].golpe
