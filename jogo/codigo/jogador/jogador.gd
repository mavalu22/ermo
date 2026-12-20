class_name Jogador
extends CharacterBody3D
## Quem joga: anda, golpeia, bloqueia, esquiva, bebe da cabaca e apanha.

signal acertou(alvo: Node3D, dano: float, critico: bool)
signal recebeu(resultado: String, dano: float)
signal morreu
signal engenho(nome: String, modo: String)   ## lancar, armar ou deixar no chao

enum {LIVRE, GOLPE, ESQUIVA, BEBENDO, APANHOU, ABERTO, MORTO}

const ANDAR := 1.9
const TROTE := 4.3
const CORRER := 6.0
const ABAIXADO := 2.0
const GRAVIDADE := 18.0
const CANCELA := 0.80                       ## a partir daqui o golpe seguinte ja pode sair
const ARCO := {faca = 100.0, facao = 120.0, porrete = 110.0, machado = 140.0, malho = 120.0, lanca = 46.0, vara = 90.0}

var ficha: Ficha
var mochila: Mochila
var efeitos := Efeitos.new()
var boneco: Boneco
var camera: CameraOmbro
var comando := Comando.new()
var manda := true                           ## le teclado e controle; falso quando um teste ou uma cena conduz
var estado := LIVRE
var alvo: Criatura                          ## mira travada
var em_combate := 0.0                       ## segundos que faltam para sair de combate
var na_luz := true                          ## intensidade 0: quem diz e o Breu
var _combo := 0
var _combo_vale := 0.0
var _golpe := {}
var _tocados := {}
var _segura := 0.0
var _rumo := 0.0
var _esquiva_dir := Vector3.ZERO
var _desde_esquiva := 99.0
var _desde_bloqueio := 99.0
var _bloqueava := false
var _desde_soltar := 99.0
var _aparou_vale := 0.0
var _folego_espera := 0.0
var _tempo := 0.0
var _piscar := 0.0
var _curas: Array = []                      # [por segundo, resta]

func _init(f: Ficha = null) -> void:
	ficha = f if f else Ficha.nova("vaqueiro")
	mochila = Mochila.new(ficha)

func _ready() -> void:
	add_to_group("jogador")
	collision_layer = 2
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.35
	var c := CollisionShape3D.new()
	var f := CapsuleShape3D.new()
	f.radius = 0.32
	f.height = 1.75
	c.shape = f
	c.position.y = 0.875
	add_child(c)
	boneco = Boneco.new(ficha.classe.trim_suffix("o") + ("a" if ficha.feminino else "o") if ficha.classe != "acendedor" else ("acendedora" if ficha.feminino else "acendedor"))
	boneco.cores(Color("#e3ddcc"), Color("#4b5a6b") if ficha.classe == "vaqueiro" else Color("#5a4632"))
	boneco.por_na_camada(2)
	add_child(boneco)
	boneco.terminou.connect(_gesto_terminou)
	vestir_arma()

func vestir_arma() -> void:
	var a: Dictionary = ficha.arma()
	var f: Dictionary = Armas.FAMILIAS[a.familia]
	var esc := ficha.secundaria() == "escudo"
	boneco.duas_maos = f.maos == 2 and not esc and a.familia != "arco"
	boneco.guarda = "escudo" if esc else f.guarda
	boneco.pega_esquerda = Vector3(0, 0.25 if a.familia == "lanca" else 0.30, 0)
	boneco.segurar("mao_e", "")
	boneco.segurar("mao_d", "")
	boneco.segurar("quadril", "candeia", Vector3(.20, .02, .06), Vector3.ZERO)
	if a.familia == "arco":
		boneco.segurar("mao_e", "arco", Vector3(0, -.055, .02), Vector3.ZERO)
	else:
		boneco.segurar("mao_d", {"faca": "faca", "facao": "facao", "lanca": "lanca", "vara": "vara"}.get(a.familia, "facao"))
	if esc:
		boneco.segurar("mao_e", "escudo", Vector3(.06, -.02, .01), Vector3(0, 0, -90))

func _physics_process(dt: float) -> void:
	if manda:
		comando.ler(dt)
	else:
		comando.passar(dt)
	passo(dt)

