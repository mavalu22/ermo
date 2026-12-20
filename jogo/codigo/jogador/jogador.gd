class_name Jogador
extends CharacterBody3D
## Quem joga: anda, golpeia, atira, bloqueia, esquiva, conjura, monta, bebe da cabaca e apanha.

signal acertou(alvo: Node3D, dano: float, critico: bool)
signal recebeu(resultado: String, dano: float)
signal morreu
signal engenho(nome: String, modo: String)   ## lancar, armar ou deixar no chao
signal chamou_montaria(longe: float)
signal acendeu_de_longe(onde: Vector3, raio: float)
signal gesto_de(nome: String)                ## golpe, flecha, esquiva, passo: o som escuta

enum {LIVRE, GOLPE, ESQUIVA, BEBENDO, APANHOU, ABERTO, MORTO, CONJURA, SALTO, ARREMETE, ARCO, AVIVA, CENA}

const ANDAR := 1.9
const TROTE := 4.3
const CORRER := 6.0
const ABAIXADO := 2.0
const GRAVIDADE := 18.0
const PULO := 5.6
const CANCELA := 0.80                       ## a partir daqui o golpe seguinte ja pode sair
const ARCO_GRAUS := {faca = 100.0, facao = 120.0, porrete = 110.0, machado = 140.0, malho = 120.0, lanca = 46.0, vara = 90.0}
const TENSAO_LEVE := 0.75                   ## segundos para puxar o arco
const TENSAO_CHEIA := 1.25
const ARCO_CARREGADO := 2.2 / 1.3
static var dano_da_vida := 1.0              ## muda com a dificuldade
static var janela_aparo := 0.20
static var janela_esquiva := 0.35

var ficha: Ficha
var mochila: Mochila
var acoes := Acoes.new()
var efeitos := Efeitos.new()
var boneco: Boneco
var camera: CameraOmbro
var comando := Comando.new()
var manda := true                           ## le o teclado e controle; falso quando um teste, um menu ou uma cena conduz
var estado := LIVRE
var alvo: Criatura                          ## mira travada
var em_combate := 0.0                       ## segundos que faltam para sair de combate
var na_luz := true                          ## intensidade 0: quem diz e o Breu
var alcance_agora := 12.0                   ## ate onde a candeia clareia agora: quem diz e o Breu
var montaria: Montaria                      ## vazio quando esta a pe
var municao := "Flecha de Caça"
var rapido := 0                             ## qual dos espacos de acesso rapido esta em uso
var na_agua := false
var conversando := false                    ## ninguem apanha no meio de uma conversa
var maos_vazias := false                    ## na cripta, antes de pegar o objeto da classe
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
var _conjura := {}
var _salto := {}
var _corrida := {}
var _tensao := 0.0
var _aviva := 0.0
var _desde_apear := 99.0
var _correndo_ha := 0.0
var _luz_ha := 0.0
var _presa_usada := false
var _espera_montado := 0.0
var _luz_da_arma := OmniLight3D.new()

func _init(f: Ficha = null, m: Mochila = null) -> void:
	ficha = f if f else Ficha.nova("vaqueiro")
	mochila = m if m else Mochila.new(ficha)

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
	acoes.jog = self
	add_child(acoes)
	engenho.connect(acoes.engenho)
	boneco = Boneco.new(ficha.classe.trim_suffix("o") + ("a" if ficha.feminino else "o") if ficha.classe != "acendedor" else ("acendedora" if ficha.feminino else "acendedor"))
	boneco.cores(Color("#e3ddcc"), Color("#4b5a6b") if ficha.classe == "vaqueiro" else Color("#5a4632"), Color(Boneco.PELES[ficha.pele]))
	boneco.por_na_camada(2)
	add_child(boneco)
	boneco.terminou.connect(_gesto_terminou)
	_luz_da_arma.light_color = Color("#ff9a45")
	_luz_da_arma.omni_range = 4.5
	_luz_da_arma.light_energy = 1.6
	_luz_da_arma.visible = false
	add_child(_luz_da_arma)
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
	if acoes.em_punho:
		boneco.duas_maos = false
		boneco.segurar("quadril", "")
		boneco.segurar("mao_e", "candeia", Vector3(0, -.06, .02), Vector3.ZERO)
	else:
		boneco.segurar("quadril", "candeia", Vector3(.20, .02, .06), Vector3.ZERO)
	if a.familia == "arco":
		if not acoes.em_punho:
			boneco.segurar("mao_e", "arco", Vector3(0, -.055, .02), Vector3.ZERO)
	else:
		boneco.segurar("mao_d", {"faca": "faca", "facao": "facao", "lanca": "lanca", "vara": "vara"}.get(a.familia, "facao"))
	if esc and not acoes.em_punho:
		boneco.segurar("mao_e", "escudo", Vector3(.06, -.02, .01), Vector3(0, 0, -90))
	if maos_vazias:
		boneco.guarda = "nada"
		boneco.duas_maos = false
		boneco.segurar("mao_d", "")
		boneco.segurar("mao_e", "")

