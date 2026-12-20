class_name Pontos
extends Node3D
## Coisas das missoes postas no mundo: onde se usa, se pega, se acende ou se descobre com Revelar.

class Ponto:
	var id := ""
	var onde := Vector3.ZERO
	var convite := ""
	var usar: Callable
	var no: Node3D
	var oculto := false                     ## so aparece com Revelar
	var visto := true
	var raio := 2.4
	var pode: Callable                      ## devolve vazio se pode usar, ou o motivo

var todos := {}                             ## id -> Ponto
var mundo: Mundo

func por(id: String, onde: Vector3, convite: String, usar: Callable, no: Node3D = null, oculto := false, raio := 2.4, no_chao := true) -> Ponto:
	tirar(id)
	var p := Ponto.new()
	p.id = id
	p.onde = onde
	if no_chao and mundo:
		p.onde.y = mundo.altura(onde.x, onde.z)
	p.convite = convite
	p.usar = usar
	p.oculto = oculto
	p.visto = not oculto
	p.raio = raio
	p.no = no
	if no:
		add_child(no)
		no.global_position = p.onde
		no.visible = p.visto
	todos[id] = p
	return p

func tirar(id: String) -> void:
	if todos.has(id):
		if is_instance_valid(todos[id].no):
			todos[id].no.queue_free()
		todos.erase(id)

## Tira todos os que comecam com o prefixo: os de uma missao.
func tirar_de(prefixo: String) -> void:
	for id: String in todos.keys():
		if id.begins_with(prefixo):
			tirar(id)

func tem(id: String) -> bool:
	return todos.has(id)

func revelar(onde: Vector3, raio: float) -> int:
	var n := 0
	for p: Ponto in todos.values():
		if p.oculto and not p.visto and p.onde.distance_to(onde) < raio:
			p.visto = true
			n += 1
			if p.no:
				p.no.visible = true
	return n

func mais_perto(onde: Vector3) -> Ponto:
	var melhor: Ponto = null
	var m := INF
	for p: Ponto in todos.values():
		if not p.visto or not p.usar.is_valid():
			continue
		var d := p.onde.distance_to(onde)
		if d < p.raio and d < m:
			m = d
			melhor = p
	return melhor
