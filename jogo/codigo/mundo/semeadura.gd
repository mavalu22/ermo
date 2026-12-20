class_name Semeadura
extends Node3D
## Poe no mundo milhares de pecas repetidas. Perto: listas curtas, refeitas quando a camera anda.
## Longe: blocos fixos de 256 m. A troca entre as versoes acontece no sombreador, peca a peca.

const BLOCO := 256.0
const CEL := 64.0
const FLOATS := 20
const ANDAR := 12.0

class Camada:
	var tipo: String
	var malhas: Array[Mesh]
	var materiais: Array[Material]
	var de: float
	var ate: float
	var fixa: bool
	var sombra: bool
	var retrato := Vector3.ZERO
	var multis: Array[MultiMesh] = []
	var blocos := {}

var flo: PackedFloat32Array
var indice: Dictionary                      # "bx,bz" -> tipo -> [inicio em floats, quantidade, [por celula]]
var celulas := {}                           # tipo -> Vector2i(celula de 64 m) -> Vector2i(inicio, quantidade)
var caixas := {}                            # bloco -> tipo -> [y minimo, y maximo]
var camadas: Array[Camada] = []
var _ultimo := Vector3.INF
var _fila: Array[Camada] = []
var _criar: Array = []

func abrir(arquivo: String) -> void:
	flo = FileAccess.get_file_as_bytes("res://gerado/mundo/%s.bin" % arquivo).to_float32_array()
	indice = Dados.ler_json("res://gerado/mundo/%s.json" % arquivo)
	for k: String in indice:
		var b := _bloco(k)
		for tipo: String in indice[k]:
			var r: Array = indice[k][tipo]
			var o := int(r[0])
			var cel: Dictionary = celulas.get_or_add(tipo, {})
			for c in 16:
				var q := int(r[2][c])
				if q > 0:
					cel[Vector2i(b.x * 4 + c % 4, b.y * 4 + c / 4)] = Vector2i(o, q)
					o += q * FLOATS

static func _bloco(k: String) -> Vector2i:
	var v := k.split(",")
	return Vector2i(int(v[0]), int(v[1]))

func camada(tipo: String, malhas: Array[Mesh], materiais: Array[Material], de: float, ate: float, fixa: bool, sombra := true) -> Camada:
	var c := Camada.new()
	c.tipo = tipo
	c.malhas = malhas
	c.materiais = materiais
	c.de = de
	c.ate = ate
	c.fixa = fixa
	c.sombra = sombra
	if not fixa:
		for i in malhas.size():
			var mm := _multi(malhas[i])
			c.multis.append(mm)
			_instancia(c, i, mm)
	camadas.append(c)
	return c