func passo(dt: float) -> void:
	_tempo += dt
	_desde_esquiva += dt
	_desde_bloqueio += dt
	_desde_soltar += dt
	_combo_vale -= dt
	_aparou_vale -= dt
	em_combate = maxf(0.0, em_combate - dt)
	if estado != MORTO:
		_recursos(dt)
	var quero := _direcao()
	var anda := Vector3.ZERO
	match estado:
		LIVRE:
			anda = _livre(quero, dt)
		GOLPE:
			anda = _golpeando(quero, dt)
		ESQUIVA:
			var k := boneco.momento()
			anda = _esquiva_dir * lerpf(8.2, 2.2, k * k)
		BEBENDO:
			anda = quero * ANDAR * 0.8
		APANHOU:
			anda = velocity.move_toward(Vector3.ZERO, dt * 14.0)
			anda.y = 0
	anda *= efeitos.velocidade()
	var y := velocity.y - GRAVIDADE * dt
	if is_on_floor():
		y = maxf(y, -1.0)
	velocity = Vector3(anda.x, y, anda.z)
	move_and_slide()
	boneco.rotation.y = lerp_angle(boneco.rotation.y, _rumo, 1.0 - exp(-dt * (26.0 if estado == ESQUIVA else 14.0)))
	boneco.vel = Vector3(velocity.x, 0, velocity.z).rotated(Vector3.UP, -boneco.rotation.y) if estado in [LIVRE, GOLPE, BEBENDO] else Vector3.ZERO
	boneco.abaixado = move_toward(boneco.abaixado, 1.0 if comando.abaixar and estado == LIVRE else 0.0, dt * 5.0)
	if _piscar > 0.0:
		_piscar = maxf(0.0, _piscar - dt * 6.0)
		boneco.efeito("golpe", _piscar)

func _direcao() -> Vector3:
	var m := comando.mover.limit_length()
	if camera:
		return camera.direita() * m.x + camera.frente() * m.y
	return Vector3(m.x, 0, -m.y)

# ---------------------------------------------------------------- estados
func _livre(quero: Vector3, dt: float) -> Vector3:
	var guardado := comando.bloquear and ficha.folego > 0.0
	if guardado and not _bloqueava:
		_desde_bloqueio = 0.0 if _desde_soltar > 0.35 else 1.0     # levantar e baixar sem parar nao renova o aparo
		boneco.tocar("bloquear", true)
	elif _bloqueava and not guardado:
		_desde_soltar = 0.0
		if boneco.gesto == "bloquear":
			boneco.parar_gesto()
	_bloqueava = guardado
	if comando.quer("travar"):
		travar(null if alvo else _melhor_alvo(25.0))
	if comando.quer("trocar") and ficha.armas.size() > 1:
		ficha.conjunto = 1 - ficha.conjunto
		vestir_arma()
	if ficha.folego > 0.0 and mochila.faixa_de_carga() < 3 and comando.quer("esquivar"):
		_esquivar(quero)
		return velocity
	if comando.quer("cabaca") and ficha.goles > 0 and ficha.vida < ficha.vida_max():
		_soltar_guarda()
		estado = BEBENDO
		boneco.tocar("beber")
		return Vector3.ZERO
	if comando.quer("pesado") and ficha.folego > 0.0:
		_golpear("pesado", quero)
		return Vector3.ZERO
	if comando.quer("leve") and ficha.folego > 0.0:
		_golpear("leve", quero)
		return Vector3.ZERO
	if not is_instance_valid(alvo) or alvo.morta:
		travar(_melhor_alvo(14.0) if alvo != null else null)
	var v := quero.length()
	var vel := TROTE
	if guardado:
		vel = ANDAR
	elif comando.abaixar:
		vel = ABAIXADO
	elif comando.correr and v > 0.3 and mochila.faixa_de_carga() < 3 and (em_combate <= 0.0 or ficha.folego > 0.0):
		vel = CORRER
		if em_combate > 0.0:
			_gastar(8.0 * dt)
	if alvo and not (comando.correr and vel == CORRER):
		_olhar_para(alvo.global_position)
	elif v > 0.05:
		_rumo = atan2(-quero.x, -quero.z)
	var plano := Vector3(velocity.x, 0, velocity.z)
	return plano.move_toward(quero * vel, dt * (30.0 if v > 0.05 else 24.0))