## O efeito proprio do modelo de arma em uso.
func feitio(nome: String) -> bool:
	return ficha.arma().get("nome", "") == nome

func frente() -> Vector3:
	return Vector3(-sin(_rumo), 0, -cos(_rumo))

func tremer(f: float) -> void:
	if camera:
		camera.tremer(f)

func montado() -> bool:
	return montaria != null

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
	_desde_apear += dt
	_combo_vale -= dt
	_aparou_vale -= dt
	_espera_montado -= dt
	em_combate = maxf(0.0, em_combate - dt)
	if estado != MORTO:
		_recursos(dt)
	var quero := _direcao()
	var anda := Vector3.ZERO
	match estado:
		LIVRE:
			anda = _cavalgar(quero, dt) if montado() else _livre(quero, dt)
		GOLPE:
			anda = _golpeando(quero, dt)
		ESQUIVA:
			var k := boneco.momento()
			anda = _esquiva_dir * lerpf(8.2, 2.2, k * k) * [1.15, 1.0, 0.72, 0.5][_carga()]
		BEBENDO:
			anda = quero * ANDAR * 0.8
		CONJURA:
			anda = _conjurando(quero, dt)
		SALTO:
			anda = _saltando(dt)
		ARREMETE:
			anda = _arremetendo(dt)
		ARCO:
			anda = _mirando(quero, dt)
		AVIVA:
			anda = _avivando(quero, dt)
		APANHOU:
			anda = velocity.move_toward(Vector3.ZERO, dt * 14.0)
			anda.y = 0
	anda *= efeitos.velocidade() * (0.6 if na_agua else 1.0)
	var y := velocity.y - GRAVIDADE * dt
	if is_on_floor() and velocity.y <= 0.0:
		y = maxf(y, -1.0)
	velocity = Vector3(anda.x, y, anda.z)
	move_and_slide()
	boneco.rotation.y = lerp_angle(boneco.rotation.y, _rumo, 1.0 - exp(-dt * (26.0 if estado == ESQUIVA else 5.0 if montado() else 14.0)))
	boneco.vel = Vector3(velocity.x, 0, velocity.z).rotated(Vector3.UP, -boneco.rotation.y) if estado in [LIVRE, GOLPE, BEBENDO, ARCO, AVIVA, CONJURA] and not montado() else Vector3.ZERO
	boneco.abaixado = move_toward(boneco.abaixado, 1.0 if comando.abaixar and estado == LIVRE and not montado() else 0.0, dt * 5.0)
	if montado():
		montaria.levar(self, dt)
	_luz_da_arma.visible = acoes.lamina > 0.0
	if _luz_da_arma.visible and boneco.na_mao():
		_luz_da_arma.global_position = boneco.na_mao().global_transform * Vector3(0, 0.6, 0)
	if _piscar > 0.0:
		_piscar = maxf(0.0, _piscar - dt * 6.0)
		boneco.efeito("golpe", _piscar)

func _direcao() -> Vector3:
	var m := comando.mover.limit_length()
	if camera:
		return camera.direita() * m.x + camera.frente() * m.y
	return Vector3(m.x, 0, -m.y)

func _carga() -> int:
	return mochila.faixa_de_carga()

