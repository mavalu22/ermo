class_name Especies
extends RefCounted
## O que cada criatura e e como bate (design/5-criaturas.md). Vida e dano saem das formulas do documento.

const FAIXAS := {comum = {vida = 1.0, golpe = 1.0, postura = 40}, forte = {vida = 2.5, golpe = 1.6, postura = 80}, elite = {vida = 6.0, golpe = 2.2, postura = 140}, chefe = {vida = 16.0, golpe = 2.4, postura = 250}, grande = {vida = 32.0, golpe = 2.8, postura = 400}}
static var vida_mult := 1.0                 ## muda com a dificuldade

## golpes: gesto, distancia em que comeca, alcance, arco em graus, forte ou rapido, tipo, agarrao, quanto avanca, espera ate repetir.
## `investe` e `vel`: depois do gesto, corre essa distancia em linha. `minimo`: mais perto que isso, nao usa.
## O alcance conta a partir da beirada do corpo. `so_efeito`: nao tira vida, so deixa o efeito.
const LISTA := {
	"sem_nome": {nome = "Sem-Nome", faixa = "comum", natureza = "esquecido", modelo = "sem_nome", cores = ["#8f8d88", "#6d6b66"], passo = 1.35, corrida = 2.1, raio = 0.35,
		fraco = ["luz", "fogo"], resiste = ["breu", "frio"], guarda = "nada", arma = "",
		golpes = [
			{nome = "Mão Estendida", gesto = "mao_estendida", perto = 1.9, alcance = 1.75, arco = 70, forte = false, tipo = "impacto", avanco = 0.7, espera = 2.2},
			{nome = "Agarrar a Luz", gesto = "agarrar", perto = 1.6, alcance = 1.35, arco = 90, forte = true, tipo = "breu", agarrao = true, avanco = 0.9, espera = 7.0}]},
	"bandoleiro": {nome = "Bandoleiro", faixa = "comum", natureza = "gente", modelo = "bandoleiro", cores = ["#d9c08a", "#5a4632"], passo = 1.7, corrida = 4.4, raio = 0.35, jeito = "bandoleiro",
		fraco = [], resiste = [], guarda = "uma_mao", arma = "facao",
		golpes = [
			{nome = "Talho Alto", gesto = "talho_alto", perto = 2.2, alcance = 1.85, arco = 80, forte = false, tipo = "corte", avanco = 0.9, espera = 1.6},
			{nome = "Rasteira", gesto = "rasteira", perto = 1.9, alcance = 1.65, arco = 150, forte = true, tipo = "impacto", avanco = 0.5, espera = 5.0},
			{nome = "Punhado de Terra", gesto = "lancar", perto = 4.2, minimo = 2.2, alcance = 4.4, arco = 50, forte = false, tipo = "impacto", avanco = 0.0, espera = 14.0, terra = true}]},
	"rosalvo": {nome = "Rosalvo Trinca", faixa = "forte", natureza = "gente", modelo = "bandoleiro", cores = ["#8c3b2f", "#3a322b"], passo = 1.8, corrida = 4.6, raio = 0.38, jeito = "bandoleiro", escala = 1.07,
		fraco = [], resiste = [], guarda = "uma_mao", arma = "facao",
		golpes = [
			{nome = "Talho Alto", gesto = "talho_alto", perto = 2.2, alcance = 1.95, arco = 90, forte = false, tipo = "corte", avanco = 1.2, espera = 1.3},
			{nome = "Golpe de Guarda", gesto = "pesado", perto = 2.4, alcance = 2.1, arco = 120, forte = true, tipo = "corte", avanco = 1.4, espera = 4.5},
			{nome = "Rasteira", gesto = "rasteira", perto = 1.9, alcance = 1.7, arco = 160, forte = true, tipo = "impacto", avanco = 0.5, espera = 6.0}]},
	"vulto": {nome = "Vulto", faixa = "comum", natureza = "assombro", modelo = "vulto", cores = ["#26232b", "#15131a", "#26232b"], passo = 2.0, corrida = 3.6, raio = 0.35, altura = 1.85, voa = true, jeito = "vulto", segue_luz = true,
		fraco = ["luz"], resiste = ["perfuracao", "breu"], guarda = "nada", arma = "",
		golpes = [
			{nome = "Sorvo", gesto = "sorvo", perto = 8.0, minimo = 3.0, alcance = 9.0, arco = 90, forte = false, tipo = "breu", avanco = 0.0, espera = 5.0, sorvo = true},
			{nome = "Atravessar", gesto = "atravessar", perto = 4.6, alcance = 1.2, arco = 120, forte = true, tipo = "breu", avanco = 6.0, salta = true, espera = 7.0}]},
	"fatuo": {nome = "Fogo-Fátuo", faixa = "comum", natureza = "assombro", modelo = "", cores = ["#7fb8ff", "#3f6fd0"], passo = 3.0, corrida = 5.2, raio = 0.35, altura = 1.7, voa = true, jeito = "fatuo", segue_luz = true,
		fraco = ["frio"], resiste = ["fogo", "impacto"], guarda = "nada", arma = "",
		golpes = [{nome = "Estouro", gesto = "estouro", perto = 2.6, alcance = 4.0, arco = 360, forte = true, tipo = "fogo", avanco = 0.0, espera = 6.0, deixa = ["Queimando"]}]},
	"guara": {nome = "Lobo-Guará Bravo", faixa = "comum", natureza = "bicho", modelo = "guara", cores = ["#8f5638", "#2a211c", "#d8ccb4"], passo = 2.2, corrida = 7.0, raio = 0.36, altura = 1.1, jeito = "guara",
		fraco = ["fogo"], resiste = [], guarda = "nada", arma = "",
		golpes = [
			{nome = "Bote Comprido", gesto = "bote", perto = 4.2, minimo = 1.6, alcance = 1.0, arco = 80, forte = true, tipo = "perfuracao", avanco = 4.6, salta = true, espera = 4.5},
			{nome = "Mordida de Passagem", gesto = "mordida", perto = 1.5, alcance = 1.1, arco = 100, forte = false, tipo = "corte", avanco = 1.2, espera = 2.4}]},
	"queixada": {nome = "Queixada", faixa = "comum", natureza = "bicho", modelo = "queixada", cores = ["#5b4f46", "#3a302a", "#cfc4b0"], passo = 1.8, corrida = 5.5, raio = 0.38, altura = 0.85, jeito = "queixada",
		fraco = ["perfuracao"], resiste = ["impacto"], guarda = "nada", arma = "",
		golpes = [
			{nome = "Disparada", gesto = "raspar", perto = 9.0, minimo = 2.6, alcance = 0.75, arco = 360, forte = true, tipo = "impacto", avanco = 0.0, espera = 6.0, investe = 10.0, vel = 9.0, recupera = 0.9},
			{nome = "Dentada Baixa", gesto = "dentada", perto = 1.4, alcance = 1.05, arco = 100, forte = false, tipo = "corte", avanco = 0.6, espera = 1.8}]},
	"leitao": {nome = "Leitão", faixa = "comum", natureza = "assombro", modelo = "leitao", cores = ["#7a5f50", "#4b3a32", "#b9a28c"], passo = 2.2, corrida = 5.0, raio = 0.24, altura = 0.45, escala = 0.55, jeito = "leitao",
		fraco = ["perfuracao"], resiste = [], guarda = "nada", arma = "",
		golpes = [{nome = "Mordida", gesto = "dentada", perto = 0.8, alcance = 0.8, arco = 100, forte = false, tipo = "corte", avanco = 0.5, espera = 3.0}]},
	"cascavel": {nome = "Cascavel", faixa = "comum", natureza = "bicho", modelo = "cascavel", cores = ["#a98e62", "#54432f", "#a98e62"], passo = 0.9, corrida = 1.2, raio = 0.28, altura = 0.35, jeito = "cascavel",
		fraco = ["impacto", "frio"], resiste = ["peconha"], guarda = "nada", arma = "",
		golpes = [
			{nome = "Bote de Chocalho", gesto = "bote", perto = 2.8, alcance = 2.7, arco = 70, forte = true, tipo = "peconha", avanco = 0.0, espera = 3.0, deixa = ["Envenenado"]},
			{nome = "Mordida Seca", gesto = "mordida", perto = 0.9, alcance = 1.0, arco = 360, forte = false, tipo = "perfuracao", avanco = 0.0, espera = 2.0}]},
	"tamandua": {nome = "Tamanduá-Bandeira", faixa = "forte", natureza = "bicho", modelo = "tamandua", cores = ["#8d8172", "#6b6055", "#8d8172"], passo = 1.1, corrida = 2.6, raio = 0.5, altura = 1.2, jeito = "tamandua",
		fraco = ["fogo"], resiste = ["corte", "peconha"], guarda = "nada", arma = "",
		golpes = [
			{nome = "Abraço de Garra", gesto = "abraco", perto = 2.4, alcance = 1.5, arco = 110, forte = true, tipo = "corte", agarrao = true, avanco = 1.4, espera = 4.0},
			{nome = "Patada de Lado", gesto = "patada", perto = 1.5, alcance = 1.4, arco = 200, forte = false, tipo = "corte", avanco = 0.2, espera = 2.2}]},
	"arranca": {nome = "Arranca-Línguas", faixa = "elite", natureza = "assombro", modelo = "arranca", cores = ["#4a3a30", "#6b5648"], passo = 1.9, corrida = 3.4, raio = 0.6, altura = 2.5, escala = 1.45, jeito = "arranca", para = 1.8,
		fraco = ["luz", "fogo"], resiste = ["impacto"], guarda = "nada", arma = "",
		golpes = [
			{nome = "Arrancada", gesto = "gritar", perto = 11.0, minimo = 3.5, alcance = 1.1, arco = 360, forte = true, tipo = "impacto", agarrao = true, avanco = 0.0, espera = 8.0, investe = 12.0, vel = 10.0, recupera = 2.0},
			{nome = "Murro de Cima", gesto = "bater_chao", perto = 2.2, alcance = 2.0, arco = 110, forte = true, tipo = "impacto", avanco = 0.8, espera = 3.2}]},
	"porca": {nome = "Porca dos Sete Leitões", faixa = "chefe", natureza = "assombro", modelo = "porca", cores = ["#6a5346", "#8d6f5e", "#8d6f5e"], passo = 1.7, corrida = 4.4, raio = 0.8, altura = 1.7, jeito = "porca", para = 2.2,
		fraco = ["luz", "perfuracao"], resiste = ["impacto"], guarda = "nada", arma = "",
		golpes = [
			{nome = "Fuçada", gesto = "fucada", perto = 2.2, alcance = 1.7, arco = 100, forte = false, tipo = "impacto", avanco = 0.8, espera = 2.2},
			{nome = "Atropelo", gesto = "raspar", perto = 15.0, minimo = 4.5, alcance = 1.0, arco = 360, forte = true, tipo = "impacto", avanco = 0.0, espera = 8.0, investe = 16.0, vel = 10.0, recupera = 1.8},
			{nome = "Espojar", gesto = "espojar", perto = 3.0, alcance = 4.2, arco = 360, forte = true, tipo = "impacto", avanco = 0.0, espera = 9.0, fase = 2}]},
	"mula": {nome = "Mula sem Cabeça", faixa = "grande", natureza = "assombro", modelo = "mula", cores = ["#3b2b22", "#241b17", "#3b2b22"], passo = 2.4, corrida = 8.0, raio = 0.6, altura = 1.9, jeito = "mula", para = 2.4,
		fraco = ["luz", "frio"], resiste = ["fogo", "breu"], guarda = "nada", arma = "",
		golpes = [
			{nome = "Galope Aceso", gesto = "raspar", perto = 40.0, minimo = 4.0, alcance = 1.0, arco = 360, forte = true, tipo = "impacto", avanco = 0.0, espera = 9.0, investe = 17.0, vel = 14.0, recupera = 2.8},
			{nome = "Coice de Ferradura", gesto = "coice", perto = 2.6, alcance = 1.8, arco = 360, forte = true, tipo = "impacto", avanco = 0.0, espera = 12.0},
			{nome = "Relincho sem Boca", gesto = "relinchar", perto = 8.0, alcance = 7.4, arco = 360, forte = false, tipo = "breu", avanco = 0.0, espera = 14.0, deixa = ["Assombrado"], so_efeito = true},
			{nome = "Empinar e Cair", gesto = "empinar", perto = 4.6, alcance = 5.4, arco = 360, forte = true, tipo = "impacto", avanco = 1.6, espera = 4.5, fase = 3}]},
}