func _soltar_guarda() -> void:
	_bloqueava = false

func _esquivar(quero: Vector3) -> void:
	_soltar_guarda()
	_gastar(20.0)
	_esquiva_dir = quero.normalized() if quero.length() > 0.1 else Vector3(sin(_rumo), 0, cos(_rumo))
	_rumo = atan2(-_esquiva_dir.x, -_esquiva_dir.z) if quero.length() > 0.1 else _rumo
	boneco.rotation.y = _rumo
	_desde_esquiva = 0.0
	estado = ESQUIVA
	comando.abaixar = false
	boneco.ritmo = 1.0
	boneco.tocar("rolar")

func _golpear(tipo: String, quero: Vector3) -> void:
	_soltar_guarda()
	var a: Dictionary = ficha.arma()
	var f: Dictionary = Armas.FAMILIAS[a.familia]
	if _combo_vale <= 0.0:
		_combo = 0
	var gesto: String = f.forte if tipo == "pesado" else f.leves[_combo % f.leves.size()]
	_combo += 1 if tipo == "leve" else 0
	_golpe = {tipo = tipo, familia = a.familia, gesto = gesto, alcance = f.alcance, arco = ARCO.get(a.familia, 100.0), gasto = false}
	_tocados.clear()
	_segura = 0.0
	estado = GOLPE
	comando.abaixar = false
	var ajuda := alvo if alvo else _melhor_alvo(f.alcance + 1.6, quero)
	if ajuda:
		_olhar_para(ajuda.global_position)
	elif quero.length() > 0.1:
		_rumo = atan2(-quero.x, -quero.z)
	boneco.ritmo = Armas.ritmo_do_gesto(a.familia, gesto) if tipo == "leve" else 1.0 * (1.0 if f.maos == 1 else 0.92)
	boneco.tocar(gesto)

func _golpeando(quero: Vector3, dt: float) -> Vector3:
	var g: Array = Pose.GESTOS[_golpe.gesto]
	var k := boneco.momento()
	if boneco.gesto != _golpe.gesto:
		estado = LIVRE
		return Vector3.ZERO
	# segurar o pesado carrega: o gesto para no alto enquanto o botao estiver apertado
	if _golpe.tipo != "leve" and not _golpe.gasto and k >= g[1] * 0.72:
		if comando.pesado_segura and _segura < 1.1:
			_segura += dt
			boneco.ritmo = 0.0
			if _segura >= 0.55 and _golpe.tipo == "pesado":
				_golpe.tipo = "carregado"
		else:
			boneco.ritmo = 1.15
	if k >= g[1] * 0.72 and boneco.ritmo > 0.0 and not _golpe.gasto:
		_golpe.gasto = true
		_gastar(Armas.FAMILIAS[_golpe.familia].folego if _golpe.tipo == "leve" else Armas.FAMILIAS[_golpe.familia].pesado)
	if k >= g[1] and k <= g[2]:
		_varrer()
	if k >= CANCELA or (k > g[2] and comando.pedidos.has("esquivar")):
		_combo_vale = 0.45
		if comando.quer("esquivar") and ficha.folego > 0.0:
			_esquivar(quero)
			return velocity
		if k >= CANCELA:
			for t: String in ["leve", "pesado"]:
				if comando.quer(t) and ficha.folego > 0.0:
					_golpear(t, quero)
					return Vector3.ZERO
	var avanco := 0.0
	if k > g[1] * 0.6 and k < g[2]:
		avanco = 2.6 if _golpe.tipo == "leve" else 3.4
		var perto := alvo if alvo else _melhor_alvo(1.4)
		if perto and perto.global_position.distance_to(global_position) < 1.1 + perto.raio:
			avanco = 0.0
	return Vector3(-sin(_rumo), 0, -cos(_rumo)) * avanco