# ---------------------------------------------------------------- estados
func _livre(quero: Vector3, dt: float) -> Vector3:
	var guardado := comando.bloquear and ficha.folego > 0.0 and not maos_vazias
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
	if comando.quer("candeia"):
		acoes.abafar(false)
		acoes.em_punho = not acoes.em_punho
		vestir_arma()
	if comando.quer("abafar"):
		acoes.abafar(not acoes.abafada)
		vestir_arma()
	if comando.quer("proximo"):
		_proximo_rapido()
	if comando.quer("classe"):
		acoes.da_classe()
		if estado != LIVRE:
			return Vector3.ZERO
	if ficha.folego > 0.0 and _carga() < 3 and not na_agua and comando.quer("esquivar"):
		_esquivar(quero)
		return velocity
	if comando.quer("pular") and is_on_floor() and _carga() < 3:
		velocity.y = PULO
		gesto_de.emit("pulo")
	if comando.quer("cabaca") and ficha.goles > 0 and ficha.vida < ficha.vida_max():
		_soltar_guarda()
		estado = BEBENDO
		boneco.ritmo = 1.0
		boneco.tocar("beber")
		return Vector3.ZERO
	if comando.quer("consumivel"):
		usar_rapido()
		if estado != LIVRE:
			return Vector3.ZERO
	if comando.quer("avivar"):
		_comecar_a_avivar()
		return Vector3.ZERO
	for i in Habilidades.vagas(ficha):
		if comando.quer("acao%d" % (i + 1)) and ficha.acoes[i]:
			conjurar(ficha.acoes[i])
			if estado != LIVRE:
				return Vector3.ZERO
	if ficha.folego > 0.0 and not maos_vazias:
		var pesado := comando.quer("pesado")
		if pesado or comando.quer("leve"):
			if ficha.arma().familia == "arco":
				_puxar("pesado" if pesado else "leve")
			else:
				_golpear("pesado" if pesado else "leve", quero)
			return Vector3.ZERO
	if not is_instance_valid(alvo) or alvo.morta:
		travar(_melhor_alvo(14.0) if alvo != null else null)
	var v := quero.length()
	var vel := TROTE
	if guardado:
		vel = ANDAR
	elif comando.abaixar:
		vel = TROTE if Habilidades.grau(ficha, "Passo de Onça") > 0 else ABAIXADO
	elif comando.correr and v > 0.3 and _carga() < 3 and (em_combate <= 0.0 or ficha.folego > 0.0) and (not acoes.abafada or ficha.classe == "mateiro"):
		vel = CORRER
		if em_combate > 0.0:
			_gastar(8.0 * dt)
	_correndo_ha = _correndo_ha + dt if vel == CORRER else 0.0
	if _correndo_ha > 3.0 and feitio("Sete Léguas") and not ficha.ponta_acesa:
		ficha.ponta_acesa = true
	if alvo and not (comando.correr and vel == CORRER):
		_olhar_para(alvo.global_position)
	elif v > 0.05:
		_rumo = atan2(-quero.x, -quero.z)
	var plano := Vector3(velocity.x, 0, velocity.z)
	return plano.move_toward(quero * vel, dt * (30.0 if v > 0.05 else 24.0))

func _proximo_rapido() -> void:
	var n := mochila.rapidos.size()
	for i in n:
		rapido = (rapido + 1) % n
		if mochila.rapidos[rapido]:
			return

func usar_rapido() -> void:
	var n: String = mochila.rapidos[rapido % mochila.rapidos.size()]
	if not n:
		return
	if mochila.quantos(n) == 0:
		acoes.negou.emit("Acabou: " + n)
		return
	var porque := Consumo.da_para(n, self)
	if porque:
		acoes.negou.emit(porque)
		return
	Consumo.usar(n, self)
	gesto_de.emit("usar")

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
	gesto_de.emit("esquiva")

## Golpe, magia e corrida descobrem a candeia de quem nao e Mateiro.
func _descobrir() -> void:
	if acoes.abafada and ficha.classe != "mateiro":
		acoes.abafar(false)

func _largar_candeia() -> void:
	if acoes.em_punho and Armas.FAMILIAS[ficha.arma().familia].maos == 2:
		acoes.em_punho = false
		vestir_arma()

# ---------------------------------------------------------------- golpes de perto
func _golpear(tipo: String, quero: Vector3) -> void:
	_soltar_guarda()
	_descobrir()
	_largar_candeia()
	var a: Dictionary = ficha.arma()
	var f: Dictionary = Armas.FAMILIAS[a.familia]
	if _combo_vale <= 0.0:
		_combo = 0
	var gesto: String = f.forte if tipo == "pesado" else f.leves[_combo % f.leves.size()]
	_combo += 1 if tipo == "leve" else 0
	_golpe = {tipo = tipo, familia = a.familia, gesto = gesto, alcance = f.alcance, arco = ARCO_GRAUS.get(a.familia, 100.0), gasto = false, quantos = _combo}
	_tocados.clear()
	_segura = 0.0
	estado = GOLPE
	comando.abaixar = false
	var ajuda := alvo if alvo else _melhor_alvo(f.alcance + 1.6, quero)
	if ajuda:
		_olhar_para(ajuda.global_position)
	elif quero.length() > 0.1:
		_rumo = atan2(-quero.x, -quero.z)
	boneco.ritmo = (Armas.ritmo_do_gesto(a.familia, gesto) if tipo == "leve" else 1.0 if f.maos == 1 else 0.92) * (0.75 if efeitos.tem("Gelado") else 1.0)
	boneco.tocar(gesto)
	gesto_de.emit("golpe")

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
		if not (_golpe.tipo == "carregado" and "O Peso da Enxada" in ficha.lembrancas):
			_gastar(Armas.FAMILIAS[_golpe.familia].folego if _golpe.tipo == "leve" else Armas.FAMILIAS[_golpe.familia].pesado)
	if k >= g[1] and k <= g[2]:
		_varrer()
	if k >= CANCELA or (k > g[2] and comando.pedidos.has("esquivar")):
		_combo_vale = 0.45
		if ficha.folego > 0.0 and comando.quer("esquivar"):
			_esquivar(quero)
			return velocity
		if k >= CANCELA:
			for t: String in ["leve", "pesado"]:
				if ficha.folego > 0.0 and comando.quer(t):
					_golpear(t, quero)
					return Vector3.ZERO
	var avanco := 0.0
	if k > g[1] * 0.6 and k < g[2]:
		avanco = 2.6 if _golpe.tipo == "leve" else 3.4
		var perto := alvo if alvo else _melhor_alvo(1.4)
		if perto and perto.global_position.distance_to(global_position) < 1.1 + perto.raio:
			avanco = 0.0
	return frente() * avanco

