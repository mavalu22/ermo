class_name Solidos
extends Node
## Paredes, muros, troncos e pedras em que se esbarra, so em volta do jogador.

const PERTO := {"casa": 110.0, "objeto": 60.0, "arvore": 44.0}
const SEM := ["bandeira", "canoa", "barco", "bananeira", "palheiro"]
## raio e altura do tronco
const TRONCOS := {"jequitiba": [.75, 6.0], "sumauma": [2.0, 8.0], "araucaria": [.48, 6.0], "mangueira": [.45, 3.0], "embauba": [.20, 4.0], "palmeira": [.20, 4.0], "carnauba": [.20, 4.0], "cerrado": [.24, 2.4], "ipe": [.26, 3.0], "ipeRoxo": [.26, 3.0], "juazeiro": [.28, 2.2], "mataBaixa": [.15, 3.0], "mandacaru": [.24, 2.5], "catingueira": [.14, 2.0]}

var pecas: Semeadura
var matas: Semeadura
var _espaco: RID
var _formas := {}                           # tipo -> Shape3D
var _corpos := {}                           # "tipo|cx,cz" -> RID
var _ultima := Vector2i(99999, 0)

func abrir(p: Semeadura, m: Semeadura, espaco: RID) -> void:
	pecas = p
	matas = m
	_espaco = espaco

func _forma(tipo: String, planta: bool) -> Shape3D:
	if _formas.has(tipo):
		return _formas[tipo]
	var f: Shape3D = null
	if planta and TRONCOS.has(tipo):
		var c := CylinderShape3D.new()
		c.radius = TRONCOS[tipo][0]
		c.height = TRONCOS[tipo][1]
		f = c
	elif planta and tipo.begins_with("rocha"):
		f = (load("res://gerado/malhas/%s_tronco_1.res" % tipo) as Mesh).create_convex_shape(true, true)
	elif not planta and tipo not in SEM:
		f = (load("res://gerado/malhas/%s_1.res" % tipo) as Mesh).create_trimesh_shape()
	_formas[tipo] = f
	return f

func seguir(p: Vector3, tudo := false) -> void:
	var aqui := Vector2i(floori(p.x / 16.0), floori(p.z / 16.0))
	if aqui == _ultima and not tudo:
		return
	_ultima = aqui
	var quero := {}
	_juntar(pecas, false, p, quero)
	_juntar(matas, true, p, quero)
	for k: String in _corpos.keys():
		if not quero.has(k):
			PhysicsServer3D.free_rid(_corpos[k])
			_corpos.erase(k)
	for k: String in quero:
		if not _corpos.has(k):
			_criar(k, quero[k])

func _juntar(s: Semeadura, planta: bool, p: Vector3, quero: Dictionary) -> void:
	for tipo: String in s.celulas:
		if _forma(tipo, planta) == null:
			continue
		var r: float = PERTO.arvore if planta else PERTO.casa if Dados.visual.tipos[tipo].get("casa", false) else PERTO.objeto
		var n := ceili(r / Semeadura.CEL)
		var cx := floori(p.x / Semeadura.CEL)
		var cz := floori(p.z / Semeadura.CEL)
		var cel: Dictionary = s.celulas[tipo]
		for j in range(cz - n, cz + n + 1):
			for i in range(cx - n, cx + n + 1):
				var q: Variant = cel.get(Vector2i(i, j))
				if q != null and Vector2((i + .5) * Semeadura.CEL - p.x, (j + .5) * Semeadura.CEL - p.z).length() < r + Semeadura.CEL * .7072:
					quero["%s|%d,%d" % [tipo, i, j]] = [s, tipo, q]

func _criar(k: String, v: Array) -> void:
	var s: Semeadura = v[0]
	var forma: Shape3D = _formas[v[1]]
	var corpo := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(corpo, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(corpo, 1)
	PhysicsServer3D.body_set_collision_mask(corpo, 0)
	for i in v[2].y:
		var o: int = v[2].x + i * Semeadura.FLOATS
		var f := s.flo
		var t := Transform3D(Basis(Vector3(f[o], f[o + 4], f[o + 8]), Vector3(f[o + 1], f[o + 5], f[o + 9]), Vector3(f[o + 2], f[o + 6], f[o + 10])), Vector3(f[o + 3], f[o + 7], f[o + 11]))
		if forma is CylinderShape3D:
			t = t * Transform3D(Basis(), Vector3(0, forma.height * .5 - .3, 0))
		PhysicsServer3D.body_add_shape(corpo, forma.get_rid(), t)
	PhysicsServer3D.body_set_space(corpo, _espaco)
	_corpos[k] = corpo

func _exit_tree() -> void:
	for k: String in _corpos:
		PhysicsServer3D.free_rid(_corpos[k])
	_corpos.clear()
