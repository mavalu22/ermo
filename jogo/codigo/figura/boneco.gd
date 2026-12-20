class_name Boneco
extends Node3D
## Um corpo com esqueleto, animado por poses. Quem manda diz a velocidade e os gestos; ele cuida do resto.

signal acertar(gesto: String)              ## comeco da janela de acerto de um gesto
signal terminou(gesto: String)

const PELES := ["#8d5a3c", "#6b4129", "#a9714c", "#54321f", "#c08a63", "#7a4a30"]
static var ossos: Array = []
static var material: ShaderMaterial

var esqueleto := Skeleton3D.new()
var corpo := MeshInstance3D.new()
var guarda := "nada"
var vel := Vector3.ZERO                     ## velocidade no espaco do boneco; a frente e -z
var abaixado := 0.0
var duas_maos := false                      ## a mao esquerda segue a haste da arma
var pega_esquerda := Vector3(0, .42, 0)     ## ponto da haste, no espaco da arma
var ritmo := 1.0                            ## velocidade dos gestos
var gesto := ""
var olhar := Vector2.ZERO                   ## cabeca: giro e altura, em graus
var _t := 0.0
var _fase := 0.0
var _pose: PackedFloat32Array
var _avisado := false
var _prende := false
var vel_da_sela := 0.0
var _respira := randf() * 10.0
var _maos := {}
var _guarda: PackedFloat32Array
var _guarda_nome := ""
var montado := false                        ## pernas abertas na sela, o resto livre
var camada := 1                             ## camada de desenho; 2 para quem leva a candeia

static func preparar(objeto: ShaderMaterial) -> void:
	ossos = Dados.ler_json("res://gerado/figuras/ossos.json").ossos
	material = ShaderMaterial.new()
	material.shader = load("res://sombreadores/figura.gdshader")
	for k: String in ["cores", "relevos", "ruido"]:
		material.set_shader_parameter(k, objeto.get_shader_parameter(k))

func _init(modelo := "morador1") -> void:
	_erguer(ossos, modelo)
	_pose = Pose.de(Pose.BASE)
	_guarda = _pose

## Monta o esqueleto e veste o corpo. `lista`: nome, pai e posicao de cada junta em repouso.
func _erguer(lista: Array, modelo: String) -> void:
	for o: Array in lista:
		esqueleto.add_bone(o[0])
	for i in lista.size():
		var pai := int(lista[i][1])
		var p := Vector3(lista[i][2], lista[i][3], lista[i][4])
		if pai >= 0:
			esqueleto.set_bone_parent(i, pai)
			p -= Vector3(lista[pai][2], lista[pai][3], lista[pai][4])
		esqueleto.set_bone_rest(i, Transform3D(Basis(), p))
		esqueleto.set_bone_pose_position(i, p)
	add_child(esqueleto)
	esqueleto.rotation.y = PI              # os corpos foram feitos de frente para +z; no Godot a frente e -z
	corpo.mesh = load("res://gerado/figuras/%s.res" % modelo)
	corpo.material_override = material
	esqueleto.add_child(corpo)
	corpo.skin = esqueleto.create_skin_from_rest_transforms()
	corpo.skeleton = NodePath("..")
	corpo.custom_aabb = AABB(Vector3(-1.2, -.3, -1.2), Vector3(2.4, 2.6, 2.4))

func cores(cor1: Color, cor2: Color, pele := Color(PELES[0])) -> Boneco:
	for n in _pecas():
		n.set_instance_shader_parameter("cor1", cor1)
		n.set_instance_shader_parameter("cor2", cor2)
		n.set_instance_shader_parameter("pele", pele)
	return self

func efeito(nome: String, v: float) -> void:
	for n in _pecas():
		n.set_instance_shader_parameter(nome, v)

func _pecas() -> Array[GeometryInstance3D]:
	var l: Array[GeometryInstance3D] = [corpo]
	for m: GeometryInstance3D in _maos.values():
		l.append(m)
	return l