func _varrer() -> void:
	var de := global_position
	var f := Vector2(-sin(boneco.rotation.y), -cos(boneco.rotation.y))
	var alcance: float = _golpe.alcance + (1.2 if _golpe.tipo != "leve" and feitio("Chuço de Porteira") else 0.0)
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c.morta or _tocados.has(c):
			continue
		var d := Vector2(c.global_position.x - de.x, c.global_position.z - de.z)
		if d.length() - c.raio > alcance or absf(c.global_position.y - de.y) > 2.2:
			continue
		if d.length() > c.raio + 0.5 and absf(rad_to_deg(f.angle_to(d))) > _golpe.arco * 0.5:
			continue
		_tocados[c] = true
		_acertar(c)

func _bonus(c: Criatura) -> float:
	var b := efeitos.dano_causado() + acoes.bonus_contra(c)
	if _desde_apear < 2.0:
		b += Habilidades.valor(ficha, "Pé no Estribo", [0.4, 0.6, 0.8])
		_desde_apear = 99.0
	return b

func _acertar(c: Criatura) -> void:
	var tipo: String = _golpe.tipo
	var fam: String = _golpe.familia
	var d := ficha.dano(Armas.GOLPE[tipo], _bonus(c))
	var investia := c.estado == Criatura.INVESTE or c._golpe.has("investe") and c.avisando()
	var r := c.receber({de = self, tipo = Armas.FAMILIAS[fam].tipo, golpe = tipo, familia = fam, postura = Armas.postura(fam, tipo), critico = ficha.chance_critica(), dano = d})
	if r.get("bloqueou", false):
		em_combate = 6.0
		tremer(0.25)
		recebeu.emit("bloquearam", 0.0)
		return
	if not c.morta:
		_feitio_no_acerto(c, tipo, investia)
	_depois_do_acerto(c, r, d, tipo, fam)

func _feitio_no_acerto(c: Criatura, tipo: String, investia: bool) -> void:
	match ficha.arma().get("nome", ""):
		"Guiada de Vaqueiro":
			if tipo == "leve" and investia:
				c.perder_postura(20.0, self)
				c.derrubar()
		"Rabo de Galo":
			if tipo == "leve" and _golpe.get("quantos", 1) % 3 == 0:
				c.sangrar_de(0.125, self)
		"Forquilha de Cobra":
			if tipo != "leve" and c.especie == "cascavel":
				c.efeitos.aplicar("Preso", 0.0, 3.0)
		"Espevitadeira Comprida":
			if tipo != "leve" and c.efeitos.tem("Queimando"):
				c.efeitos.aplicar("Queimando", 0.0, 5.0)

## O que todo acerto de arma faz depois do dano: unto, lamina, pratica e Brasa.
func _depois_do_acerto(c: Criatura, r: Dictionary, d: float, tipo: String, fam: String) -> void:
	var total: float = r.dano
	if acoes.lamina > 0.0 and not c.morta:
		total += c.receber({de = self, tipo = "fogo", dano = d * 0.25 * Acoes.fogo_na_chuva, postura = 0.0}).dano
		if tipo != "leve" and not c.morta:
			c.efeitos.aplicar("Queimando", d)
	if ficha.ponta_acesa and not c.morta:
		ficha.ponta_acesa = false
		total += c.receber({de = self, tipo = "fogo", dano = d * 0.60 * Acoes.fogo_na_chuva, postura = 0.0}).dano
		if not c.morta:
			c.efeitos.aplicar("Queimando", d)
	if not ficha.unto.is_empty() and not c.morta:
		c.efeitos.aplicar(ficha.unto.efeito)
	if r.dano > 0.0:
		ficha.contar_golpe(fam)
		if not na_luz:
			ficha.brasa = minf(ficha.brasa_max(), ficha.brasa + Armas.BRASA[tipo] * Armas.FAMILIAS[fam].mult)
		em_combate = 6.0
		tremer(0.28 if tipo == "leve" else 0.5)
	acertou.emit(c, total, r.critico)

# ---------------------------------------------------------------- arco
func flecha() -> String:
	if feitio("Bodoque de Menino"):
		return "pelota"
	if mochila.quantos(municao) > 0:
		return municao
	municao = "Flecha de Caça"
	return municao if mochila.quantos(municao) > 0 else ""

func gastar_flecha() -> void:
	if flecha() not in ["", "pelota"]:
		mochila.tirar(flecha())

