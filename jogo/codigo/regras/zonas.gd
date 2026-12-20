class_name Zonas
extends RefCounted
## Luzes e fogos feitos no chao pelo jogador: pavios, cordoes, iscas, rastilhos. So as contas; o desenho e de acoes.gd.

class Zona:
	var tipo := ""                          ## pavio, vara, cordao, isca, pirilampo, toco, rastilho, sebo
	var a := Vector3.ZERO
	var b := Vector3.ZERO                   ## igual a `a` quando e um circulo
	var raio := 1.0
	var resta := 1.0
	var abriga := false                     ## intensidade 0: abriga o jogador e barra os comuns do Breu
	var atrai := false                      ## chama quem busca luz
	var queima := 0.0                       ## dano de referencia do Queimando para quem pisa
	var no: Node3D
	var tocou := {}

	func dentro(p: Vector3, folga := 0.0) -> bool:
		if absf(p.y - a.y) > 4.0:
			return false
		var q := Vector2(p.x, p.z)
		var c := Geometry2D.get_closest_point_to_segment(q, Vector2(a.x, a.z), Vector2(b.x, b.z))
		return c.distance_to(q) < raio + folga

static var todas: Array[Zona] = []

static func por(tipo: String, a: Vector3, raio: float, dura: float, b := Vector3.INF) -> Zona:
	var z := Zona.new()
	z.tipo = tipo
	z.a = a
	z.b = a if b == Vector3.INF else b
	z.raio = raio
	z.resta = dura
	todas.append(z)
	return z

static func tirar(z: Zona) -> void:
	todas.erase(z)
	if is_instance_valid(z.no):
		z.no.queue_free()

static func limpar() -> void:
	for z in todas.duplicate():
		tirar(z)

static func abrigo(p: Vector3) -> bool:
	for z in todas:
		if z.abriga and z.dentro(p):
			return true
	return false

static func de(tipo: String) -> Array[Zona]:
	var l: Array[Zona] = []
	for z in todas:
		if z.tipo == tipo:
			l.append(z)
	return l

## A luz que mais chama quem esta em `p`, ou nada.
static func isca(p: Vector3, longe := 30.0) -> Zona:
	var melhor: Zona = null
	var m := longe
	for z in todas:
		if z.atrai and z.a.distance_to(p) < m:
			m = z.a.distance_to(p)
			melhor = z
	return melhor