static func criar(qual: String, nivel: int) -> Criatura:
	match LISTA[qual].get("jeito", ""):
		"bandoleiro":
			return Bandoleiro.new(qual, nivel)
		"vulto":
			return Vulto.new(qual, nivel)
		"fatuo":
			return Fatuo.new(qual, nivel)
		"guara":
			return Guara.new(qual, nivel)
		"queixada":
			return Queixada.new(qual, nivel)
		"leitao":
			return Leitao.new(qual, nivel)
		"cascavel":
			return Cascavel.new(qual, nivel)
		"tamandua":
			return Tamandua.new(qual, nivel)
		"arranca":
			return Arranca.new(qual, nivel)
		"porca":
			return Porca.new(qual, nivel)
		"mula":
			return Mula.new(qual, nivel)
	return Criatura.new(qual, nivel)

static func tem_bicho(modelo: String) -> bool:
	return modelo in ["guara", "queixada", "leitao", "porca", "burro", "mula", "boi", "tamandua", "cascavel", "vulto"]

static func vida(faixa: String, nivel: int) -> float:
	return (40.0 + 18.0 * nivel) * FAIXAS[faixa].vida

## Dano do golpe forte. O rapido causa 60% dele.
static func golpe(faixa: String, nivel: int) -> float:
	return (14.0 + 2.5 * nivel) * FAIXAS[faixa].golpe