func _varrer() -> void:
	var de := global_position
	var frente := Vector2(-sin(boneco.rotation.y), -cos(boneco.rotation.y))
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c.morta or _tocados.has(c):
			continue
		var d := Vector2(c.global_position.x - de.x, c.global_position.z - de.z)
		if d.length() - c.raio > _golpe.alcance or absf(c.global_position.y - de.y) > 2.2:
			continue
		if d.length() > c.raio + 0.5 and absf(rad_to_deg(frente.angle_to(d))) > _golpe.arco * 0.5:
			continue
		_tocados[c] = true
		_acertar(c)

func _acertar(c: Criatura) -> void:
	var tipo: String = _golpe.tipo
	var fam: String = _golpe.familia
	var info := {de = self, tipo = Armas.FAMILIAS[fam].tipo, golpe = tipo, familia = fam, postura = Armas.postura(fam, tipo), critico = ficha.chance_critica(), dano = ficha.dano(Armas.GOLPE[tipo], efeitos.dano_causado())}
	var r := c.receber(info)
	if r.dano > 0.0:
		if not ficha.unto.is_empty() and not c.morta:
			c.efeitos.aplicar(ficha.unto.efeito)
		ficha.contar_golpe(fam)
		if not na_luz:
			ficha.brasa = minf(ficha.brasa_max(), ficha.brasa + Armas.BRASA[tipo] * Armas.FAMILIAS[fam].mult)
		em_combate = 6.0
		if camera:
			camera.tremer(0.28 if tipo == "leve" else 0.5)
	acertou.emit(c, r.dano, r.critico)

func _gesto_terminou(nome: String) -> void:
	match nome:
		"beber":
			if estado == BEBENDO:
				estado = LIVRE
		"rolar":
			if estado == ESQUIVA:
				estado = LIVRE
		"apanhar":
			if estado == APANHOU:
				estado = LIVRE
		"aparar":
			if _bloqueava:
				boneco.tocar("bloquear", true)
		_:
			if estado == GOLPE:
				estado = LIVRE
	if estado == LIVRE:
		boneco.ritmo = 1.0

# ---------------------------------------------------------------- recursos
func _gastar(q: float) -> void:
	ficha.folego = maxf(0.0, ficha.folego - q)
	_folego_espera = 0.8

## Cura uma fracao da vida maxima ao longo de alguns segundos.
func curar_aos_poucos(fracao: float, seg: float) -> void:
	_curas.append([fracao * ficha.vida_max() / seg, seg])

func _recursos(dt: float) -> void:
	ficha.passar(dt)
	for c: Array in _curas:
		ficha.vida = minf(ficha.vida_max(), ficha.vida + c[0] * minf(dt, c[1]) * (0.5 if efeitos.tem("Envenenado") else 1.0))
		c[1] -= dt
	_curas = _curas.filter(func(c: Array) -> bool: return c[1] > 0.0)
	_folego_espera -= dt
	if _folego_espera <= 0.0 and not (_bloqueava and estado == LIVRE):
		ficha.folego = minf(ficha.folego_max(), ficha.folego + 30.0 * dt * (1.25 if efeitos.tem("Animado") else 1.0) * (0.5 if efeitos.tem("Gelado") else 1.0))
	if na_luz:
		ficha.brasa = minf(ficha.brasa_max(), ficha.brasa + (1.0 if em_combate > 0.0 else 3.0) * dt)
		ficha.esquecimento = maxf(0.0, ficha.esquecimento - 10.0 * dt)
	if estado == BEBENDO and boneco.momento() >= 0.5 and not _golpe.get("bebeu", false):
		_golpe["bebeu"] = true
		ficha.goles -= 1
	if estado == BEBENDO and _golpe.get("bebeu", false):
		ficha.vida = minf(ficha.vida_max(), ficha.vida + ficha.vida_max() * 0.40 * dt / 0.75 * (0.5 if efeitos.tem("Envenenado") else 1.0))
	elif estado != BEBENDO:
		_golpe.erase("bebeu")
	var d := efeitos.passar(dt, ficha.vida_max())
	if d > 0.0:
		_ferir(d)
	if estado == ABERTO and not efeitos.tem("Aberto"):
		boneco.parar_gesto()
		estado = LIVRE