## Poe um objeto na mao ("mao_d", "mao_e") ou em outro osso. `nome` vazio tira o que houver.
func segurar(osso: String, nome: String, pos := Vector3(0, -.055, .02), giro := Vector3(90, 0, 0)) -> MeshInstance3D:
	if _maos.has(osso):
		_maos[osso].get_parent().queue_free()
		_maos.erase(osso)
	if nome.is_empty():
		return null
	var a := BoneAttachment3D.new()
	a.bone_name = osso
	esqueleto.add_child(a)
	var m := MeshInstance3D.new()
	m.mesh = load("res://gerado/figuras/mao_%s.res" % nome)
	m.material_override = material
	m.position = pos
	m.rotation_degrees = giro
	m.layers = camada
	a.add_child(m)
	_maos[osso] = m
	return m

func por_na_camada(c: int) -> void:
	camada = c
	for n in _pecas():
		n.layers = c

func na_mao(osso := "mao_d") -> MeshInstance3D:
	return _maos.get(osso)

func tocar(nome: String, prende := false, comeco := 0.0) -> void:
	gesto = nome
	_t = comeco * Pose.GESTOS[nome][0]
	_avisado = false
	_prende = prende

## Duracao e janela de acerto de um gesto, para quem luta.
func tempos(nome: String) -> Array:
	return Pose.GESTOS[nome]

func tem_gesto(nome: String) -> bool:
	return Pose.GESTOS.has(nome)

func parar_gesto() -> void:
	gesto = ""

func momento() -> float:
	return clampf(_t / Pose.GESTOS[gesto][0], 0, 1) if gesto else 0.0

func _process(dt: float) -> void:
	avancar(dt)

func avancar(dt: float) -> void:
	_respira += dt
	if _guarda_nome != guarda:
		_guarda_nome = guarda
		_guarda = Pose.de(Pose.GUARDAS[guarda])
	var v := Vector2(vel.x, vel.z).length()
	_fase = fposmod(_fase + v * dt / lerpf(1.25, 2.5, clampf((v - 1.2) / 4.5, 0, 1)), 1.0)
	var alvo := Pose.andar(_fase, v, _guarda, guarda != "nada", abaixado, vel.z > 0.3 and absf(vel.z) > absf(vel.x))
	alvo[3] += clampf(rad_to_deg(atan2(-vel.x, maxf(absf(vel.z), .01))), -50, 50) * clampf(v / 1.5, 0, 1) * 0.6
	var ar := sin(_respira * 1.7)
	alvo[5] += ar * 1.1
	alvo[12] += ar * .8
	alvo[18] += ar * .8
	alvo[9] += olhar.x
	alvo[8] -= olhar.y
	if gesto:
		alvo = _gesticular(dt, alvo, v)
	if montado:
		for i in 8:
			alvo[23 + i] = [62.0, 34.0, 76.0, 4.0][i % 4]
		alvo[0] = sin(_respira * 9.0) * .03 * minf(vel_da_sela / 6.0, 1.0)
		alvo[2] = 4.0
	if gesto == "rolar":
		_pose = alvo
	else:
		if absf(_pose[2] - alvo[2]) > 180:
			_pose[2] -= 360.0 * signf(_pose[2] - alvo[2])
		_pose = Pose.mistura(_pose, alvo, 1.0 - exp(-dt * (22.0 if gesto else 12.0)))
	aplicar(_pose)

func _gesticular(dt: float, alvo: PackedFloat32Array, v: float) -> PackedFloat32Array:
	var g: Array = Pose.GESTOS[gesto]
	_t += dt * ritmo
	var k := clampf(_t / g[0], 0, 1)
	var p := Pose.gesto(gesto, k, _guarda if g[3] else alvo)
	if not g[3] and v > .4:                # andando, as pernas continuam o passo
		for i in range(23, 31):
			p[i] = alvo[i]
	if not _avisado and k >= g[1] and g[1] < 1:
		_avisado = true
		acertar.emit(gesto)
	if k >= 1.0 and not _prende:
		var nome := gesto
		gesto = ""
		terminou.emit(nome)
	return p