func _puxar(tipo: String) -> void:
	if flecha() == "":
		acoes.negou.emit("Sem flechas")
		return
	_soltar_guarda()
	_descobrir()
	_largar_candeia()
	_golpe = {tipo = tipo, solto = false}
	_tensao = 0.0
	estado = ARCO
	boneco.ritmo = Pose.GESTOS["puxar_arco"][0] / TENSAO_LEVE * (0.75 if efeitos.tem("Gelado") else 1.0)
	boneco.tocar("puxar_arco", true)

func _mirando(quero: Vector3, dt: float) -> Vector3:
	_virar_para_a_mira()
	if _golpe.solto:
		if boneco.gesto != "soltar_arco":
			estado = LIVRE
		return quero * ANDAR
	_tensao += dt * (0.75 if efeitos.tem("Gelado") else 1.0)
	if ficha.folego > 0.0 and comando.quer("esquivar"):
		_esquivar(quero)
		return velocity
	var pronto: bool = _tensao >= TENSAO_LEVE and (_golpe.tipo == "leve" or not comando.pesado_segura) or _tensao >= TENSAO_CHEIA + 1.6
	if pronto:
		var cheia: bool = _golpe.tipo == "pesado" and _tensao >= TENSAO_CHEIA
		_golpe.solto = true
		_gastar(25.0 if cheia else 10.0)
		atirar_flecha(ficha.dano(ARCO_CARREGADO if cheia else 1.0), 20.0 if cheia else 14.0 if feitio("Bodoque de Menino") else 8.0, false, 0.0, cheia)
		boneco.ritmo = 1.0
		boneco.tocar("soltar_arco")
	return quero * (ANDAR if _golpe.tipo == "leve" else ANDAR * 0.7)

func _virar_para_a_mira() -> void:
	if alvo:
		_olhar_para(alvo.global_position)
	elif camera:
		_rumo = atan2(-camera.frente().x, -camera.frente().z)
	else:
		var c := _melhor_alvo(40.0)
		if c:
			_olhar_para(c.global_position)

func atirar_flecha(dano: float, postura: float, atravessa: bool, desvio := 0.0, cheia := false) -> void:
	var qual := flecha()
	if qual == "":
		return
	gastar_flecha()
	gesto_de.emit("flecha")
	var de := global_position + Vector3.UP * 1.42 + frente() * 0.45
	var dir := acoes.direcao_da_mira(de, 45.0).rotated(Vector3.UP, desvio)
	var vel := 46.0
	var tempo := 0.5 if alvo == null else alvo.global_position.distance_to(global_position) / vel
	var p := Projetil.lancar(get_parent(), de, dir * vel + Vector3.UP * 0.5 * 6.0 * tempo, Acoes._flecha() if qual != "pelota" else Acoes._bola(0.04, Color("#7a5236"), false), 6.0)
	p.atravessa = atravessa
	p.bateu.connect(func(n: Node3D, _q: Vector3) -> void:
		if n == null:
			return
		var c := n as Criatura
		var d := dano * (1.0 + _bonus(c))
		var desavisado: bool = not c.viu and c.dados.natureza == "bicho"
		var t := "pesado" if cheia else "leve"
		var r := c.receber({de = self, tipo = "impacto" if qual == "pelota" else "perfuracao", golpe = t, familia = "arco", postura = postura, critico = ficha.chance_critica(), dano = d})
		if r.get("bloqueou", false):
			return
		if qual != "pelota":
			c.flechas += 1
		if qual == "Flecha de Estopa" and not c.morta:
			c.receber({de = self, tipo = "fogo", dano = d * 0.25, postura = 0.0})
			if not c.morta:
				c.efeitos.aplicar("Queimando", d)
		if c.morta and desavisado and cheia and feitio("Arco de Caça"):
			c.set_meta("rende_mais", true)
		_depois_do_acerto(c, r, d, t, "arco"))

# ---------------------------------------------------------------- magias e habilidades
func conjurar(n: String) -> void:
	var porque := acoes.porque_nao(n)
	if not porque and efeitos.tem("Calado") and Habilidades.tipo(n) == "magias":
		porque = "Sem voz nem luz por enquanto"
	if porque:
		acoes.negou.emit(porque)
		return
	_descobrir()
	_comecar_conjuro({nome = n, parado = acoes.parado(n), gesto = acoes.gesto(n)})

func conjurar_livre(gesto: String, faz: Callable) -> void:
	_comecar_conjuro({faz = faz, parado = 0.0, gesto = gesto})

func _comecar_conjuro(c: Dictionary) -> void:
	_soltar_guarda()
	comando.abaixar = false
	_conjura = c
	_conjura.feito = false
	_conjura.ja = 0.0
	estado = CONJURA
	if c.gesto in ["lancar"] or c.get("nome", "") and Habilidades.tipo(c.nome) != "magias":
		_virar_para_a_mira()
	var arco: bool = c.gesto == "soltar_arco"
	boneco.ritmo = 0.0 if c.parado > 0.0 and not arco else 1.0
	if c.parado > 0.0:
		boneco.tocar("puxar_arco" if arco else c.gesto, true, 0.0 if arco else 0.25)
	else:
		boneco.tocar(c.gesto)

