class_name Criatura
extends CharacterBody3D
## Uma criatura: percebe, persegue, espera a vez, avisa, golpeia, abre a guarda, foge ou cai.
## Cada especie com jeito proprio herda daqui e muda `_aproximar`, `_golpeando` ou `_parada`.

signal morreu_uma(c: Criatura)
signal foi_embora(c: Criatura)              ## fugiu ou foi poupada: rende a experiencia inteira
signal apanhou(c: Criatura, dano: float, critico: bool)

enum {PARADA, DESCONFIADA, PERSEGUE, RODEIA, GOLPEIA, APANHOU, ABERTA, VOLTA, MORTA, INVESTE, FOGE, RENDIDA, CENA}

static var vezes := 2                       ## quantas atacam de perto ao mesmo tempo (muda com a dificuldade)
static var aviso := 1.0                     ## quanto dura o aviso dos golpes
static var mundo: Estado                    ## para saber onde ha luz forte; vazio nos testes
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
var altura := 1.75
var voa := false
var casa := Vector3.ZERO                    ## de onde nao se afasta mais do que `corda`
var corda := 40.0
var viu := false
var viu_quem_matou := true                  ## falso quando caiu sem perceber o jogador
var dano_mult := 1.0
var na_candeia := false                     ## dentro do alcance da candeia: quem diz e o Breu
var grupo: Array = []                       ## quem nasceu junto acorda junto
var flechas := 0                            ## flechas presas no corpo
var bloqueando := false
var mansa := false                          ## nao ataca se nao apanhar
var de_missao := false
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
var _investida := {}                        ## {dir, resta, vel}
var _luz_vez := 0.0
var _barrada := false
var _dentro_da_luz := false
var _demora := 0.0                          ## Passo de Onca: segundos a mais para perceber
var _foge_por := 4.0
var _foge_de_vez := false
var _presa := 0.0
var _contorna := 0.0

func _init(qual := "sem_nome", n := 1) -> void:
	especie = qual
	dados = Especies.LISTA[qual]
	nivel = n
	vida_max = Especies.vida(dados.faixa, n) * Especies.vida_mult
	vida = vida_max
	postura_max = Especies.FAIXAS[dados.faixa].postura
	postura = postura_max
	raio = dados.raio
	altura = dados.get("altura", 1.75)
	voa = dados.get("voa", false)
	efeitos.faixa = "chefe" if dados.faixa in ["chefe", "grande"] else dados.faixa
	_lado = 1.0 if randf() < .5 else -1.0

func _ready() -> void:
	add_to_group("criaturas")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(52)
	var c := CollisionShape3D.new()
	if altura > raio * 2.2:
		var f := CapsuleShape3D.new()
		f.radius = raio
		f.height = altura
		c.shape = f
		c.position.y = altura * 0.5
	else:
		var f := SphereShape3D.new()
		f.radius = raio
		c.shape = f
		c.position.y = raio
	add_child(c)
	boneco = _corpo()
	boneco.cores(Color(dados.cores[0]), Color(dados.cores[1]), Color(dados.cores[2]) if dados.cores.size() > 2 else Color("#8f8d88") if dados.natureza == "esquecido" else Color(Boneco.PELES[randi() % 6]))
	boneco.guarda = dados.guarda
	boneco.scale = Vector3.ONE * dados.get("escala", 1.0)
	add_child(boneco)
	casa = global_position
	_rumo = rotation.y
	boneco.rotation.y = _rumo

func _corpo() -> Boneco:
	if Especies.tem_bicho(dados.modelo):
		return Bicho.new(dados.modelo)
	var b := Boneco.new(dados.modelo)
	if dados.arma:
		b.segurar("mao_d", dados.arma)
	return b

func _exit_tree() -> void:
	_na_vez.erase(self)

func _physics_process(dt: float) -> void:
	passo(dt)

func do_breu() -> bool:
	return dados.natureza in ["esquecido", "assombro"]

func nao_age() -> bool:
	return efeitos.tem("Ofuscado") or efeitos.tem("Dormindo") or efeitos.tem("Caido") or efeitos.tem("Manso")

