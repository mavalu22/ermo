class_name Criatura
extends CharacterBody3D
## Uma criatura: percebe, persegue, espera a vez, avisa, golpeia, abre a guarda e cai.

signal morreu_uma(c: Criatura)
signal apanhou(c: Criatura, dano: float, critico: bool)

enum {PARADA, DESCONFIADA, PERSEGUE, RODEIA, GOLPEIA, APANHOU, ABERTA, VOLTA, MORTA}

const VEZES := 2                            ## quantas atacam de perto ao mesmo tempo
static var _na_vez := {}                    ## criatura -> segundos ate devolver a vez (INF enquanto golpeia)

var especie := ""
var dados: Dictionary
var nivel := 1
var vida := 1.0
var vida_max := 1.0
var postura := 40.0
var postura_max := 40.0
var efeitos := Efeitos.new()
var boneco: Boneco
var estado := PARADA
var morta := false
var raio := 0.35
var casa := Vector3.ZERO                    ## de onde nao se afasta mais do que 40 m
var viu := false
var dano_mult := 1.0
var na_candeia := false                     ## dentro do alcance da candeia: quem diz e o Breu
var _jog: Jogador
var _t := 0.0
var _golpe: Dictionary
var _esperas := {}
var _bateu := false
var _sem_ver := 0.0
var _postura_espera := 0.0
var _piscar := 0.0
var _rumo := 0.0
var _lado := 1.0
var _anda := Vector3.ZERO
var _sorte := RandomNumberGenerator.new()

func _init(qual := "sem_nome", n := 1) -> void:
	especie = qual
	dados = Especies.LISTA[qual]
	nivel = n
	vida_max = Especies.vida(dados.faixa, n)
	vida = vida_max
	postura_max = Especies.FAIXAS[dados.faixa].postura
	postura = postura_max
	raio = dados.raio
	efeitos.faixa = "chefe" if dados.faixa in ["chefe", "grande"] else dados.faixa
	_lado = 1.0 if randf() < .5 else -1.0

func _ready() -> void:
	add_to_group("criaturas")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	floor_snap_length = 0.35
	var c := CollisionShape3D.new()
	var f := CapsuleShape3D.new()
	f.radius = raio
	f.height = 1.75
	c.shape = f
	c.position.y = 0.875
	add_child(c)
	boneco = Boneco.new(dados.modelo)
	if dados.arma:
		boneco.segurar("mao_d", dados.arma)
	boneco.cores(Color(dados.cores[0]), Color(dados.cores[1]), Color("#8f8d88") if dados.natureza == "esquecido" else Color(Boneco.PELES[randi() % 6]))
	boneco.guarda = dados.guarda
	add_child(boneco)
	casa = global_position
	_rumo = rotation.y
	boneco.rotation.y = _rumo

func _exit_tree() -> void:
	_na_vez.erase(self)

func _physics_process(dt: float) -> void:
	passo(dt)

func passo(dt: float) -> void:
	_t += dt
	for g: String in _esperas.keys():
		_esperas[g] -= dt
	if not morta:
		_tempo_passa(dt)
	if not is_instance_valid(_jog):
		_jog = get_tree().get_first_node_in_group("jogador") as Jogador
	_anda = Vector3.ZERO
	if not morta and _jog:
		_pensar(dt)
	var y := velocity.y - 18.0 * dt
	if is_on_floor():
		y = maxf(y, -1.0)
	_anda *= efeitos.velocidade()
	var plano := Vector3(velocity.x, 0, velocity.z).move_toward(_anda, dt * 16.0)
	velocity = Vector3(plano.x, y, plano.z)
	if not morta:
		move_and_slide()
	boneco.rotation.y = lerp_angle(boneco.rotation.y, _rumo, 1.0 - exp(-dt * (3.0 if estado == GOLPEIA else 7.0)))
	boneco.vel = plano.rotated(Vector3.UP, -boneco.rotation.y) if estado not in [GOLPEIA, ABERTA, MORTA] else Vector3.ZERO
	if _piscar > 0.0:
		_piscar = maxf(0.0, _piscar - dt * 7.0)
		boneco.efeito("golpe", _piscar)