func _conjurando(quero: Vector3, dt: float) -> Vector3:
	if not _conjura.feito and ficha.folego > 0.0 and comando.quer("esquivar"):
		_esquivar(quero)
		return velocity
	if _conjura.parado > 0.0:
		_conjura.ja += dt
		_virar_para_a_mira()
		if quero.length() > 0.3 and _conjura.ja > 0.15:
			if _conjura.get("nome", "") == "Tiro de Espera":
				_gastar(20.0)
			estado = LIVRE
			boneco.ritmo = 1.0
			boneco.parar_gesto()
			return Vector3.ZERO
		if _conjura.ja >= _conjura.parado:
			_conjura.parado = 0.0
			boneco.ritmo = 1.0
			boneco.tocar(_conjura.gesto, false, 0.0 if _conjura.gesto == "soltar_arco" else 0.25)
		return Vector3.ZERO
	if not _conjura.feito and boneco.gesto == _conjura.gesto and boneco.momento() >= minf(boneco.tempos(_conjura.gesto)[1], 0.6):
		_conjura.feito = true
		if _conjura.has("faz"):
			_conjura.faz.call()
		else:
			acoes.efeito(_conjura.nome)
	if estado == CONJURA and boneco.gesto != _conjura.gesto:
		estado = LIVRE
	return quero * ANDAR * 0.6 if _conjura.gesto in ["lancar", "erguer", "gritar", "beber"] else Vector3.ZERO

func saltar_para(longe: float, ao_cair: Callable) -> void:
	var dura := 0.52
	var d := longe
	if is_instance_valid(alvo):
		d = clampf(alvo.global_position.distance_to(global_position) - alvo.raio - 0.7, 1.0, longe)
	estado = SALTO
	_salto = {resta = dura, vel = d / dura, cai = ao_cair}
	velocity.y = GRAVIDADE * dura * 0.5
	boneco.ritmo = 1.0
	boneco.tocar("corte3")

func _saltando(dt: float) -> Vector3:
	_salto.resta -= dt
	if _salto.resta <= 0.0:
		estado = LIVRE
		_salto.cai.call()
	return frente() * _salto.vel

func arremeter(longe: float, acerta: Callable) -> void:
	estado = ARREMETE
	_virar_para_a_mira()
	_corrida = {resta = longe, acerta = acerta, tocou = {}}
	boneco.ritmo = 0.0
	boneco.tocar("estocada_pesada", true, 0.62)

func _arremetendo(dt: float) -> Vector3:
	_corrida.resta -= 12.0 * dt
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c.morta or _corrida.tocou.has(c):
			continue
		var d := c.global_position - global_position
		d.y = 0
		if d.length() < 1.9 + c.raio and d.normalized().dot(frente()) > 0.3:
			_corrida.tocou[c] = true
			_corrida.acerta.call(c)
	if _corrida.resta <= 0.0 or is_on_wall():
		estado = LIVRE
		boneco.ritmo = 1.0
		boneco.parar_gesto()
	return frente() * 12.0

# ---------------------------------------------------------------- avivar a Brasa com oleo
func _comecar_a_avivar() -> void:
	if ficha.oleo < 5.0 or ficha.brasa >= ficha.brasa_max():
		acoes.negou.emit("Falta óleo para avivar" if ficha.oleo < 5.0 else "A Brasa já está cheia")
		return
	_soltar_guarda()
	estado = AVIVA
	_aviva = 0.0
	boneco.ritmo = 1.0
	boneco.tocar("beber", true)

func _avivando(quero: Vector3, dt: float) -> Vector3:
	var g := Habilidades.grau(ficha, "Mão Econômica")
	_aviva += dt
	if g == 0 and quero.length() > 0.3 or comando.pedidos.has("esquivar"):
		_parar_de_avivar()
		return Vector3.ZERO
	if _aviva >= (1.0 if g > 0 else 2.0):
		ficha.oleo -= 5.0
		ficha.brasa = minf(ficha.brasa_max(), ficha.brasa + (Habilidades.valor(ficha, "Mão Econômica", [30.0, 35.0, 40.0]) if g > 0 else 25.0 + ficha.comeu("avivar_mais")))
		gesto_de.emit("avivar")
		_parar_de_avivar()
	return quero * ANDAR if g > 0 else Vector3.ZERO

func _parar_de_avivar() -> void:
	estado = LIVRE
	boneco.parar_gesto()

# ---------------------------------------------------------------- montado
func montar(m: Montaria) -> void:
	_soltar_guarda()
	travar(null)
	montaria = m
	comando.abaixar = false
	estado = LIVRE
	boneco.parar_gesto()
	boneco.montado = true
	boneco.position.y = m.assento
	_rumo = m.rumo
	m.subiram(self)

