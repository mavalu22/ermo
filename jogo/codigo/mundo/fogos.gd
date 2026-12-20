class_name Fogos
extends Node3D
## Lumes menores, Grandes Lumes, fogos de praca e fogueiras de acampamento: o que acende, ilumina e muda o mundo.

signal acendeu(tipo: String, nome: String, onde: Vector3)

const CUSTO := {lume_menor = 10.0, praca = 20.0, grande_lume = 0.0}
const PERTO := 2600.0

class Fogo:
	var tipo := ""                          ## lume_menor, grande_lume, praca, acampamento
	var id: Variant                         ## indice do lugar, regiao ou nome da vila
	var nome := ""
	var onde := Vector3.ZERO
	var regiao := 0
	var aceso := false
	var malha: MeshInstance3D
	var chama: GPUParticles3D
	var luz: OmniLight3D

var lista: Array[Fogo] = []
var mundo: Mundo
var estado: Estado
var _vez := 0.0
static var _proc: ParticleProcessMaterial
static var _brasa: Mesh

func abrir(m: Mundo, e: Estado) -> void:
	mundo = m
	estado = e
	for i in Dados.mundo.lugares.size():
		var l: Array = Dados.mundo.lugares[i]
		if l[2] not in ["lume_menor", "grande_lume", "acampamento"]:
			continue
		var f := Fogo.new()
		f.tipo = l[2]
		f.regiao = int(l[3])
		f.id = f.regiao if f.tipo == "grande_lume" else i
		f.onde = Vector3(l[0], m.altura(l[0], l[1]), l[1])
		f.aceso = f.tipo == "acampamento" or (e.grandes.has(f.id) if f.tipo == "grande_lume" else e.lumes.has(i))
		f.nome = {lume_menor = "Lume menor", grande_lume = NOMES_GRANDES[f.regiao], acampamento = "Fogueira"}[f.tipo]
		_montar(f)
	for p: Dictionary in Dados.mundo.povoados:
		var f := Fogo.new()
		f.tipo = "praca"
		f.id = p.n
		f.nome = "Fogo de praça de " + p.n
		f.regiao = int(p.r)
		var q: Array = p.praca
		var lado: float = minf(q[3], q[4]) * 0.30
		f.onde = Vector3(q[0] + cos(q[2]) * lado, 0, q[1] - sin(q[2]) * lado)
		f.onde.y = m.altura(f.onde.x, f.onde.z)
		f.aceso = p.t == "cidade" or e.vila(p.n) > Estado.ABANDONADA
		_montar(f)

## Na ordem das regioes do gerador.
const NOMES_GRANDES := ["Lume Velho", "Lume do Pinhal", "Lume do Cutelo", "Lume Rubro", "Lume da Cruz", "Lume do Farol", "Lume das Águas", "Lume da Sumaúma"]

func _montar(f: Fogo) -> void:
	if f.tipo != "acampamento":
		f.malha = MeshInstance3D.new()
		f.malha.mesh = load("res://gerado/malhas/%s_0.res" % ("lume_menor" if f.tipo == "praca" else f.tipo))
		f.malha.material_override = mundo.mat_fogo
		f.malha.position = f.onde
		if f.tipo == "praca":
			f.malha.scale = Vector3.ONE * 0.55
		f.malha.visibility_range_end = 14000.0 if f.tipo == "grande_lume" else 1600.0
		f.malha.set_instance_shader_parameter("aceso_fogo", 1.0 if f.aceso else 0.0)
		add_child(f.malha)
		if f.tipo != "praca":
			f.malha.create_trimesh_collision()
	lista.append(f)

func _altura_da_chama(f: Fogo) -> float:
	return {lume_menor = 4.6, grande_lume = 41.5, praca = 2.55, acampamento = 0.15}[f.tipo]

## Cria chama e luz so dos fogos acesos que estao perto.
func seguir(olho: Vector3, dt: float) -> void:
	_vez -= dt
	if _vez > 0.0:
		return
	_vez = 0.5
	for f in lista:
		var d := f.onde.distance_to(olho)
		var quer := f.aceso and d < (PERTO * 4.0 if f.tipo == "grande_lume" else 420.0)
		if quer and f.chama == null:
			_por_chama(f)
		elif not quer and f.chama:
			f.chama.queue_free()
			f.luz.queue_free()
			f.chama = null
			f.luz = null