# ---------------------------------------------------------------- cabeca
func _pensar(dt: float) -> void:
	var d := _jog.global_position - global_position
	var longe := Vector2(d.x, d.z).length()
	var ve := _percebe(longe, d)
	_sem_ver = 0.0 if ve else _sem_ver + dt
	match estado:
		PARADA:
			if ve:
				_mudar(DESCONFIADA)
		DESCONFIADA:
			_encarar(d)
			if not ve and _sem_ver > 0.3:
				_mudar(PARADA)
			elif _t > 2.0 or longe < 4.0 or viu:
				acordar()
		PERSEGUE, RODEIA:
			if _jog.estado == Jogador.MORTO or _sem_ver > 10.0 or global_position.distance_to(casa) > 40.0:
				_devolver_vez()
				_mudar(VOLTA)
				return
			_encarar(d)
			_aproximar(d, longe)
		GOLPEIA:
			_golpeando(d, longe)
		APANHOU:
			if boneco.gesto != "apanhar":
				_mudar(PERSEGUE)
		ABERTA:
			if not efeitos.tem("Aberto"):
				postura = postura_max
				boneco.parar_gesto()
				_mudar(PERSEGUE)
		VOLTA:
			var c := casa - global_position
			c.y = 0
			if c.length() < 1.0:
				vida = vida_max
				viu = false
				_mudar(PARADA)
			else:
				_rumo = atan2(-c.x, -c.z)
				_anda = c.normalized() * dados.passo
				if ve and longe < 12.0 and _t > 3.0:
					acordar()

func _mudar(e: int) -> void:
	estado = e
	_t = 0.0

func acordar() -> void:
	if morta or estado in [GOLPEIA, ABERTA, APANHOU]:
		viu = true
		return
	viu = true
	_mudar(PERSEGUE)

## Esquecido e Assombro sentem a luz; bicho e gente enxergam num leque e ouvem.
func _percebe(longe: float, d: Vector3) -> bool:
	if _jog.estado == Jogador.MORTO:
		return false
	if dados.natureza in ["esquecido", "assombro"]:
		return longe < _jog.ficha.alcance_da_luz() * 2.5
	var frente := Vector3(-sin(_rumo), 0, -cos(_rumo))
	var v := Vector2(_jog.velocity.x, _jog.velocity.z).length()
	var ouve := 2.0 if _jog.comando.abaixar else 18.0 if v > 5.0 else 6.0 if v > 0.5 else 1.5
	if longe < ouve or viu and longe < 34.0:
		return true
	return longe < (30.0 if dados.natureza == "gente" else 25.0) and frente.dot(Vector3(d.x, 0, d.z).normalized()) > 0.5

func _encarar(d: Vector3) -> void:
	_rumo = atan2(-d.x, -d.z)

func _aproximar(d: Vector3, longe: float) -> void:
	var dir := Vector3(d.x, 0, d.z).normalized()
	var g := _escolher_golpe(longe)
	if not g.is_empty() and _pedir_vez():
		_comecar(g)
		return
	var tem_vez := _na_vez.has(self) or _livres() > 0
	var quer := 1.2 if tem_vez else 4.2
	var rapido: float = dados.corrida if longe > 5.0 else dados.passo
	if longe > quer + 0.3:
		_anda = dir * rapido
	elif longe < quer - 0.5:
		_anda = -dir * dados.passo * 0.7
	if longe < 7.0 and not tem_vez:
		_anda += dir.cross(Vector3.UP) * _lado * dados.passo * 0.8
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):      # nao se amontoam
		if c == self or c.morta:
			continue
		var s := global_position - c.global_position
		s.y = 0
		if s.length() < 1.3 and s.length() > 0.01:
			_anda += s.normalized() * (1.3 - s.length()) * 2.2

func _escolher_golpe(longe: float) -> Dictionary:
	var bons := []
	for g: Dictionary in dados.golpes:
		if longe <= g.perto + raio and _esperas.get(g.nome, 0.0) <= 0.0 and not (g.forte and _atras_da_camera()):
			bons.append(g)
	return bons[_sorte.randi() % bons.size()] if not bons.is_empty() else {}

## Quem esta atras da camera nao comeca golpe forte.
func _atras_da_camera() -> bool:
	if _jog.camera == null:
		return false
	var d := global_position - _jog.camera.camera.global_position
	return _jog.camera.frente().dot(d.normalized()) < -0.1

# ---------------------------------------------------------------- vez de atacar
static func _livres() -> int:
	return VEZES - _na_vez.size()

func _pedir_vez() -> bool:
	if _na_vez.has(self):
		return _na_vez[self] == INF or _na_vez[self] <= 0.0
	if _livres() <= 0:
		return false
	_na_vez[self] = INF
	return true

func _devolver_vez() -> void:
	_na_vez.erase(self)

# ---------------------------------------------------------------- golpear
func _comecar(g: Dictionary) -> void:
	_golpe = g
	_bateu = false
	_mudar(GOLPEIA)
	boneco.ritmo = 1.0
	boneco.tocar(g.gesto)