# ---------------------------------------------------------------- apanhar
## Devolve o que aconteceu: esquivou, triz, aparou, bloqueou, quebrou ou acertou.
func receber(g: Dictionary) -> String:
	if estado == MORTO:
		return "nada"
	em_combate = 6.0
	if estado == ESQUIVA and _desde_esquiva <= 0.35:
		var triz := _desde_esquiva <= 0.20
		recebeu.emit("triz" if triz else "esquivou", 0.0)
		return "triz" if triz else "esquivou"
	var de: Node3D = g.de
	var para := Vector2(de.global_position.x - global_position.x, de.global_position.z - global_position.z)
	var frente := Vector2(-sin(boneco.rotation.y), -cos(boneco.rotation.y))
	var bruto: float = g.dano
	if _bloqueava and estado == LIVRE and not g.get("agarrao", false) and absf(rad_to_deg(frente.angle_to(para))) < 75.0:
		if _desde_bloqueio <= (0.25 if ficha.usa("Anel de Arame") else 0.20):
			boneco.tocar("aparar")
			_desde_bloqueio = 1.0           # um aparo por guarda erguida
			_aparou_vale = 1.5
			if de is Criatura:
				(de as Criatura).perder_postura(30.0, self)
			if camera:
				camera.tremer(0.3)
			recebeu.emit("aparou", 0.0)
			return "aparou"
		ficha.folego -= bruto * (1.0 - ficha.estabilidade())
		_folego_espera = 0.8
		if camera:
			camera.tremer(0.35)
		if ficha.folego <= 0.0:
			ficha.folego = 0.0
			_abrir()
			recebeu.emit("quebrou", 0.0)
			return "quebrou"
		recebeu.emit("bloqueou", 0.0)
		return "bloqueou"
	var d := Ficha.reduzir(bruto, ficha.defesa()) * efeitos.dano_recebido(g.tipo) * (1.0 - ficha.resistencia(g.tipo))
	if g.tipo == "breu":
		ficha.esquecimento = minf(100.0, ficha.esquecimento + d * 0.20)
	_ferir(d)
	recebeu.emit("acertou", d)
	if estado != MORTO and estado != ABERTO:
		if estado != GOLPE or g.get("forte", false):
			_soltar_guarda()
			estado = APANHOU
			boneco.ritmo = 1.0
			boneco.tocar("apanhar")
			velocity = -Vector3(para.x, 0, para.y).normalized() * (4.5 if g.get("forte", false) else 2.2)
	return "acertou"

func _abrir() -> void:
	_soltar_guarda()
	estado = ABERTO
	efeitos.aplicar("Aberto")
	boneco.tocar("aberto", true)

func _ferir(d: float) -> void:
	ficha.vida -= d
	_piscar = 1.0
	if camera and d > 1.0:
		camera.tremer(0.45)
	if ficha.vida <= 0.0:
		ficha.vida = 0.0
		estado = MORTO
		_soltar_guarda()
		travar(null)
		boneco.ritmo = 1.0
		boneco.tocar("cair", true)
		morreu.emit()

func renascer(onde: Vector3) -> void:
	global_position = onde
	velocity = Vector3.ZERO
	efeitos.limpar()
	ficha.encher()
	ficha.oleo = maxf(ficha.oleo, 25.0)
	ficha.esquecimento = 0.0
	estado = LIVRE
	boneco.parar_gesto()

# ---------------------------------------------------------------- mira
func travar(c: Criatura) -> void:
	alvo = c
	if camera:
		camera.alvo = c

func _olhar_para(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		_rumo = atan2(-d.x, -d.z)

func _melhor_alvo(longe: float, para := Vector3.ZERO) -> Criatura:
	var melhor: Criatura = null
	var nota := INF
	var f := para.normalized() if para.length() > 0.1 else (camera.frente() if camera else Vector3(-sin(_rumo), 0, -cos(_rumo)))
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c.morta:
			continue
		var d := c.global_position - global_position
		var l := Vector2(d.x, d.z).length()
		if l > longe:
			continue
		var n := l * (1.6 - f.dot(Vector3(d.x, 0, d.z).normalized()))
		if n < nota:
			nota = n
			melhor = c
	return melhor