func apear(caindo := false) -> void:
	if montaria == null:
		return
	var m := montaria
	montaria = null
	boneco.montado = false
	boneco.position.y = 0.0
	global_position += Vector3(cos(_rumo), 0.1, -sin(_rumo)) * 0.9
	_desde_apear = 0.0
	m.apearam(caindo)

func _cavalgar(quero: Vector3, dt: float) -> Vector3:
	if comando.quer("interagir") or comando.quer("montaria"):
		apear()
		return Vector3.ZERO
	if comando.quer("cabaca") and ficha.goles > 0 and ficha.vida < ficha.vida_max():
		ficha.goles -= 1
		curar_aos_poucos(0.40, 1.5)
	if comando.quer("trocar") and ficha.armas.size() > 1:
		ficha.conjunto = 1 - ficha.conjunto
		vestir_arma()
	if comando.quer("consumivel"):
		usar_rapido()
	if comando.quer("candeia") or comando.quer("pular") or comando.quer("pesado") or comando.quer("classe"):
		pass
	if comando.quer("leve") and _espera_montado <= 0.0:
		_golpe_montado()
	var v := quero.length()
	if v > 0.1:
		var dif := angle_difference(_rumo, atan2(-quero.x, -quero.z))
		_rumo += clampf(dif, -dt * 2.6, dt * 2.6)
	var vel := montaria.velocidade * (1.0 if comando.correr else 0.55)
	if montaria.refugou:
		vel = 0.0
	_correndo_ha = _correndo_ha + dt if comando.correr and v > 0.1 else 0.0
	if _correndo_ha > 3.0 and feitio("Sete Léguas"):
		ficha.ponta_acesa = true
	var plano := Vector3(velocity.x, 0, velocity.z).length()
	return frente() * move_toward(plano, vel * v, dt * (9.0 if v > 0.1 else 12.0))

func _golpe_montado() -> void:
	if ficha.arma().familia == "arco":
		if flecha() and ficha.folego > 0.0:
			_espera_montado = 1.2
			_gastar(10.0)
			atirar_flecha(ficha.dano(1.0), 8.0, false, 0.0 if feitio("Arco Campeiro") else randf_range(-0.06, 0.06))
		return
	var f: Dictionary = Armas.FAMILIAS[ficha.arma().familia]
	_espera_montado = 1.0 / f.ritmo + 0.2
	_gastar(f.folego)
	_golpe = {tipo = "leve", familia = ficha.arma().familia, quantos = 1}
	boneco.ritmo = 1.2
	boneco.tocar("corte1")
	gesto_de.emit("golpe")
	var alcance: float = 2.4 if feitio("Terçado de Tropeiro") else maxf(f.alcance, 1.8) + 0.2
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if not c.morta and Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length() < alcance + c.raio:
			_acertar(c)

# ---------------------------------------------------------------- fim de gesto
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
	if ficha.secundaria() == "cuia":
		ficha.folego = minf(ficha.folego_max(), ficha.folego + 5.0)

func _volta_do_folego() -> float:
	var v := 30.0
	v *= 1.25 if efeitos.tem("Animado") else 1.0
	v *= 0.5 if efeitos.tem("Gelado") else 1.0
	v *= 0.75 if _carga() == 2 else 1.0
	return v * (0.75 if ficha.armadura_estranha() else 1.0)

func _recursos(dt: float) -> void:
	ficha.passar(dt)
	for c: Array in _curas:
		ficha.vida = minf(ficha.vida_max(), ficha.vida + c[0] * minf(dt, c[1]) * (0.5 if efeitos.tem("Envenenado") else 1.0))
		c[1] -= dt
	_curas = _curas.filter(func(c: Array) -> bool: return c[1] > 0.0)
	_folego_espera -= dt
	if _folego_espera <= 0.0 and not (_bloqueava and estado == LIVRE):
		ficha.folego = minf(ficha.folego_max(), ficha.folego + _volta_do_folego() * dt)
	if na_luz:
		ficha.brasa = minf(ficha.brasa_max(), ficha.brasa + ((1.0 if em_combate > 0.0 else 3.0) + (1.0 if ficha.pecas_do("Brim da Matriz") >= 2 else 0.0)) * dt)
		ficha.esquecimento = maxf(0.0, ficha.esquecimento - 10.0 * dt)
		_luz_ha += dt
		if ficha.sumindo and _luz_ha > 10.0:
			ficha.sumindo = false
	else:
		_luz_ha = 0.0
	if ficha.esquecimento >= 100.0:
		if ficha.sumindo:
			_ferir(1e9)
			return
		ficha.sumindo = true
		ficha.esquecimento = 0.0
	if ficha.usa("Presa no Barbante") and not _presa_usada and ficha.vida < ficha.vida_max() * 0.30:
		_presa_usada = true
		efeitos.aplicar("Animado")
	if estado == BEBENDO and boneco.momento() >= 0.5 and not _golpe.get("bebeu", false):
		_golpe["bebeu"] = true
		ficha.goles -= 1
	if estado == BEBENDO and _golpe.get("bebeu", false):
		ficha.vida = minf(ficha.vida_max(), ficha.vida + ficha.vida_max() * 0.40 * dt / 0.75 * (0.5 if efeitos.tem("Envenenado") else 1.0))
	elif estado != BEBENDO:
		_golpe.erase("bebeu")
	var d := efeitos.passar(dt, ficha.vida_max())
	if d > 0.0:
		_ferir(d, false)
	if estado == ABERTO and not efeitos.tem("Aberto"):
		boneco.parar_gesto()
		estado = LIVRE