func _multi(malha: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = malha
	return mm

func _instancia(c: Camada, i: int, mm: MultiMesh) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = c.materiais[i]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if c.sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var troca := 5.0 if c.ate < 1000.0 else 200.0
	m.set_instance_shader_parameter("faixa", Vector4(c.de, c.de + 5.0, c.ate - troca, c.ate))
	if c.retrato != Vector3.ZERO:
		m.set_instance_shader_parameter("especie", c.retrato)
	if c.materiais[i] is ShaderMaterial and Dados.visual.tipos.get(c.tipo, {}).get("planta", false) and not c.tipo.begins_with("rocha"):
		m.set_instance_shader_parameter("balanco", 1.0)
	return m

## Acende ou apaga pecas de um tipo: `acesa` recebe a posicao e responde. Devolve quantas mudaram.
func rever_luz(tipo: String, acesa: Callable) -> int:
	var mudou := 0
	var cel: Dictionary = celulas.get(tipo, {})
	for k: Vector2i in cel:
		var q: Vector2i = cel[k]
		for i in q.y:
			var o := q.x + i * FLOATS
			var v := maxf(absf(flo[o + 19]), 0.001) * (1.0 if acesa.call(flo[o + 3], flo[o + 11]) else -1.0)
			if signf(v) != signf(flo[o + 19]) or flo[o + 19] == 0.0:
				flo[o + 19] = v
				mudou += 1
	return mudou

## Refaz tudo o que esta na tela com os dados atuais.
func refazer() -> void:
	_ultimo = Vector3.INF
	for c in camadas:
		for k: String in c.blocos:
			for m: Node in c.blocos[k]:
				m.queue_free()
		c.blocos.clear()

## Chamado a cada quadro. Devolve falso enquanto ainda ha o que montar.
func atualizar(olho: Vector3, tudo := false) -> bool:
	var plano := Vector3(olho.x, 0, olho.z)
	if plano.distance_squared_to(_ultimo) > ANDAR * ANDAR:
		_ultimo = plano
		_fila.assign(camadas)
		_criar.clear()
		for c in camadas:
			if c.fixa:
				_escolher_blocos(c, olho)
	var vagas := 100000 if tudo else 3
	while vagas > 0 and not _fila.is_empty():
		var c: Camada = _fila.pop_back()
		if not c.fixa:
			_refazer(c)
			vagas -= 1
	vagas = 100000 if tudo else 4
	while vagas > 0 and not _criar.is_empty():
		var v: Array = _criar.pop_back()
		_criar_bloco(v[0], v[1])
		vagas -= 1
	return _fila.is_empty() and _criar.is_empty()

func _refazer(c: Camada) -> void:
	var cel: Dictionary = celulas.get(c.tipo, {})
	var lista := PackedFloat32Array()
	var r := c.ate + ANDAR
	var folga := CEL * 0.7072
	var n := ceili(r / CEL)
	var cx := floori(_ultimo.x / CEL)
	var cz := floori(_ultimo.z / CEL)
	for j in range(cz - n, cz + n + 1):
		for i in range(cx - n, cx + n + 1):
			var q: Variant = cel.get(Vector2i(i, j))
			if q == null:
				continue
			var d := Vector2((i + 0.5) * CEL - _ultimo.x, (j + 0.5) * CEL - _ultimo.z).length()
			if d - folga > r or d + folga < c.de - ANDAR:
				continue
			lista.append_array(flo.slice(q.x, q.x + q.y * FLOATS))
	for mm in c.multis:
		var total := lista.size() / FLOATS
		if mm.instance_count != total:
			mm.instance_count = total
		if total > 0:
			mm.buffer = lista

func _escolher_blocos(c: Camada, olho: Vector3) -> void:
	var r := c.ate + ANDAR + BLOCO * 0.7072
	var n := ceili(r / BLOCO)
	var bx := floori(olho.x / BLOCO)
	var bz := floori(olho.z / BLOCO)
	var quero := {}
	for k: String in (indice if n > 12 else _chaves_perto(bx, bz, n)):
		if not indice.has(k) or not indice[k].has(c.tipo):
			continue
		var b := _bloco(k)
		if Vector2((b.x + 0.5) * BLOCO - olho.x, (b.y + 0.5) * BLOCO - olho.z).length() < r:
			quero[k] = true
			if not c.blocos.has(k):
				_criar.append([c, k])
	for k: String in c.blocos.keys():
		if not quero.has(k):
			for m: Node in c.blocos[k]:
				m.queue_free()
			c.blocos.erase(k)

func _chaves_perto(bx: int, bz: int, n: int) -> Array:
	var l := []
	for j in range(bz - n, bz + n + 1):
		for i in range(bx - n, bx + n + 1):
			l.append("%d,%d" % [i, j])
	return l

func _criar_bloco(c: Camada, k: String) -> void:
	if c.blocos.has(k):
		return
	var r: Array = indice[k][c.tipo]
	var b := _bloco(k)
	var dados := flo.slice(int(r[0]), int(r[0]) + int(r[1]) * FLOATS)
	var y0 := INF
	var y1 := -INF
	for i in range(7, dados.size(), FLOATS):
		y0 = minf(y0, dados[i])
		y1 = maxf(y1, dados[i])
	var nos := []
	for i in c.malhas.size():
		var mm := _multi(c.malhas[i])
		mm.instance_count = int(r[1])
		mm.buffer = dados
		var m := _instancia(c, i, mm)
		m.custom_aabb = AABB(Vector3(b.x * BLOCO - 30, y0 - 10, b.y * BLOCO - 30), Vector3(BLOCO + 60, y1 - y0 + 80, BLOCO + 60))
		nos.append(m)
	c.blocos[k] = nos