func aplicar(p: PackedFloat32Array) -> void:
	var e := esqueleto
	e.set_bone_pose_position(0, Vector3(0, .96 + p[0], p[1]))
	e.set_bone_pose_rotation(0, _q(p[2], p[3], p[4]))
	var t := _q(p[5] * .5, p[6] * .5, p[7] * .5)
	e.set_bone_pose_rotation(1, t)
	e.set_bone_pose_rotation(2, t)
	e.set_bone_pose_rotation(3, _q(p[8], p[9], p[10]))
	var no_chao := p[0] < -.3 or gesto in ["rolar", "cair"]
	for l in 2:
		var s := 1.0 if l == 0 else -1.0
		var o := 11 + l * 6
		var b := 4 + l * 3
		e.set_bone_pose_rotation(b, _membro(p[o], p[o + 1] * s) * Quaternion(Vector3.UP, deg_to_rad(p[o + 2] * s)))
		e.set_bone_pose_rotation(b + 1, _q(-p[o + 3], 0, 0))
		e.set_bone_pose_rotation(b + 2, _q(p[o + 4], 0, p[o + 5] * s))     # pulso positivo abaixa a ponta da arma
		var c := 23 + l * 4
		var q := 10 + l * 3
		e.set_bone_pose_rotation(q, _membro(p[c], p[c + 1] * s))
		e.set_bone_pose_rotation(q + 1, _q(p[c + 2], 0, 0))
		e.set_bone_pose_rotation(q + 2, _q(p[c + 3] if no_chao else p[c + 3] + p[c] - p[c + 2] - p[2], 0, 0))
	e.set_bone_pose_rotation(16, _q(p[31] + p[2] * .3, 0, 0))
	e.set_bone_pose_rotation(17, _q(p[32], 0, 0))
	if duas_maos and _maos.has("mao_d") and gesto not in ["cair", "rolar", "beber", "lancar", "erguer"]:
		_mao_na_haste()

## Leva a mao esquerda ate a haste: duas juntas, resolvidas por triangulo.
func _mao_na_haste() -> void:
	var e := esqueleto
	var arma: MeshInstance3D = _maos["mao_d"]
	var alvo := e.get_bone_global_pose(9) * arma.transform * pega_esquerda
	var ombro := e.get_bone_global_pose(4).origin
	var a := e.get_bone_rest(5).origin.length()
	var b := e.get_bone_rest(6).origin.length() + .05
	var d := alvo - ombro
	var c := clampf(d.length(), .12, a + b - .01)
	var dir := d.normalized()
	var ang := acos(clampf((a * a + c * c - b * b) / (2 * a * c), -1, 1))
	var eixo := dir.cross(Vector3(.6, -1, -.5)).normalized()
	var cotovelo := ombro + dir.rotated(eixo, ang) * a
	var pai := e.get_bone_global_pose(2).basis.get_rotation_quaternion()
	var q1 := Quaternion(e.get_bone_rest(5).origin.normalized(), (cotovelo - ombro).normalized())
	e.set_bone_pose_rotation(4, pai.inverse() * q1)
	var q2 := Quaternion(e.get_bone_rest(6).origin.normalized(), (ombro + dir * c - cotovelo).normalized())
	e.set_bone_pose_rotation(5, q1.inverse() * q2)

static func _membro(frente: float, lado: float) -> Quaternion:
	return Quaternion(Vector3.BACK, deg_to_rad(lado)) * Quaternion(Vector3.RIGHT, deg_to_rad(-frente))

static func _q(x: float, y: float, z: float) -> Quaternion:
	return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))