## Chamado quando se descansa num fogo.
func descansou() -> void:
	_presa_usada = false
	ficha.dedal = ficha.usa("Dedal de Costureira")

# ---------------------------------------------------------------- apanhar
## Devolve o que aconteceu: esquivou, triz, aparou, bloqueou, quebrou ou acertou.
func receber(g: Dictionary) -> String:
	if estado in [MORTO, CENA] or conversando:
		return "nada"
	em_combate = 6.0
	if estado == ESQUIVA and _desde_esquiva <= janela_esquiva:
		var triz := _desde_esquiva <= 0.20
		recebeu.emit("triz" if triz else "esquivou", 0.0)
		return "triz" if triz else "esquivou"
	if estado == SALTO:
		recebeu.emit("esquivou", 0.0)
		return "esquivou"
	var de: Node3D = g.de
	var para := Vector2(de.global_position.x - global_position.x, de.global_position.z - global_position.z)
	var f := Vector2(-sin(boneco.rotation.y), -cos(boneco.rotation.y))
	var bruto: float = g.dano
	if _bloqueava and estado == LIVRE and not montado() and not g.get("agarrao", false) and absf(rad_to_deg(f.angle_to(para))) < 75.0:
		if _desde_bloqueio <= janela_aparo + (0.05 if ficha.usa("Anel de Arame") else 0.0):
			boneco.tocar("aparar")
			_desde_bloqueio = 1.0           # um aparo por guarda erguida
			_aparou_vale = 1.5
			if de is Criatura:
				(de as Criatura).perder_postura(30.0, self)
			tremer(0.3)
			recebeu.emit("aparou", 0.0)
			return "aparou"
		ficha.folego -= bruto * (1.0 - ficha.estabilidade())
		_folego_espera = 0.8
		tremer(0.35)
		if ficha.folego <= 0.0:
			ficha.folego = 0.0
			_abrir()
			recebeu.emit("quebrou", 0.0)
			return "quebrou"
		recebeu.emit("bloqueou", 0.0)
		return "bloqueou"
	if ficha.dedal:
		ficha.dedal = false
		recebeu.emit("bloqueou", 0.0)
		return "bloqueou"
	var d := Ficha.reduzir(bruto, ficha.defesa()) * efeitos.dano_recebido(g.tipo) * (1.0 - ficha.resistencia(g.tipo)) * dano_da_vida
	if g.tipo == "breu":
		ficha.esquecimento = minf(100.0, ficha.esquecimento + d * 0.20)
	_ferir(d)
	recebeu.emit("acertou", d)
	if montado():
		if ficha.pecas_do("Terno de Couro Campeiro") >= 4 and ficha.classe != "vaqueiro" and not ficha.segurou_na_sela:
			ficha.segurou_na_sela = true
		else:
			ficha.segurou_na_sela = false
			apear(true)
	var firme: bool = estado == GOLPE and _golpe.tipo == "carregado" and "O Peso da Enxada" in ficha.lembrancas
	if estado not in [MORTO, ABERTO] and not firme:
		if estado not in [GOLPE, ARREMETE] or g.get("forte", false):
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
	boneco.ritmo = 1.0
	boneco.tocar("aberto", true)

func _ferir(d: float, pisca := true) -> void:
	ficha.vida -= d
	if pisca:
		_piscar = 1.0
		if d > 1.0:
			tremer(0.45)
	if ficha.vida <= 0.0 and estado != MORTO:
		ficha.vida = 0.0
		apear(true)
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
	ficha.sumindo = false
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
	var f := para.normalized() if para.length() > 0.1 else (camera.frente() if camera else frente())
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c.morta or c.estado in [Criatura.RENDIDA, Criatura.CENA]:
			continue
		var d := c.global_position - global_position
		var l := Vector2(d.x, d.z).length() - c.raio
		if l > longe:
			continue
		var n := l * (1.6 - f.dot(Vector3(d.x, 0, d.z).normalized()))
		if n < nota:
			nota = n
			melhor = c
	return melhor
