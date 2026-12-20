class_name Trilha
extends RefCounted
## Caminho pelas estradas entre dois lugares: a linha que quem joga segue de verdade.

const JUNTA := 26.0                         ## duas estradas a menos disto se encontram
static var _p := PackedVector2Array()
static var _liga: Array[PackedInt32Array] = []
static var _custo: Array[PackedFloat32Array] = []
static var _feitas := {}

static func _preparar() -> void:
	var balde := {}
	var dono := PackedInt32Array()
	for k in Dados.mundo.estradas.size():
		var antes := -1
		for q: Array in Dados.mundo.estradas[k].p:
			var i := _p.size()
			_p.append(Vector2(q[0], q[1]))
			_liga.append(PackedInt32Array())
			_custo.append(PackedFloat32Array())
			dono.append(k)
			balde.get_or_add(Vector2i((_p[i] / JUNTA).floor()), []).append(i)
			if antes >= 0:
				_unir(antes, i, _p[antes].distance_to(_p[i]))
			antes = i
	for i in _p.size():
		var c := Vector2i((_p[i] / JUNTA).floor())
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				for j: int in balde.get(c + Vector2i(dx, dy), []):
					if j > i and j < dono.size() and dono[j] != dono[i] and _p[i].distance_to(_p[j]) < JUNTA:
						_unir(i, j, _p[i].distance_to(_p[j]) * 1.5)

	for v: Dictionary in Dados.mundo.povoados:   # as ruas ligam todas as estradas que chegam no povoado
		var centro := _p.size()
		_p.append(Vector2(v.praca[0], v.praca[1]))
		_liga.append(PackedInt32Array())
		_custo.append(PackedFloat32Array())
		for i in dono.size():
			var d := _p[i].distance_to(_p[centro])
			if d < float(v.raio) * 1.35:
				_unir(centro, i, d * 1.15)

static func _unir(a: int, b: int, d: float) -> void:
	_liga[a].append(b)
	_custo[a].append(d)
	_liga[b].append(a)
	_custo[b].append(d)

static func _perto(q: Vector2) -> int:
	var melhor := 0
	for i in _p.size():
		if _p[i].distance_squared_to(q) < _p[melhor].distance_squared_to(q):
			melhor = i
	return melhor

## Pontos do caminho, do primeiro ao ultimo. Sem ligacao por estrada, vai em linha reta.
static func caminho(de: Vector3, ate: Vector3) -> PackedVector2Array:
	if _p.is_empty():
		_preparar()
	var a := Vector2(de.x, de.z)
	var b := Vector2(ate.x, ate.z)
	var chave := [a.round(), b.round()]
	if _feitas.has(chave):
		return _feitas[chave]
	var i0 := _perto(a)
	var i1 := _perto(b)
	var d := PackedFloat32Array()
	d.resize(_p.size())
	d.fill(INF)
	var veio := PackedInt32Array()
	veio.resize(_p.size())
	veio.fill(-1)
	var monte: Array = [[0.0, i0]]            # fila de prioridade em arvore binaria
	d[i0] = 0.0
	while not monte.is_empty():
		var x: Array = _tira(monte)
		var i: int = x[1]
		if i == i1:
			break
		if x[0] > d[i] + _p[i].distance_to(b) + 0.01:
			continue
		for k in _liga[i].size():
			var j := _liga[i][k]
			var n := d[i] + _custo[i][k]
			if n < d[j]:
				d[j] = n
				veio[j] = i
				_poe(monte, [n + _p[j].distance_to(b), j])
	var l := PackedVector2Array([b])
	if d[i1] < INF:
		var i := i1
		while i >= 0:
			l.append(_p[i])
			i = veio[i]
	l.append(a)
	l.reverse()
	_feitas[chave] = l
	return l

static func _poe(m: Array, x: Array) -> void:
	m.append(x)
	var i := m.size() - 1
	while i > 0 and m[(i - 1) / 2][0] > m[i][0]:
		var t: Array = m[i]
		m[i] = m[(i - 1) / 2]
		m[(i - 1) / 2] = t
		i = (i - 1) / 2

static func _tira(m: Array) -> Array:
	var r: Array = m[0]
	var u: Array = m.pop_back()
	if m.is_empty():
		return r
	m[0] = u
	var i := 0
	while true:
		var k := i * 2 + 1
		if k >= m.size():
			break
		if k + 1 < m.size() and m[k + 1][0] < m[k][0]:
			k += 1
		if m[i][0] <= m[k][0]:
			break
		var t: Array = m[i]
		m[i] = m[k]
		m[k] = t
		i = k
	return r

static func comprimento(l: PackedVector2Array) -> float:
	var s := 0.0
	for i in l.size() - 1:
		s += l[i].distance_to(l[i + 1])
	return s

## O ponto a `metros` do comeco do caminho.
static func a_metros(l: PackedVector2Array, metros: float) -> Vector3:
	var resta := metros
	for i in l.size() - 1:
		var d := l[i].distance_to(l[i + 1])
		if resta <= d and d > 0.0:
			var p := l[i].lerp(l[i + 1], resta / d)
			return Vector3(p.x, 0, p.y)
		resta -= d
	return Vector3(l[-1].x, 0, l[-1].y)

## Para onde ir agora: um ponto da estrada um pouco adiante de quem caminha; perto do fim, o proprio fim.
static func adiante(l: PackedVector2Array, onde: Vector3, metros := 130.0) -> Vector3:
	var q := Vector2(onde.x, onde.z)
	if l[-1].distance_to(q) < metros * 1.5:
		return Vector3(l[-1].x, 0, l[-1].y)
	var melhor := INF
	var feito := 0.0
	var andado := 0.0
	for i in l.size() - 1:
		var p := Geometry2D.get_closest_point_to_segment(q, l[i], l[i + 1])
		if p.distance_to(q) < melhor:
			melhor = p.distance_to(q)
			feito = andado + l[i].distance_to(p)
		andado += l[i].distance_to(l[i + 1])
	return a_metros(l, feito + (metros if melhor < metros else 0.0))

## O ponto numa fracao do caminho, de 0 a 1.
static func em(de: Vector3, ate: Vector3, k: float) -> Vector3:
	var l := caminho(de, ate)
	return a_metros(l, comprimento(l) * k)