func passo(dt: float) -> void:
	_t += dt
	for g: String in _esperas.keys():
		_esperas[g] -= dt
	if not morta:
		_tempo_passa(dt)
	if not is_instance_valid(_jog):
		_jog = get_tree().get_first_node_in_group("jogador") as Jogador
	_anda = Vector3.ZERO
	if not morta and _jog and estado != CENA:
		if efeitos.tem("Assombrado") and dados.faixa == "comum" and estado != FOGE:
			fugir(4.0)
		if nao_age() and estado not in [ABERTA, MORTA]:
			_parar_por_efeito()
		else:
			_pensar(dt)
			if do_breu():
				_respeitar_a_luz(dt)
	var y := velocity.y - 18.0 * dt
	if is_on_floor():
		y = maxf(y, -1.0)
	_desviar(dt)
	_anda *= efeitos.velocidade()
	var plano := Vector3(velocity.x, 0, velocity.z).move_toward(_anda, dt * (26.0 if estado == INVESTE else 16.0))
	velocity = Vector3(plano.x, y, plano.z)
	if not morta:
		move_and_slide()
	boneco.rotation.y = lerp_angle(boneco.rotation.y, _rumo, 1.0 - exp(-dt * (3.0 if estado == GOLPEIA else 7.0)))
	boneco.vel = plano.rotated(Vector3.UP, -boneco.rotation.y) if estado not in [GOLPEIA, ABERTA, MORTA] else Vector3.ZERO
	if _piscar > 0.0:
		_piscar = maxf(0.0, _piscar - dt * 7.0)
		boneco.efeito("golpe", _piscar)

## Quem quer andar e nao sai do lugar esta contra uma pedra ou parede: contorna por um lado, depois pelo outro.
func _desviar(dt: float) -> void:
	if estado in [INVESTE, GOLPEIA, CENA] or _anda.length() < 0.8 or morta:
		_presa = 0.0
		return
	if _contorna > 0.0:
		_contorna -= dt
		_anda = _anda.rotated(Vector3.UP, 1.35 * _lado)
		return
	_presa = _presa + dt if Vector2(velocity.x, velocity.z).length() < _anda.length() * 0.35 and is_on_wall() else 0.0
	if _presa > 0.35:
		_presa = 0.0
		_contorna = 1.5
		_lado = -_lado

func _parar_por_efeito() -> void:
	if estado in [GOLPEIA, INVESTE]:
		_interromper()
		boneco.parar_gesto()
		_mudar(PERSEGUE if viu else PARADA)
	_na_vez.erase(self)

# ---------------------------------------------------------------- cabeca
func _pensar(dt: float) -> void:
	var d := _jog.global_position - global_position
	var longe := Vector2(d.x, d.z).length()
	var ve := _percebe(longe, d)
	_sem_ver = 0.0 if ve else _sem_ver + dt
	match estado:
		PARADA:
			_parada(d, longe, ve, dt)
		DESCONFIADA:
			_encarar(d)
			if not ve and _sem_ver > 0.3:
				_mudar(PARADA)
			elif _t > 2.0 + _demora or longe < 4.0 and _demora <= 0.0 or viu:
				acordar()
		PERSEGUE, RODEIA:
			if _jog.estado == Jogador.MORTO or _sem_ver > 10.0 or global_position.distance_to(casa) > corda:
				_devolver_vez()
				_mudar(VOLTA)
				return
			var isca := Zonas.isca(global_position) if do_breu() and dados.faixa in ["comum", "forte"] else null
			if isca and (isca.tipo == "isca" or dados.get("segue_luz", false)):
				var l := isca.a - global_position
				_devolver_vez()
				_encarar(l)
				if Vector2(l.x, l.z).length() > 1.2:
					_anda = Vector3(l.x, 0, l.z).normalized() * dados.passo
				return
			_encarar(d)
			_aproximar(d, longe)
		GOLPEIA:
			_golpeando(d, longe)
		INVESTE:
			_investindo(d, longe, dt)
		APANHOU:
			if boneco.gesto not in ["apanhar", "aparar"]:
				_mudar(PERSEGUE)
		ABERTA:
			if not efeitos.tem("Aberto"):
				postura = postura_max
				boneco.parar_gesto()
				_mudar(PERSEGUE)
		FOGE:
			_fugindo()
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

func _fugindo() -> void:
	var f := global_position - _jog.global_position
	f.y = 0
	_rumo = atan2(-f.x, -f.z)
	_anda = f.normalized() * dados.corrida * 1.1
	if _t <= _foge_por:
		return
	if not _foge_de_vez:
		_mudar(PERSEGUE)
	elif f.length() > 30.0 or _t > 9.0:
		_sumir()

