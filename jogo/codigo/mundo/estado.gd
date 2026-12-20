class_name Estado
extends RefCounted
## O que mudou no mundo em relacao ao original. E isto que vai para o arquivo salvo.

enum {ABANDONADA, ACESA, HABITADA}

const DIA_S := 3600.0                       ## um dia de jogo: 40 min de sol e 20 de noite
const NOITE := 0.667

var hora := 0.12                            ## 0 amanhece, 0.667 anoitece, 1 amanhece de novo
var dia := 1
var lumes := {}                             ## indice em mundo.lugares -> verdadeiro
var grandes := {}                           ## regiao -> verdadeiro
var vilas := {}                             ## nome -> ACESA ou HABITADA
var vistos := {}                            ## lugares descobertos
var vencidos := {}                          ## lugar -> dia em que foi vencido
var mare := 0.0                             ## segundos que faltam de mare de Breu
var ultimo_fogo := Vector3.ZERO
var trouxa := {}                            ## {onde: [x, y, z], vintens}
var marcas := {}                            ## qualquer fato de missao

func passar(dt: float) -> void:
	hora += dt / DIA_S
	if hora >= 1.0:
		hora -= 1.0
		dia += 1
	mare = maxf(0.0, mare - dt)

func noite() -> bool:
	return hora >= NOITE

func vila(nome: String) -> int:
	return vilas.get(nome, ABANDONADA)

func salvar() -> Dictionary:
	var d := {}
	for c: String in ["hora", "dia", "vilas", "vistos", "vencidos", "trouxa", "marcas"]:
		d[c] = get(c)
	d.lumes = lumes.keys()
	d.grandes = grandes.keys()
	d.ultimo_fogo = [ultimo_fogo.x, ultimo_fogo.y, ultimo_fogo.z]
	return d

static func abrir(d: Dictionary) -> Estado:
	var e := Estado.new()
	for c: String in ["hora", "vistos", "vencidos", "trouxa", "marcas"]:
		e.set(c, d[c])
	e.dia = int(d.dia)
	for v: String in d.vilas:
		e.vilas[v] = int(d.vilas[v])
	for i: Variant in d.lumes:
		e.lumes[int(i)] = true
	for i: Variant in d.grandes:
		e.grandes[int(i)] = true
	e.ultimo_fogo = Vector3(d.ultimo_fogo[0], d.ultimo_fogo[1], d.ultimo_fogo[2])
	return e