func _por_chama(f: Fogo) -> void:
	if _proc == null:
		_proc = ParticleProcessMaterial.new()
		_proc.direction = Vector3.UP
		_proc.spread = 12.0
		_proc.initial_velocity_min = 0.9
		_proc.initial_velocity_max = 1.7
		_proc.gravity = Vector3(0, 1.1, 0)
		_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		_proc.emission_sphere_radius = 0.22
		_proc.angle_min = -180.0
		_proc.angle_max = 180.0
		var c := Curve.new()
		c.add_point(Vector2(0, .35))
		c.add_point(Vector2(.25, 1))
		c.add_point(Vector2(1, .05))
		var ct := CurveTexture.new()
		ct.curve = c
		_proc.scale_curve = ct
		var g := Gradient.new()
		g.set_color(0, Color(5.0, 3.0, 1.0, .9))
		g.add_point(.45, Color(3.4, 1.0, .15, .7))
		g.set_color(g.get_point_count() - 1, Color(.5, .08, .02, 0))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		gt.use_hdr = true
		_proc.color_ramp = gt
		var q := QuadMesh.new()
		q.size = Vector2(.62, .62)
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mt.vertex_color_use_as_albedo = true
		mt.disable_fog = true
		var rad := GradientTexture2D.new()
		rad.fill = GradientTexture2D.FILL_RADIAL
		rad.fill_from = Vector2(.5, .5)
		rad.fill_to = Vector2(1, .5)
		var rg := Gradient.new()
		rg.set_color(0, Color(1, 1, 1, 1))
		rg.set_color(1, Color(1, 1, 1, 0))
		rad.gradient = rg
		mt.albedo_texture = rad
		q.material = mt
		_brasa = q
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 0.85
	p.process_material = _proc
	p.draw_pass_1 = _brasa
	p.position = f.onde + Vector3.UP * _altura_da_chama(f)
	var e: float = {lume_menor = 1.5, grande_lume = 9.0, praca = 0.95, acampamento = 1.2}[f.tipo]
	p.scale = Vector3.ONE * e
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	add_child(p)
	f.chama = p
	f.luz = OmniLight3D.new()
	f.luz.light_color = Color("#ff9d4a")
	f.luz.omni_range = {lume_menor = 34.0, grande_lume = 130.0, praca = 24.0, acampamento = 16.0}[f.tipo]
	f.luz.light_energy = {lume_menor = 6.0, grande_lume = 26.0, praca = 5.0, acampamento = 4.0}[f.tipo]
	f.luz.position = p.position + Vector3.UP * 0.6
	f.luz.shadow_enabled = f.tipo == "praca" or f.tipo == "acampamento"
	add_child(f.luz)

func mais_perto(p: Vector3, longe := 5.0) -> Fogo:
	var melhor: Fogo = null
	var m := longe
	for f in lista:
		var d := Vector2(f.onde.x - p.x, f.onde.z - p.z).length() - (9.0 if f.tipo == "grande_lume" else 0.8)
		if d < m:
			m = d
			melhor = f
	return melhor

func da_vila(nome: String) -> Fogo:
	for f in lista:
		if f.tipo == "praca" and f.id == nome:
			return f
	return null

func custo(f: Fogo) -> float:
	return CUSTO.get(f.tipo, 0.0)

## Acende, se puder. Devolve falso quando falta oleo.
func acender(f: Fogo, ficha: Ficha, gasta := -1.0) -> bool:
	var q := custo(f) if gasta < 0.0 else gasta
	if f.aceso or ficha.oleo < q:
		return false
	ficha.oleo -= q
	f.aceso = true
	match f.tipo:
		"lume_menor":
			estado.lumes[f.id] = true
		"grande_lume":
			estado.grandes[f.id] = true
			for p: Dictionary in Dados.mundo.povoados:
				if int(p.r) == f.regiao and p.t != "cidade" and estado.vila(p.n) == Estado.ABANDONADA:
					estado.vilas[p.n] = Estado.ACESA
					for o in lista:
						if o.tipo == "praca" and o.id == p.n:
							o.aceso = true
							o.malha.set_instance_shader_parameter("aceso_fogo", 1.0)
		"praca":
			estado.vilas[f.id] = Estado.ACESA
	f.malha.set_instance_shader_parameter("aceso_fogo", 1.0)
	_vez = 0.0
	mundo.rever_luzes(estado)
	acendeu.emit(f.tipo, f.nome, f.onde)
	return true

## Descansar junto ao fogo: enche tudo; na praca, o oleo so vai ate a metade.
func descansar(f: Fogo, ficha: Ficha) -> void:
	ficha.encher()
	ficha.oleo = maxf(ficha.oleo, ficha.reservatorio() * (0.5 if f.tipo == "praca" else 1.0))
	ficha.esquecimento = 0.0
	estado.ultimo_fogo = f.onde + Vector3(2.4, 0.2, 2.4)