func _golpeando(d: Vector3, longe: float) -> void:
	if boneco.gesto != _golpe.gesto:
		_esperas[_golpe.nome] = _golpe.espera
		_devolver_vez()
		_mudar(PERSEGUE)
		return
	var g: Array = Pose.GESTOS[_golpe.gesto]
	var k := boneco.momento()
	if k < g[1] * 0.75:
		_encarar(d)                         # ate pouco antes do golpe ainda acompanha quem ataca
	elif k < g[2] and longe > 1.0:
		_anda = Vector3(-sin(_rumo), 0, -cos(_rumo)) * _golpe.avanco / maxf((g[2] - g[1] * 0.75) * g[0], 0.05)
	if k >= g[1] and k <= g[2] and not _bateu:
		var f := Vector2(-sin(boneco.rotation.y), -cos(boneco.rotation.y))
		if longe <= _golpe.alcance and absf(rad_to_deg(f.angle_to(Vector2(d.x, d.z)))) <= _golpe.arco * 0.5:
			_bateu = true
			_jog.receber({de = self, dano = dano_do_golpe(_golpe), tipo = _golpe.tipo, forte = _golpe.forte, agarrao = _golpe.get("agarrao", false), nome = _golpe.nome})

func dano_do_golpe(g: Dictionary) -> float:
	return Especies.golpe(dados.faixa, nivel) * (1.0 if g.forte else 0.6) * dano_mult * (1.0 + efeitos.dano_causado())

## Verdadeiro enquanto avisa um golpe forte: a tela e o som usam.
func avisando() -> bool:
	return estado == GOLPEIA and boneco.momento() < Pose.GESTOS[_golpe.gesto][1]

# ---------------------------------------------------------------- apanhar
func receber(g: Dictionary) -> Dictionary:
	if morta:
		return {dano = 0.0, critico = false}
	var tipo: String = g.tipo
	var mult := 1.5 if tipo in dados.fraco else 0.5 if tipo in dados.resiste else 1.0
	if na_candeia and dados.natureza in ["esquecido", "assombro"]:
		mult *= 1.2
	var critico := false
	var de: Node3D = g.get("de")
	if efeitos.tem("Aberto"):
		mult *= 2.5
		critico = true
		efeitos.tirar("Aberto")
	else:
		var costas := false
		if de and not viu:
			var f := Vector3(-sin(boneco.rotation.y), 0, -cos(boneco.rotation.y))
			costas = f.dot((global_position - de.global_position).normalized()) > 0.35
		if costas or randf() < g.get("critico", 0.0):
			mult *= 1.5
			critico = true
	var d: float = g.dano * mult * efeitos.dano_recebido(tipo)
	if tipo == "corte" and g.has("golpe"):
		d += efeitos.sangrar((0.2 if g.familia == "machado" else 0.125) * (2.0 if g.golpe != "leve" else 1.0)) * vida_max
	vida -= d
	_piscar = 1.0
	apanhou.emit(self, d, critico)
	if vida <= 0.0:
		_morrer()
		return {dano = d, critico = critico}
	perder_postura(g.get("postura", 0.0), de)
	acordar()
	if estado not in [ABERTA, GOLPEIA] and dados.faixa == "comum" or estado == GOLPEIA and g.get("golpe", "leve") != "leve" and dados.faixa == "comum":
		_interromper()
		_mudar(APANHOU)
		boneco.ritmo = 1.0
		boneco.tocar("apanhar")
		if de:
			velocity = (global_position - de.global_position).normalized() * (2.0 if g.golpe == "leve" else 4.0)
	return {dano = d, critico = critico}

func perder_postura(q: float, _de: Node3D = null) -> void:
	if morta or efeitos.tem("Aberto"):
		return
	postura -= q
	_postura_espera = 3.0
	if postura <= 0.0:
		postura = 0.0
		_interromper()
		efeitos.aplicar("Aberto")
		_mudar(ABERTA)
		boneco.ritmo = 1.0
		boneco.tocar("aberto", true)

func _interromper() -> void:
	if estado == GOLPEIA:
		_esperas[_golpe.nome] = _golpe.espera
	_devolver_vez()

func _tempo_passa(dt: float) -> void:
	_postura_espera -= dt
	if _postura_espera <= 0.0 and estado != ABERTA:
		postura = minf(postura_max, postura + 10.0 * dt)
	var d := efeitos.passar(dt, vida_max)
	if d > 0.0:
		vida -= d
		if vida <= 0.0:
			_morrer()

func _morrer() -> void:
	vida = 0.0
	morta = true
	_interromper()
	_mudar(MORTA)
	collision_layer = 0
	collision_mask = 1
	boneco.ritmo = 1.0
	boneco.tocar("cair" if dados.natureza != "esquecido" else "aberto", true)
	morreu_uma.emit(self)
	if not is_inside_tree():
		return
	var t := create_tween()
	if dados.natureza == "esquecido":
		t.tween_method(func(v: float) -> void: boneco.efeito("cinza", v), 0.01, 1.0, 2.2).set_delay(0.25)
	else:
		t.tween_interval(20.0)
		t.tween_method(func(v: float) -> void: boneco.position.y = -v, 0.0, 0.6, 2.0)
	t.tween_callback(queue_free)