## O que faz enquanto nao percebeu ninguem.
func _parada(_d: Vector3, _longe: float, ve: bool, _dt: float) -> void:
	if ve and not mansa:
		_demora = Habilidades.valor(_jog.ficha, "Passo de Onça", [1.0, 1.5, 2.0]) if _jog.comando.abaixar else 0.0
		_mudar(DESCONFIADA)

func _mudar(e: int) -> void:
	estado = e
	_t = 0.0

func acordar(chama := true) -> void:
	if morta or estado in [RENDIDA, CENA, FOGE]:
		return
	efeitos.tirar("Manso")
	mansa = false
	if chama and not viu:
		for c: Variant in grupo:
			if is_instance_valid(c) and c != self and not c.viu:
				c.acordar(false)
	viu = true
	if estado in [GOLPEIA, ABERTA, APANHOU, INVESTE]:
		return
	_mudar(PERSEGUE)

## Esquecido e Assombro sentem a luz; bicho e gente enxergam num leque e ouvem.
func _percebe(longe: float, d: Vector3) -> bool:
	if _jog.estado == Jogador.MORTO or mansa and not viu:
		return false
	var ab := _jog.acoes.abafada
	var terco := 1.0 / 3.0 if ab and (dados.natureza != "bicho" or _jog.ficha.classe == "mateiro") else 1.0
	if do_breu():
		return longe < _jog.ficha.alcance_da_luz() * 2.5 * terco * (1.5 if _jog.acoes.em_punho else 1.0)
	var frente := Vector3(-sin(_rumo), 0, -cos(_rumo))
	var v := Vector2(_jog.velocity.x, _jog.velocity.z).length()
	var ouve := 18.0 if v > 5.0 else 6.0 if v > 0.5 else 1.5
	if _jog.comando.abaixar:
		ouve = 1.0 if Habilidades.grau(_jog.ficha, "Passo de Onça") > 0 else 2.0
	if Acoes.chove():
		ouve *= 0.5
	if longe < ouve or viu and longe < 34.0:
		return true
	var vista := 30.0 if dados.natureza == "gente" else 25.0
	if mundo != null and mundo.noite():
		vista = 45.0 if dados.natureza == "gente" and not ab else 15.0
	return longe < vista * terco and frente.dot(Vector3(d.x, 0, d.z).normalized()) > 0.5

func perder_rastro() -> void:
	if estado in [PERSEGUE, RODEIA, DESCONFIADA]:
		_devolver_vez()
		viu = false
		_mudar(VOLTA)

func _encarar(d: Vector3) -> void:
	_rumo = atan2(-d.x, -d.z)

## Lume e fogo de praca barram todos os do Breu. A luz que o jogador faz barra os comuns e ofusca os fortes.
func _respeitar_a_luz(dt: float) -> void:
	_luz_vez -= dt
	var dir := _anda.normalized()
	if _luz_vez <= 0.0:
		_luz_vez = 0.15
		var aqui := Vector2(global_position.x, global_position.z)
		var ali := aqui + Vector2(dir.x, dir.z) * 1.4
		_dentro_da_luz = mundo != null and Graus.luz_forte(aqui, mundo)
		_barrada = mundo != null and Graus.luz_forte(ali, mundo) or dados.faixa == "comum" and Zonas.abrigo(global_position + dir * 1.2) and not Zonas.abrigo(global_position)
		if dados.faixa == "forte" and Zonas.abrigo(global_position) and _esperas.get("abrigo", 0.0) <= 0.0:
			_esperas["abrigo"] = 6.0
			efeitos.aplicar("Ofuscado", 0.0, 1.0)
	if de_missao or estado == FOGE:
		return
	if _dentro_da_luz:
		var f := global_position - _jog.global_position
		_anda = Vector3(f.x, 0, f.z).normalized() * dados.corrida
	elif _barrada:
		_anda = dir.cross(Vector3.UP) * _lado * dados.passo * 0.5

func _aproximar(d: Vector3, longe: float) -> void:
	var dir := Vector3(d.x, 0, d.z).normalized()
	var g := _escolher_golpe(longe)
	if not g.is_empty() and _pedir_vez():
		_comecar(g)
		return
	var tem_vez := _na_vez.has(self) or _livres() > 0
	var quer: float = dados.get("para", 1.2) if tem_vez else 4.2
	if _sobra_na_luta():
		quer = 13.0
	var rapido: float = dados.corrida if longe > 5.0 else dados.passo
	if longe > quer + 0.3:
		_anda = dir * rapido
	elif longe < quer - 0.5:
		_anda = -dir * dados.passo * 0.7
	if longe < 7.0 and not tem_vez:
		_anda += dir.cross(Vector3.UP) * _lado * dados.passo * 0.8
	_nao_amontoar()

