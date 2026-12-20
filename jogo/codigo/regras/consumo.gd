class_name Consumo
extends RefCounted
## O que acontece ao usar cada consumivel da v1. Devolve o texto do aviso, ou "" se nao deu para usar.

## Comidas: o que muda enquanto o jogador esta Alimentado.
const COMIDA := {
	"Caldo de Mocotó": {vida = 30.0},
	"Torresmo de Queixada": {carga = 6.0},
	"Broa de Mel": {avivar_mais = 10.0},
	"Feijão-Tropeiro": {oleo_estrada = 0.20},
	"Arroz com Pequi": {resiste = {"fogo": 0.25}},
}
## Preparos que se bebem ou passam na hora.
const PREPARO := {
	"Garrafada de Arnica": {cura = 0.30, em = 3.0},
	"Contrapeçonha": {tira = ["Envenenado"], resiste = {"peconha": 0.50}, por = 180.0},
	"Pinga de Centelha": {brasa = 80.0},
	"Unto de Cinza": {unto = "Assombrado", por = 60.0},
}
## Engenhos: lancados ou deixados no chao. Quem cuida do corpo deles e engenhos.gd.
const ENGENHO := {"Pote de Sebo": "lancar", "Laço de Chão": "armar", "Toco de Cera": "deixar", "Flecha de Caça": "municao", "Flecha de Estopa": "municao"}

static func da_para(nome: String, jog: Jogador) -> String:
	var f := jog.ficha
	match Tabelas.item(nome).get("tipo", ""):
		"oleo":
			return "" if f.oleo < f.reservatorio() - 1.0 else "A candeia já está cheia"
		"preparo":
			var p: Dictionary = PREPARO.get(nome, {})
			if p.is_empty():
				return "Ainda não se usa"
			if p.has("cura") and f.vida >= f.vida_max():
				return "Você não está ferido"
			if p.has("brasa") and f.brasa >= f.brasa_max():
				return "A Brasa já está cheia"
		"comida":
			return "" if COMIDA.has(nome) else "Ainda não se usa"
		"engenho":
			if ENGENHO.get(nome, "") == "municao":
				return "Já está no arco" if jog.municao == nome else ""
			return "" if ENGENHO.has(nome) else "Ainda não se usa"
		"material", "":
			return "Serve para fabricar"
	return ""

static func usar(nome: String, jog: Jogador) -> String:
	if da_para(nome, jog):
		return ""
	if ENGENHO.get(nome, "") == "municao":
		jog.municao = nome
		return "Vai no próximo tiro"
	if not jog.mochila.tirar(nome):
		return ""
	var f := jog.ficha
	match Tabelas.item(nome).tipo:
		"oleo":
			f.oleo = minf(f.reservatorio(), f.oleo + 50.0)
			f.fumaca = 50.0 if nome == "Óleo de Sebo" else 0.0
			return "A candeia bebe o óleo"
		"comida":
			var prato := {nome = nome, resta = Efeitos.DURACAO["Alimentado"]}
			if "Cheiro de Café Coado" in f.lembrancas and not f.comida.is_empty() and f.comida.nome != nome:
				f.comida2 = prato
			else:
				f.comida = prato
			jog.curar_aos_poucos(0.20, 10.0)
			return Tabelas.item(nome).efeito
		"preparo":
			var p: Dictionary = PREPARO[nome]
			if p.has("cura"):
				jog.curar_aos_poucos(p.cura, p.em)
			for e: String in p.get("tira", []):
				jog.efeitos.tirar(e)
			if p.has("resiste"):
				f.resiste_por = {valores = p.resiste, resta = p.por}
			if p.has("brasa"):
				f.brasa = minf(f.brasa_max(), f.brasa + p.brasa)
			if p.has("unto"):
				f.unto = {efeito = p.unto, resta = p.por}
			return Tabelas.item(nome).efeito
		"engenho":
			jog.engenho.emit(nome, ENGENHO[nome])
			return nome
	return ""
