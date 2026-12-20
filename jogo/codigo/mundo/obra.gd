class_name Obra
extends RefCounted
## Monta malhas simples com os mesmos materiais das casas: caixas, colunas e tampas, com colisao.

const MAT := {"reboco": [0, 4.8], "telha": [1, 2.4], "tabua": [2, 2.0], "pedra": [3, 2.6], "cantaria": [4, 2.4], "palha": [5, 1.8], "taipa": [6, 3.0], "ferro": [7, 1.0], "pano": [8, 1.0], "casca": [9, 1.6], "laje": [19, 3.6]}
const TOM := {"nada": 0, "c1": 1, "c2": 2, "branco": 3, "pele": 4, "madeira": 5, "escuro": 6, "latao": 7, "palha": 8, "vermelho": 9, "verde": 10, "areia": 11, "azul": 12, "cinza": 13, "couro": 14, "creme": 15}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _u := PackedVector2Array()
var _c := PackedColorArray()
var _m := PackedByteArray()
var solidos: Array = []                     ## [centro, tamanho, giro em y]

func _vertice(p: Vector3, n: Vector3, uv: Vector2, mat: String, tom: String, brilho: int, ao: float) -> void:
	_v.append(p)
	_n.append(n)
	_u.append(uv)
	_c.append(Color(1, 1, 1, ao))
	_m.append_array([MAT[mat][0], TOM[tom], brilho, 0])

func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: String, tom := "nada", brilho := 0, ao := 1.0) -> Obra:
	var n := (b - a).cross(d - a).normalized()
	var t := Vector3.RIGHT if absf(n.y) > 0.99 else Vector3(n.z, 0, -n.x).normalized()
	var b2 := n.cross(t)
	var e: float = MAT[mat][1]
	for p: Vector3 in [a, c, b, a, d, c]:
		_vertice(p, n, Vector2(p.dot(t), p.dot(b2)) / e, mat, tom, brilho, ao)
	return self

## x, z no centro e y na base. `dentro` vira as faces, para salas vistas por dentro.
func caixa(centro: Vector3, tam: Vector3, mat: String, tom := "nada", solido := true, giro := 0.0, dentro := false, ao := 1.0) -> Obra:
	var g := Basis(Vector3.UP, giro)
	var q := []
	for i in 8:
		q.append(centro + g * Vector3((float(i & 1) - .5) * tam.x, float(i >> 1 & 1) * tam.y, (float(i >> 2) - .5) * tam.z))
	for f: Array in [[4, 5, 7, 6], [1, 0, 2, 3], [5, 1, 3, 7], [0, 4, 6, 2], [6, 7, 3, 2], [0, 1, 5, 4]]:
		if dentro:
			face(q[f[3]], q[f[2]], q[f[1]], q[f[0]], mat, tom, 0, ao)
		else:
			face(q[f[0]], q[f[1]], q[f[2]], q[f[3]], mat, tom, 0, ao)
	if solido and not dentro:
		solidos.append([centro + Vector3(0, tam.y * .5, 0), tam, giro])
	return self

## perfil: [raio, altura] de baixo para cima
func torno(centro: Vector3, perfil: Array, lados: int, mat: String, tom := "nada", brilho := 0, solido := false, ao := 1.0) -> Obra:
	var e: float = MAT[mat][1]
	var maior := 0.0
	for i in perfil.size() - 1:
		var r0: float = perfil[i][0]
		var r1: float = perfil[i + 1][0]
		var y0: float = perfil[i][1]
		var y1: float = perfil[i + 1][1]
		maior = maxf(maior, maxf(r0, r1))
		for j in lados:
			var a0 := j * TAU / lados
			var a1 := (j + 1) * TAU / lados
			var p := [Vector3(cos(a0) * r0, y0, sin(a0) * r0), Vector3(cos(a1) * r0, y0, sin(a1) * r0), Vector3(cos(a1) * r1, y1, sin(a1) * r1), Vector3(cos(a0) * r1, y1, sin(a0) * r1)]
			var u0 := a0 * maxf(maior, .05) / e
			var u1 := a1 * maxf(maior, .05) / e
			var uv := [Vector2(u0, y0 / e), Vector2(u1, y0 / e), Vector2(u1, y1 / e), Vector2(u0, y1 / e)]
			var inclina := Vector2(y1 - y0, r0 - r1).normalized()
			for k: int in [0, 1, 2, 0, 2, 3]:
				var a := a0 if k in [0, 3] else a1
				_vertice(centro + p[k], Vector3(cos(a) * inclina.x, inclina.y, sin(a) * inclina.x), uv[k], mat, tom, brilho, ao)
	if solido:
		var alto: float = perfil[-1][1] - perfil[0][1]
		solidos.append([centro + Vector3(0, perfil[0][1] + alto * .5, 0), Vector3(maior * 1.8, alto, maior * 1.8), 0.0])
	return self

func malha() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV] = _u
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_CUSTOM0] = _m
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m

## Um no pronto: malha e paredes.
func erguer(cor1 := Color("#c9b79a"), cor2 := Color("#6b4a2e")) -> Node3D:
	var no := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = malha()
	mi.material_override = Boneco.material
	mi.set_instance_shader_parameter("cor1", cor1)
	mi.set_instance_shader_parameter("cor2", cor2)
	no.add_child(mi)
	if not solidos.is_empty():
		var s := StaticBody3D.new()
		for q: Array in solidos:
			var c := CollisionShape3D.new()
			var f := BoxShape3D.new()
			f.size = q[1]
			c.shape = f
			c.position = q[0]
			c.rotation.y = q[2]
			s.add_child(c)
		no.add_child(s)
	return no

## Uma das malhas do mundo, com as cores dadas.
static func peca(nome: String, cor1 := Color("#c9b79a"), cor2 := Color("#6b4a2e"), solida := true) -> Node3D:
	var no := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://gerado/malhas/%s_0.res" % nome)
	mi.material_override = Boneco.material
	mi.set_instance_shader_parameter("cor1", cor1)
	mi.set_instance_shader_parameter("cor2", cor2)
	no.add_child(mi)
	if solida:
		mi.create_trimesh_collision()
	return no