func _nao_amontoar() -> void:
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c == self or c.morta:
			continue
		var s := global_position - c.global_position
		s.y = 0
		var folga := 0.6 + raio + c.raio
		if s.length() < folga and s.length() > 0.01:
			_anda += s.normalized() * (folga - s.length()) * 2.2

## So seis entram na mesma luta; o resto espera longe.
func _sobra_na_luta() -> bool:
	var eu := global_position.distance_squared_to(_jog.global_position)
	var n := 0
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c != self and not c.morta and c.viu and c.global_position.distance_squared_to(_jog.global_position) < eu:
			n += 1
	return n >= 6

func _escolher_golpe(longe: float) -> Dictionary:
	var bons := []
	for g: Dictionary in dados.golpes:
		if longe <= g.perto + raio and longe >= g.get("minimo", 0.0) and _esperas.get(g.nome, 0.0) <= 0.0 and not (g.forte and _atras_da_camera()) and _serve(g):
			bons.append(g)
	return bons[_sorte.randi() % bons.size()] if not bons.is_empty() else {}

func _serve(_g: Dictionary) -> bool:
	return true

## Quem esta atras da camera nao comeca golpe forte.
func _atras_da_camera() -> bool:
	if _jog.camera == null:
		return false
	var d := global_position - _jog.camera.camera.global_position
	return _jog.camera.frente().dot(d.normalized()) < -0.1

# ---------------------------------------------------------------- vez de atacar
static func _livres() -> int:
	return vezes - _na_vez.size()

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
	bloqueando = false
	_mudar(GOLPEIA)
	boneco.ritmo = 1.0 / aviso
	boneco.tocar(g.gesto)

func _golpeando(d: Vector3, longe: float) -> void:
	if boneco.gesto != _golpe.gesto:
		_esperas[_golpe.nome] = _golpe.espera
		if _golpe.has("investe") and not _bateu:
			_investir(d)
			return
		_devolver_vez()
		_mudar(PERSEGUE)
		return
	var g := boneco.tempos(_golpe.gesto)
	var k := boneco.momento()
	if _golpe.has("investe"):
		_encarar(d)
		return
	if k >= g[1]:
		boneco.ritmo = 1.0                  # so o aviso estica com a dificuldade
	if k < g[1] * 0.75:
		_encarar(d)                         # ate pouco antes do golpe ainda acompanha quem ataca
	elif k < g[2] and (longe > 1.0 or _golpe.get("salta", false)):
		_anda = Vector3(-sin(_rumo), 0, -cos(_rumo)) * _golpe.avanco / maxf((g[2] - g[1] * 0.75) * g[0], 0.05)
	if k >= g[1] and k <= g[2] and not _bateu and _alcanca(d, longe):
		_bateu = true
		_bater()

func _alcanca(d: Vector3, longe: float) -> bool:
	if absf(d.y) > altura + 0.6:
		return false
	var f := Vector2(-sin(boneco.rotation.y), -cos(boneco.rotation.y))
	return longe <= _golpe.alcance + raio and (_golpe.arco >= 360 or absf(rad_to_deg(f.angle_to(Vector2(d.x, d.z)))) <= _golpe.arco * 0.5)

func _bater() -> String:
	if _golpe.get("so_efeito", false):
		if _jog.estado == Jogador.ESQUIVA:
			return "esquivou"
		for e: String in _golpe.deixa:
			_jog.efeitos.aplicar(e)
		return "efeito"
	var r := _jog.receber({de = self, dano = dano_do_golpe(_golpe), tipo = _golpe.tipo, forte = _golpe.forte, agarrao = _golpe.get("agarrao", false), nome = _golpe.nome})
	if r == "acertou":
		for e: String in _golpe.get("deixa", []):
			_jog.efeitos.aplicar(e, dano_do_golpe(_golpe) * 0.5 if e == "Queimando" else 0.0)
	return r

func dano_do_golpe(g: Dictionary) -> float:
	return Especies.golpe(dados.faixa, nivel) * (1.0 if g.forte else 0.6) * dano_mult * (1.0 + efeitos.dano_causado())

## Corre em linha reta ate bater em alguem, numa parede ou acabar o folego.
func _investir(d: Vector3) -> void:
	_encarar(d)
	_investida = {dir = Vector3(d.x, 0, d.z).normalized(), resta = _golpe.investe, vel = _golpe.vel}
	_mudar(INVESTE)

func _investindo(d: Vector3, longe: float, dt: float) -> void:
	_anda = _investida.dir * _investida.vel
	_rumo = atan2(-_investida.dir.x, -_investida.dir.z)
	_investida.resta -= Vector2(velocity.x, velocity.z).length() * dt
	if not _bateu and longe < _golpe.alcance + raio and absf(d.y) < altura + 0.5:
		_bateu = true
		_acertou_na_corrida(_bater())
	var parede := false
	if is_on_wall() and _t > 0.25 and get_wall_normal().dot(_investida.dir) < -0.6:
		var q := get_last_slide_collision()
		parede = q != null and not q.get_collider() is CharacterBody3D
	if _investida.resta <= 0.0 or parede or _t > 6.0:
		_fim_da_corrida(parede)

func _acertou_na_corrida(_r: String) -> void:
	_investida.resta = minf(_investida.resta, 2.0)

func _fim_da_corrida(parede: bool) -> void:
	_devolver_vez()
	_esperas[_golpe.nome] = _golpe.espera
	_mudar(PERSEGUE)
	efeitos.aplicar("Caido", 0.0, 1.6 if parede else _golpe.get("recupera", 0.7))

## Verdadeiro enquanto avisa um golpe forte: a tela e o som usam.
func avisando() -> bool:
	return estado == GOLPEIA and (_golpe.has("investe") or boneco.momento() < boneco.tempos(_golpe.gesto)[1])

## Quanto do aviso ja passou, de 0 a 1.
func aviso_em() -> float:
	if estado != GOLPEIA:
		return 0.0
	return boneco.momento() if _golpe.has("investe") else clampf(boneco.momento() / boneco.tempos(_golpe.gesto)[1], 0, 1)

# ---------------------------------------------------------------- apanhar
func receber(g: Dictionary) -> Dictionary:
	if morta or estado == CENA:
		return {dano = 0.0, critico = false}
	var tipo: String = g.tipo
	var mult := 1.5 if tipo in dados.fraco else 0.5 if tipo in dados.resiste else 1.0
	if na_candeia and do_breu():
		mult *= 1.2
	var critico := false
	var de: Node3D = g.get("de")
	if bloqueando and g.get("golpe", "") == "leve" and estado in [PERSEGUE, RODEIA] and de and Vector3(-sin(boneco.rotation.y), 0, -cos(boneco.rotation.y)).dot((de.global_position - global_position).normalized()) > 0.2:
		perder_postura(g.get("postura", 0.0) * 0.5, de)
		if estado != ABERTA:
			boneco.tocar("aparar")
		return {dano = 0.0, critico = false, bloqueou = true}
	var aproveitou := efeitos.tem("Aberto")
	if aproveitou:
		mult *= 2.5
		critico = true
		efeitos.tirar("Aberto")
	else:
		var costas := efeitos.tem("Dormindo")
		if de and not viu:
			var f := Vector3(-sin(boneco.rotation.y), 0, -cos(boneco.rotation.y))
			costas = costas or f.dot((global_position - de.global_position).normalized()) > 0.35 or (de is Jogador and de.acoes.abafada and de.ficha.classe == "mateiro")
		if costas or randf() < g.get("critico", 0.0):
			mult *= 1.5
			critico = true
	viu_quem_matou = viu
	efeitos.tirar("Dormindo")
	efeitos.tirar("Manso")
	var d: float = g.dano * mult * efeitos.dano_recebido(tipo)
	if tipo == "corte" and g.has("golpe"):
		d += efeitos.sangrar((0.2 if g.familia == "machado" else 0.125) * (2.0 if g.golpe != "leve" else 1.0)) * vida_max
	vida -= d
	_piscar = 1.0
	apanhou.emit(self, d, critico)
	if vida <= 0.0:
		_vida_acabou()
		return {dano = d, critico = critico}
	if aproveitou:                          # o golpe que aproveita a abertura nao abre outra
		postura = postura_max
	else:
		perder_postura(g.get("postura", 0.0), de)
	acordar()
	_reagir(g, de)
	_quer_fugir()
	return {dano = d, critico = critico}

func _vida_acabou() -> void:
	_morrer()

func _reagir(g: Dictionary, de: Node3D) -> void:
	if dados.faixa != "comum" or estado in [ABERTA, FOGE, RENDIDA, INVESTE]:
		return
	if estado == GOLPEIA and g.get("golpe", "leve") == "leve":
		return
	_interromper()
	_mudar(APANHOU)
	boneco.ritmo = 1.0
	boneco.tocar("apanhar")
	if de:
		velocity = (global_position - de.global_position).normalized() * (2.0 if g.get("golpe", "leve") == "leve" else 4.0)

## Bicho comum foge com 30% da vida, forte com 20%. Gente sozinha se rende.
func _quer_fugir() -> void:
	if de_missao or estado in [FOGE, RENDIDA, MORTA]:
		return
	var v := vida / vida_max
	if dados.natureza == "bicho" and (dados.faixa == "comum" and (v < 0.30 or efeitos.tem("Queimando")) or dados.faixa == "forte" and v < 0.20):
		fugir(7.0, true)
	elif dados.natureza == "gente" and v < 0.30 and not grupo.any(func(c: Variant) -> bool: return is_instance_valid(c) and c != self and not c.morta and c.estado != RENDIDA):
		render_se()

func render_se() -> void:
	_interromper()
	_mudar(RENDIDA)
	bloqueando = false
	boneco.segurar("mao_d", "")
	boneco.ritmo = 1.0
	boneco.tocar("aberto", true)

func fugir(seg: float, de_vez := false) -> void:
	_interromper()
	_foge_por = seg
	_foge_de_vez = de_vez
	boneco.parar_gesto()
	_mudar(FOGE)

## Some de vista sem morrer.
func _sumir() -> void:
	foi_embora.emit(self)
	queue_free()

func poupar() -> void:
	if estado == RENDIDA:
		fugir(0.5, true)

func perder_postura(q: float, _de: Node3D = null) -> void:
	if morta or efeitos.tem("Aberto") or estado in [RENDIDA, CENA]:
		return
	postura -= q
	_postura_espera = 3.0
	if postura <= 0.0:
		abrir()

func abrir(seg := -1.0) -> void:
	if morta or estado in [RENDIDA, CENA]:
		return
	postura = 0.0
	_interromper()
	bloqueando = false
	efeitos.aplicar("Aberto", 0.0, seg)
	_mudar(ABERTA)
	boneco.ritmo = 1.0
	boneco.tocar("aberto", true)

func ofuscar(seg: float) -> void:
	efeitos.aplicar("Ofuscado", 0.0, seg)

func adormecer(seg: float) -> void:
	_interromper()
	boneco.parar_gesto()
	efeitos.aplicar("Dormindo", 0.0, seg)
	viu = false

func amansar(seg: float) -> void:
	_interromper()
	boneco.parar_gesto()
	efeitos.aplicar("Manso", 0.0, seg)

func derrubar(seg := 1.1) -> void:
	_interromper()
	efeitos.aplicar("Caido", 0.0, seg)
	boneco.ritmo = 1.0
	boneco.tocar("apanhar")

func baixar_guarda() -> void:
	bloqueando = false

func trazer_ao_chao(seg: float) -> void:
	efeitos.aplicar("Caido", 0.0, seg)

## Enche o Sangrando por fora da tabela de golpes. Verdadeiro se estourou.
func sangrar_de(quanto: float, _de: Node3D) -> bool:
	if morta:
		return false
	var f := efeitos.sangrar(quanto)
	if f <= 0.0:
		return false
	vida -= f * vida_max
	if vida <= 0.0:
		_vida_acabou()
	return true

func _interromper() -> void:
	if estado in [GOLPEIA, INVESTE]:
		_esperas[_golpe.nome] = _golpe.espera
	_devolver_vez()

func _tempo_passa(dt: float) -> void:
	_postura_espera -= dt
	if _postura_espera <= 0.0 and estado != ABERTA:
		postura = minf(postura_max, postura + 10.0 * dt)
	var d := efeitos.passar(dt, vida_max)
	if d > 0.0 and estado != CENA:
		vida -= d
		if vida <= 0.0:
			_vida_acabou()

func _morrer() -> void:
	if morta:
		return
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
	if do_breu():
		t.tween_method(func(v: float) -> void: boneco.efeito("cinza", v), 0.01, 1.0, 2.2).set_delay(0.25)
	else:
		t.tween_interval(20.0)
		t.tween_method(func(v: float) -> void: boneco.position.y = -v, 0.0, 0.8, 2.0)
	t.tween_callback(queue_free)
