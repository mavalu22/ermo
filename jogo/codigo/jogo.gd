class_name Jogo
extends Node3D
## Junta tudo: mundo, jogador, Breu, fogos, gente, criaturas, missoes, menus, som e salvamento.

signal voltar_ao_titulo

const GRUPO_M := 95.0                       ## a que distancia um grupo aparece
const SOME_M := 190.0
const MAX_VIVAS := 18
const FAMA_CONHECIDO := 2
const FAMA_AMIGO := 4
const LUGARES := ["ruina", "caverna", "acampamento"]

var mundo := Mundo.new()
var estado := Estado.new()
var jog: Jogador
var camera := CameraOmbro.new()
var breu := Breu.new()
var fogos := Fogos.new()
var solidos := Solidos.new()
var hud := Hud.new()
var menu := Menu.new()
var som := Som.new()
var opcoes: Opcoes
var pontos := Pontos.new()
var moradores := Moradores.new()
var achados := Achados.new()
var missoes := Missoes.new()
var montaria: Montaria
var fechado := false                        ## dentro da cripta ou da nave
var conduz := true                          ## ha uma pessoa no teclado; falso nos roteiros de teste
var tempo_morto := 0.0
var jogado := 0.0
var _vez := 0.0
var _encontros := {}                        ## celula de 160 m -> minuto de jogo em que foi usada
var _fogo_perto: Fogos.Fogo
var _sorte := RandomNumberGenerator.new()
var _salvar_em := 300.0
var _chocalhou_em := 0.0
var _trouxa: Node3D
var chuva := 0.0                            ## segundos que faltam
var _chuva_em := 1500.0
var _gotas: GPUParticles3D
var _coberto := false
var _estoque := {}                          ## loja|item -> [dia, quantos ja saiu]
var _era_noite := false
var _mare_em := 900.0
var _mare_avisou := false
var _agendadas: Array = []                  ## [segundos, o que fazer]

func montar(ficha: Ficha, e: Estado = null, m: Mochila = null, o: Opcoes = null) -> void:
	Comando.registrar()
	opcoes = o if o else Opcoes.new()
	if e:
		estado = e
	if not estado.marcas.has("fama"):
		estado.marcas["fama"] = {}
	for k: String in ["irmandade", "camara", "tropeiros"]:
		estado.marcas.fama[k] = int(estado.marcas.fama.get(k, 0))
	add_child(mundo)
	Graus.preparar()
	Boneco.preparar(mundo.mat_objeto)
	Criatura.mundo = estado
	Zonas.limpar()
	mundo.rever_luzes(estado)
	fogos.abrir(mundo, estado)
	add_child(fogos)
	solidos.abrir(mundo.pecas, mundo.matas, get_world_3d().space)
	add_child(solidos)
	add_child(camera)
	add_child(som)
	pontos.mundo = mundo
	add_child(pontos)
	breu.mundo = mundo
	breu.estado = estado
	var tela := CanvasLayer.new()
	add_child(tela)
	hud.jogo = self
	tela.add_child(hud)
	menu.jogo = self
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	tela.add_child(menu)
	_por_jogador(ficha, m)
	add_child(breu)
	breu.mudou_de_grau.connect(_mudou_de_grau)
	breu.acabou_o_oleo.connect(func() -> void: hud.avisar("O óleo acabou", "Volte à luz antes que o Breu esqueça você"))
	fogos.acendeu.connect(_acendeu)
	moradores.abrir(mundo, estado, jog)
	add_child(moradores)
	achados.abrir(mundo, estado, jog)
	achados.pegou.connect(func(n: String, q: int) -> void:
		hud.ganhou(n, q)
		som.tocar("pegar"))
	add_child(achados)
	_gotas = Jogo._fazer_gotas()
	add_child(_gotas)
	mundo.terreno.collision.mode = Terrain3DCollision.DYNAMIC_GAME
	mundo.terreno.collision.radius = 96
	_sorte.randomize()
	add_child(missoes)
	opcoes.aplicar(self)
	_era_noite = estado.noite()

func _por_jogador(ficha: Ficha, m: Mochila = null) -> void:
	var antes := jog
	jog = Jogador.new(ficha, m)
	jog.camera = camera
	jog.manda = conduz
	add_child(jog)
	camera.quem = jog
	camera.camera.make_current()
	breu.jog = jog
	if antes:
		jog.global_position = antes.global_position
		jog._rumo = antes._rumo
		jog.boneco.rotation.y = antes._rumo
		antes.queue_free()
		moradores.jog = jog
		achados.jog = jog
	jog.acertou.connect(func(c: Node3D, d: float, cr: bool) -> void:
		hud.numero(c.global_position, d, cr)
		som.em("acerto_forte" if cr else "acerto", c.global_position))
	jog.recebeu.connect(func(r: String, _d: float) -> void: som.em({"aparou": "aparou", "bloqueou": "bloqueou", "bloquearam": "bloqueou", "quebrou": "quebrou", "acertou": "apanhou"}.get(r, ""), jog.global_position))
	jog.gesto_de.connect(func(g: String) -> void: som.em({"golpe": "vento", "flecha": "flecha", "esquiva": "rolar", "usar": "pegar", "avivar": "acender"}.get(g, ""), jog.global_position))
	jog.morreu.connect(_morreu)
	jog.acoes.negou.connect(func(t: String) -> void: hud.negar(t))
	jog.acoes.fez.connect(_fez)
	jog.chamou_montaria.connect(_chamar_montaria)
	jog.mochila.fabricou.connect(func(n: String) -> void: missoes.evento("fabricou", n))
	jog.acendeu_de_longe.connect(_acender_de_longe)
	ficha.subiu_de_nivel.connect(func(_n: int) -> void: som.tocar("nivel"))

## A classe escolhida na cripta: troca o corpo e a mochila de partida.
func comecar_como(classe: String) -> void:
	var velha := jog.ficha
	var f := Jogo.ficha_de_partida(classe, velha.feminino)
	f.pele = velha.pele
	f.candeeira = velha.candeeira
	f.oleo = 30.0
	_por_jogador(f, Jogo.mochila_de_partida(f))

static func ficha_de_partida(classe: String, fem := false) -> Ficha:
	var f := Ficha.nova(classe, fem)
	var arma := func(familia: String, nome: String) -> Dictionary: return {nome = nome, familia = familia, nivel = 1, raridade = "Simples", melhoria = 0, feita = false}
	match classe:
		"vaqueiro":
			f.armas.assign([{mao = arma.call("lanca", "Guiada de Vaqueiro"), secundaria = "escudo", secundaria_nome = "Rodela de Sola"}, {mao = arma.call("facao", "Facão de Roçado")}])
		"mateiro":
			f.armas.assign([{mao = arma.call("arco", "Arco de Caça")}, {mao = arma.call("facao", "Facão de Roçado")}])
		"acendedor":
			f.armas.assign([{mao = arma.call("vara", "Vara de Acender")}])
	for p: String in Ficha.PARTES:
		f.armadura[p] = {categoria = "media" if classe == "vaqueiro" else "leve", nivel = 1}
	f.encher()
	return f

static func mochila_de_partida(f: Ficha) -> Mochila:
	var m := Mochila.new(f)
	m.por("Caldo de Mocotó", 2 if f.classe == "vaqueiro" else 1)
	m.por("Óleo de Mamona", 3 if f.classe == "acendedor" else 1)
	if f.classe == "mateiro":
		m.por("Flecha de Caça", 30)
	m.por("Garrafada de Arnica", 1)
	m.rapidos[1] = "Óleo de Mamona"
	return m

func por_em(x: float, z: float, olhando: float) -> void:
	_colocar(Vector3(x, mundo.altura(x, z) + 0.3, z), olhando)

func _colocar(p: Vector3, olhando: float) -> void:
	jog.apear()
	jog.global_position = p
	jog.velocity = Vector3.ZERO
	jog._rumo = olhando
	jog.boneco.rotation.y = olhando
	camera.assentar(olhando)
	camera.seguir(0.016)
	if not fechado:
		mundo.seguir(camera.camera, true)
		solidos.seguir(jog.global_position, true)
	if estado.ultimo_fogo == Vector3.ZERO and not fechado:
		estado.ultimo_fogo = jog.global_position

func entrar_em(p: Vector3, olhando: float) -> void:
	fechado = true
	breu.forcado = 1
	_colocar(p, olhando)

func sair_do_interior() -> void:
	fechado = false
	breu.forcado = -1
	var m := Gente.onde("Belinha Souto")
	por_em(m[0].x + 1.5, m[0].y + 1.5, 0.0)
	estado.ultimo_fogo = _fogo_da_cidade()
	var p := Caderno.gente("Anselmo Brandão") - jog.global_position
	camera.assentar(atan2(-p.x, -p.z))

func _fogo_da_cidade() -> Vector3:
	return fogos.da_vila("Candelária").onde + Vector3(2.4, 0.2, 2.4)

# ---------------------------------------------------------------- a cada quadro
func _process(dt: float) -> void:
	if jog == null or get_tree().paused:
		return
	camera.seguir(dt)
	if not fechado:
		mundo.seguir(camera.camera)
	fogos.seguir(camera.camera.global_position, dt)
	som.seguir(self, dt)

func _physics_process(dt: float) -> void:
	if jog == null:
		return
	jogado += dt
	breu.passo(dt)
	if not fechado:
		solidos.seguir(jog.global_position)
		var chao := mundo.altura(jog.global_position.x, jog.global_position.z)
		if jog.global_position.y < chao - 1.5 and mundo.piso_livre(jog.global_position):
			jog.global_position.y = chao + 0.2
			jog.velocity.y = 0.0
		_agua(dt)
	for a: Array in _agendadas.duplicate():
		a[0] -= dt
		if a[0] <= 0.0:
			_agendadas.erase(a)
			a[1].call()
	if jog.estado == Jogador.MORTO:
		tempo_morto += dt
		if tempo_morto > 3.6:
			_renascer()
		return
	moradores.passo(dt)
	missoes.passo_do_tempo(dt)
	if not fechado:
		achados.passo(dt)
		_tempo(dt)
	if jog.montado():
		montaria.olhar_adiante(estado, dt)
	_vez -= dt
	if _vez <= 0.0:
		_vez = 0.4
		_fogo_perto = fogos.mais_perto(jog.global_position) if not fechado else null
		if not fechado:
			_povoar()
			_onde_estou()
		_alforje()
		_anel_de_chocalho()
		_mostrar_trouxa()
	if jog.comando.quer("montaria"):
		_chamar_montaria(60.0)
	if not jog.montado() and jog.estado == Jogador.LIVRE and jog.comando.quer("interagir"):
		_interagir()

func _agua(dt: float) -> void:
	var p := jog.global_position
	var molha := mundo.na_agua(p.x, p.z) and p.y < mundo.nivel_da_agua(p.x, p.z) - 0.25
	jog.na_agua = molha
	if not molha:
		return
	jog.efeitos.aplicar("Molhado")
	var fundo := mundo.nivel_da_agua(p.x, p.z) - mundo.altura(p.x, p.z)
	if fundo > 1.3:                         # agua funda: nada na superficie, gastando folego
		jog.global_position.y = maxf(p.y, mundo.nivel_da_agua(p.x, p.z) - 1.25)
		jog.velocity.y = maxf(jog.velocity.y, 0.0)
		jog.apear()
		jog._gastar(8.0 * dt)
		if jog.ficha.folego <= 0.0:
			jog.ficha.vida = minf(jog.ficha.vida, jog.ficha.vida_max() * 0.5)
			jog.ficha.folego = 20.0
			var q := _margem(p)
			hud.avisar("Sem fôlego", "A água devolve você à margem", 3.0)
			por_em(q.x, q.z, jog._rumo)

func _margem(p: Vector3) -> Vector3:
	for r in range(6, 400, 6):
		for k in 12:
			var q := p + Vector3(cos(k * TAU / 12), 0, sin(k * TAU / 12)) * r
			if not mundo.na_agua(q.x, q.z):
				return q
	return estado.ultimo_fogo

## De vez em quando chove de tres a cinco minutos: a luz encolhe, o fogo perde forca e quem esta ao relento se molha.
func chover(seg: float) -> void:
	chuva = seg
	hud.avisar("Começou a chover", "A luz alcança menos e o fogo perde força", 3.4)

func _chove(dt: float) -> void:
	_chuva_em -= dt
	if _chuva_em <= 0.0:
		_chuva_em = _sorte.randf_range(1500.0, 2600.0)
		chover(_sorte.randf_range(180.0, 300.0))
	chuva = maxf(0.0, chuva - dt)
	_gotas.emitting = chuva > 0.0
	breu.chovendo = chuva > 0.0
	Acoes.fogo_na_chuva = 0.75 if chuva > 0.0 else 1.0
	if chuva <= 0.0:
		return
	_gotas.global_position = camera.camera.global_position + Vector3.UP * 9.0
	if Engine.get_physics_frames() % 20 == 0:
		var p := jog.global_position + Vector3.UP * 1.9
		_coberto = not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * 14.0, 1)).is_empty()
	if not _coberto:
		jog.efeitos.aplicar("Molhado")
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if not c.efeitos.tem("Molhado"):
			c.efeitos.aplicar("Molhado")

static func _fazer_gotas() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = 2600
	g.lifetime = 0.9
	g.preprocess = 0.9
	g.emitting = false
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3(-18, -16, -18), Vector3(36, 24, 36))
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(15, 1, 15)
	p.direction = Vector3(0.08, -1, 0)
	p.spread = 2.0
	p.initial_velocity_min = 17.0
	p.initial_velocity_max = 21.0
	p.gravity = Vector3.ZERO
	g.process_material = p
	var q := QuadMesh.new()
	q.size = Vector2(0.016, 0.70)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_color = Color(0.80, 0.86, 0.94, 0.40)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA     # gota colada na camera vira coluna
	m.distance_fade_min_distance = 2.5
	m.distance_fade_max_distance = 6.0
	q.material = m
	g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g

## Manha, noite, mare de Breu e salvamento de tempos em tempos.
func _tempo(dt: float) -> void:
	_chove(dt)
	if _era_noite and not estado.noite():
		missoes.evento("amanheceu", null)
	_era_noite = estado.noite()
	_salvar_em -= dt
	if _salvar_em <= 0.0 and jog.em_combate <= 0.0:
		salvar_sozinho()
	if estado.mare > 0.0 or estado.grandes.has(Dados.regiao_em(jog.global_position)) or not missoes.feita("legua"):
		return
	_mare_em -= dt
	if _mare_em < 30.0 and not _mare_avisou:
		_mare_avisou = true
		som.tocar("mare")
		hud.avisar("O vento mudou", "Maré de Breu em 30 segundos. Procure um fogo.", 5.0)
	if _mare_em <= 0.0:
		_mare_em = _sorte.randf_range(1300.0, 2000.0)
		_mare_avisou = false
		estado.mare = 300.0

func pausar(sim: bool) -> void:
	if is_inside_tree():
		get_tree().paused = sim
	jog.manda = conduz and not menu.visible
	jog.conversando = menu.visible and menu.aba == "Conversa"
	breu.parado = menu.visible
	hud.visible = not menu.visible
	camera.espelho = menu.visible and menu.aba == "Espelho"
	if not menu.visible:
		camera.olhar_para(Vector3.INF)
	if menu.visible:
		jog.comando.largar()

# ---------------------------------------------------------------- interagir: o que estiver mais perto
func convite() -> String:
	if jog.montado() or jog.estado != Jogador.LIVRE or menu.visible:
		return ""
	var c := _rendido()
	if c:
		return "Poupar"
	if _junto_da_trouxa():                  # vem antes de tudo: nada pode tampar o que se perdeu
		return "Pegar a trouxa"
	var p := pontos.mais_perto(jog.global_position)
	if p:
		return p.convite
	var n := moradores.mais_perto(jog.global_position)
	if n:
		return "Falar com " + n if n in Gente.LISTA else n
	if fechado:
		return ""
	var a := achados.mais_perto(jog.global_position)
	if a:
		return achados.convite(a)
	if montaria and montaria.visible and montaria.global_position.distance_to(jog.global_position) < 2.8:
		return "Montar"
	return _convite_do_fogo()

func _interagir() -> void:
	var c := _rendido()
	if c:
		c.poupar()
		jog.ficha.vintens += 2 * c.nivel
		hud.ganhou("vinténs", 2 * c.nivel)
		return
	if _junto_da_trouxa():
		jog.ficha.vintens += int(estado.trouxa.vintens)
		hud.ganhou("vinténs", int(estado.trouxa.vintens))
		som.tocar("pegar")
		estado.trouxa = {}
		return
	var p := pontos.mais_perto(jog.global_position)
	if p:
		som.tocar("pegar")
		p.usar.call()
		return
	var n := moradores.mais_perto(jog.global_position)
	if n:
		missoes._linhas.clear()
		menu.abrir("Conversa", n)
		return
	if fechado:
		return
	var a := achados.mais_perto(jog.global_position)
	if a:
		achados.pegar(a)
	elif montaria and montaria.visible and montaria.global_position.distance_to(jog.global_position) < 2.8:
		jog.montar(montaria)
	elif _fogo_perto:
		_usar_fogo(_fogo_perto)

## O pano amarrado que fica no lugar da morte, com uma brasa fraca para se achar no escuro.
func _mostrar_trouxa() -> void:
	if estado.trouxa.is_empty():
		if _trouxa:
			_trouxa.queue_free()
			_trouxa = null
		return
	if _trouxa == null:
		var o := Obra.new()
		o.torno(Vector3.ZERO, [[.0, 0], [.20, .02], [.27, .14], [.22, .27], [.07, .35], [.05, .40], [.12, .50], [.0, .49]], 12, "pano", "c1")
		_trouxa = o.erguer(Color("#a6663d"))
		var l := OmniLight3D.new()
		l.light_color = Color("#ffb45c")
		l.omni_range = 4.0
		l.light_energy = 1.2
		l.position.y = 0.8
		_trouxa.add_child(l)
		add_child(_trouxa)
	_trouxa.global_position = _da_trouxa()

func _junto_da_trouxa() -> bool:
	return not fechado and not estado.trouxa.is_empty() and _da_trouxa().distance_to(jog.global_position) < 2.4

func _da_trouxa() -> Vector3:
	return Vector3(estado.trouxa.onde[0], estado.trouxa.onde[1], estado.trouxa.onde[2])

func _rendido() -> Criatura:
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c.estado == Criatura.RENDIDA and c.global_position.distance_to(jog.global_position) < 2.6:
			return c
	return null

# ---------------------------------------------------------------- fogos
func _convite_do_fogo() -> String:
	var f := _fogo_perto
	if f == null or f.tipo == "acampamento":
		return ""
	if f.aceso:
		return "Descansar junto ao fogo"
	if f.tipo == "grande_lume":
		return ""
	var porque := _nao_acende(f)
	return porque if porque else "Acender (%d medidas)" % int(custo_do_fogo(f))

func custo_do_fogo(f: Fogos.Fogo) -> float:
	return maxf(0.0, fogos.custo(f) - (2.0 if jog.ficha.pecas_do("Brim da Matriz") >= 4 else 0.0))

func _nao_acende(f: Fogos.Fogo) -> String:
	if f.tipo == "praca" and f.id == "Arraial do Pequi" and not missoes.feita("leitoes"):
		return "A Porca ainda ronda Arraial do Pequi"
	if _guardas(f.onde) > 0:
		return "Há gente demais no escuro para acender"
	if jog.ficha.oleo < custo_do_fogo(f):
		return "Falta óleo: pede %d medidas" % int(custo_do_fogo(f))
	return ""

func _guardas(p: Vector3) -> int:
	return get_tree().get_nodes_in_group("criaturas").filter(func(c: Criatura) -> bool: return not c.morta and c.do_breu() and c.global_position.distance_to(p) < 22.0).size()

func _usar_fogo(f: Fogos.Fogo) -> void:
	if f.aceso and f.tipo != "acampamento":
		descansar(f)
		menu.abrir("Fogo", f.tipo)
	elif not f.aceso and f.tipo != "grande_lume" and _nao_acende(f) == "":
		fogos.acender(f, jog.ficha, custo_do_fogo(f))

func descansar(f: Fogos.Fogo) -> void:
	fogos.descansar(f, jog.ficha)
	jog.descansou()
	if montaria and montaria.foge > 0.0:
		montaria.foge = 0.0
		montaria.global_position = jog.global_position + Vector3(4, 0, 4)
	if f.tipo == "praca" and Dados.povoado(f.id).get("t", "") == "cidade" or f.tipo == "praca" and estado.vila(f.id) == Estado.HABITADA:
		jog.ficha.descansado = 1200.0
	_limpar_criaturas()
	_encontros.clear()
	salvar_sozinho()

func _acender_de_longe(p: Vector3, r: float) -> void:
	for f in fogos.lista:
		if not f.aceso and f.tipo != "grande_lume" and Vector2(f.onde.x - p.x, f.onde.z - p.z).length() < r and _nao_acende(f) == "":
			fogos.acender(f, jog.ficha, custo_do_fogo(f))
			return

## Chamado pela historia, depois de dito o nome.
func acender_grande(f: Fogos.Fogo) -> void:
	fogos.acender(f, jog.ficha, 0.0)

func _acendeu(tipo: String, nome: String, onde: Vector3) -> void:
	var n := nivel_em(onde)
	som.tocar("lume")
	if tipo == "lume_menor":
		jog.ficha.fagulhas += 1
		ganhar(20 * n)
		hud.avisar("Lume aceso", "Uma Fagulha, e o Breu recua quinhentos metros")
	elif tipo == "grande_lume":
		ganhar(150 * 6)
		if "Rastilho" not in jog.ficha.magias:
			jog.ficha.magias.append("Rastilho")
			hud.ganhou("Magia: Rastilho", 1)
		hud.avisar(nome, "A região inteira tem luz de novo", 6.0)
		moradores.rever_vilas()
	elif tipo == "praca":
		hud.avisar(nome.trim_prefix("Fogo de praça de ") + " tem luz de novo", "Falta o povo voltar", 4.5)
		moradores.rever_vilas()
	if tipo != "grande_lume":
		estado.ultimo_fogo = onde + Vector3(2.4, 0.2, 2.4)
	jog.ficha.oleo = maxf(jog.ficha.oleo, jog.ficha.reservatorio() * (1.0 if tipo != "praca" else 0.5))
	camera.tremer(0.7)
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):        # os Esquecidos por perto veem o fogo e descansam
		if c.dados.natureza == "esquecido" and not c.morta and c.global_position.distance_to(onde) < Graus.LUME_M:
			c._morrer()
	for f in fogos.lista:
		if f.onde == onde and f.tipo == tipo:
			missoes.evento("acendeu", f)
	rever_vilas()
	salvar_sozinho()

func junto_ao_fogo() -> bool:
	return _fogo_perto != null and _fogo_perto.aceso and _fogo_perto.tipo != "acampamento"

func nome_do_fogo(f: Fogos.Fogo) -> String:
	if f.tipo == "grande_lume":
		return f.nome
	var perto := {}
	var d := INF
	for v: Dictionary in Dados.mundo.povoados:
		var q := Vector2(v.x - f.onde.x, v.z - f.onde.z).length()
		if q < d:
			d = q
			perto = v
	return "Lume da capelinha" if int(f.id) == Principais.CAPELINHA else "Lume perto de " + perto.n

func viajar(f: Fogos.Fogo) -> void:
	hud.escurecer()
	_limpar_criaturas()
	_encontros.clear()
	estado.hora = fmod(estado.hora + 0.02, 1.0)
	var p := f.onde + Vector3(3.2, 0, 3.2) * (4.0 if f.tipo == "grande_lume" else 1.0)
	por_em(p.x, p.z, atan2(f.onde.x - p.x, f.onde.z - p.z) + PI)
	estado.ultimo_fogo = jog.global_position

func viajar_pela_tropa(vila: String) -> void:
	var v := Dados.povoado(vila)
	hud.escurecer()
	por_em(v.praca[0] + 6.0, v.praca[1] + 6.0, 0.0)

func esperar() -> void:
	hud.escurecer()
	if estado.noite():
		estado.hora = 0.02
		estado.dia += 1
		_era_noite = false
		missoes.evento("amanheceu", null)
	else:
		estado.hora = 0.70

# ---------------------------------------------------------------- vilas
## Uma vila acesa volta a ter gente quando a missao dela termina e o Lume menor mais perto arde.
func rever_vilas() -> void:
	for id: String in Secundarias.LISTA:
		var s: Dictionary = Secundarias.LISTA[id]
		if s.has("vila") and missoes.feita(id) and estado.vila(s.vila) == Estado.ACESA and _lume_da_vila(s.vila).aceso:
			estado.vilas[s.vila] = Estado.HABITADA
			estado.marcas.fama.tropeiros += 1
			hud.avisar("%s tem gente de novo" % s.vila, "Janela acesa, porta aberta e %s funcionando" % Tabelas.t().vilas[s.vila].estacao, 6.0)
			som.tocar("missao")
			mundo.rever_luzes(estado)
			moradores.rever_vilas()

## O Lume menor mais perto, dentro da mesma regiao.
func _lume_da_vila(nome: String) -> Fogos.Fogo:
	var v := Dados.povoado(nome)
	var melhor: Fogos.Fogo = null
	var m := INF
	for f in fogos.lista:
		if f.tipo == "lume_menor" and f.regiao == int(v.r):
			var d := Vector2(f.onde.x - v.x, f.onde.z - v.z).length()
			if d < m:
				m = d
				melhor = f
	return melhor

func o_que_falta_na_vila(nome: String) -> String:
	var l := []
	if estado.vila(nome) == Estado.ABANDONADA:
		l.append("acender o fogo da praça")
	if not _lume_da_vila(nome).aceso:
		l.append("acender o Lume menor mais perto")
	return "" if l.is_empty() else "\nPara %s voltar a ter gente falta também %s." % [nome, " e ".join(PackedStringArray(l))]

func vilas_habitadas() -> int:
	return estado.vilas.values().filter(func(v: int) -> bool: return v == Estado.HABITADA).size()

# ---------------------------------------------------------------- lojas
func estoque(loja: String, item: String) -> int:
	if Tabelas.item(item).get("tipo", "") != "material":
		return 99
	var q: Array = _estoque.get(loja + "|" + item, [estado.dia, 0])
	return Mochila.ESTOQUE_DIA - (int(q[1]) if int(q[0]) == estado.dia else 0)

func baixar_estoque(loja: String, item: String) -> void:
	var resta := estoque(loja, item)
	_estoque[loja + "|" + item] = [estado.dia, Mochila.ESTOQUE_DIA - resta + 1]

## Zefa bate o proximo grau da arma em uso, sem custo.
func melhoria_de_presente() -> void:
	var a: Dictionary = jog.ficha.arma()
	if a.get("nome", "") and int(a.get("melhoria", 0)) < 5:
		a.melhoria = int(a.get("melhoria", 0)) + 1
		hud.avisar("%s +%d" % [a.nome, a.melhoria], "Obra de Zefa Mourão", 3.4)

func fama(q: String) -> int:
	return int(estado.marcas.fama.get(q, 0))

static func grau_de_fama(v: int) -> String:
	return "Amigo" if v >= FAMA_AMIGO else "Conhecido" if v >= FAMA_CONHECIDO else "Estranho"

# ---------------------------------------------------------------- experiencia e morte
func ganhar(q: int) -> void:
	var antes := jog.ficha.nivel
	var teto := opcoes.nivel_maximo()
	if antes >= teto:
		return
	jog.ficha.ganhar_xp(q)
	if jog.ficha.nivel > antes:
		hud.avisar("Nível %d" % jog.ficha.nivel, "Distribua os pontos junto a um fogo aceso")

func _morreu() -> void:
	tempo_morto = 0.0
	som.tocar("morte")
	menu.fechar()

func _renascer() -> void:
	if breu.grau > 0 and not fechado and opcoes.deixa_trouxa():
		var metade := jog.ficha.vintens / 2
		if metade > 0:
			estado.trouxa = {onde = [jog.global_position.x, jog.global_position.y, jog.global_position.z], vintens = metade}
			jog.ficha.vintens -= metade
	_limpar_criaturas()
	_encontros.clear()
	if is_instance_valid(missoes.seguindo) and not fechado:
		missoes.seguindo.global_position = estado.ultimo_fogo
	tempo_morto = 0.0
	if fechado:
		jog.renascer(jog.global_position)
		jog.ficha.oleo = 30.0
	else:
		var p := estado.ultimo_fogo
		jog.renascer(p)
		por_em(p.x, p.z, jog._rumo)
	missoes.evento("morreu", null)

## So avisa quando a passagem importa: da luz para o escuro, do escuro para a luz, e ao piorar.
func _mudou_de_grau(de: int, para: int) -> void:
	if fechado:
		return
	if de == 0:
		hud.avisar(Graus.NOMES[para], "A candeia começa a gastar óleo", 2.6)
		som.tocar("breu")
	elif para == 0:
		hud.avisar("De volta à luz", "", 2.0)
	elif para > de:
		hud.avisar(Graus.NOMES[para], "O óleo gasta mais depressa", 2.2)

func _fez(n: String) -> void:
	som.em({"Clarão": "clarao", "Lâmina Acesa": "acender", "Tição": "acender", "Rastilho": "clarao", "Revelar": "revelar", "Laço": "vento", "Pavio": "acender"}.get(n, "magia"), jog.global_position)
	if n == "Revelar":
		var r := jog.acoes.alcance_de_revelar()
		var q := pontos.revelar(jog.global_position, r)
		if q > 0:
			hud.avisar("Algo apareceu", "", 2.0)
		missoes.evento("revelou", q)
		_ver_o_fogo_longe()

## Ver o Fogo Longe: do alto, marca os Lumes e pracas apagados.
func _ver_o_fogo_longe() -> void:
	var longe := Habilidades.valor(jog.ficha, "Ver o Fogo Longe", [400.0, 700.0, 1000.0])
	if longe <= 0.0 or jog.em_combate > 0.0:
		return
	var p := jog.global_position
	var alto := 0.0
	for k in 8:
		alto += mundo.altura(p.x + cos(k * 0.785) * 120.0, p.z + sin(k * 0.785) * 120.0) / 8.0
	if p.y < alto + 6.0:
		return
	for f in fogos.lista:
		if not f.aceso and f.tipo in ["lume_menor", "praca"] and f.onde.distance_to(p) < longe:
			estado.vistos["f%s" % str(f.id)] = true

# ---------------------------------------------------------------- montaria
func _chamar_montaria(longe: float) -> void:
	if not estado.marcas.has("burro") or fechado:
		return
	if montaria == null:
		_criar_burro(jog.global_position - jog.frente() * 25.0)
	if montaria.foge > 0.0:
		hud.negar("O burro fugiu. Volta no próximo fogo")
		return
	som.em("assobio", jog.global_position)
	if montaria.global_position.distance_to(jog.global_position) > maxf(longe, 60.0):
		montaria.global_position = jog.global_position - jog.frente() * 45.0
	montaria.chamar(jog)

func _criar_burro(p: Vector3) -> void:
	montaria = Montaria.new()
	montaria.mundo = mundo
	add_child(montaria)
	montaria.global_position = p
	montaria.recusou.connect(func() -> void: hud.avisar("O burro refuga", "Não entra no Breu Grosso. Desça e siga a pé.", 3.4))

## O Anel de Chocalho avisa de quem esta perto e ainda nao viu o jogador.
func _anel_de_chocalho() -> void:
	if not jog.ficha.usa("Anel de Chocalho") or jogado < _chocalhou_em:
		return
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if not c.morta and not c.viu and c.global_position.distance_to(jog.global_position) < 15.0:
			_chocalhou_em = jogado + 2.5
			som.em("chocalho", jog.global_position, -6.0)
			return

## Perto do burro, o que se leva vai no alforje.
func _alforje() -> void:
	var perto := montaria != null and montaria.visible and montaria.global_position.distance_to(jog.global_position) < 30.0
	jog.mochila.alforje_livre = (Montaria.ALFORJE + (20.0 if estado.marcas.has("cangalha") else 0.0)) if perto else 0.0
	jog.mochila.oleos_max = Mochila.OLEOS_MAX * 2 if perto else Mochila.OLEOS_MAX

# ---------------------------------------------------------------- criaturas
const NIVEIS := [[1, 5], [6, 9], [35, 39], [10, 13], [14, 18], [30, 34], [19, 23], [24, 29]]
## quem aparece nos Campos: especie, quantos, peso, e quando: "breu" (so onde ha Breu), "noite", "campo" (longe da estrada)
const GRUPOS := [["sem_nome", 3, 5, "breu"], ["sem_nome+vulto", 3, 4, "breu"], ["queixada", 4, 4, "campo"], ["guara", 1, 3, "noite"], ["cascavel", 2, 3, "campo"], ["tamandua", 1, 2, "campo"], ["bandoleiro", 3, 2, ""], ["fatuo+cascavel", 1, 2, "noite"]]

static func nivel_em(p: Vector3) -> int:
	var n: Array = NIVEIS[Dados.regiao_em(p)]
	var c: Dictionary = Dados.povoado("Candelária")
	if n[0] == 1:                          # nos Campos, o nivel cresce com a distancia da capital
		return clampi(1 + int(Vector2(p.x - c.x, p.z - c.z).length() / 650.0), 1, 5)
	return (n[0] + n[1]) / 2

func _limpar_criaturas() -> void:
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if not c.de_missao or jog.estado == Jogador.MORTO:
			c.remove_from_group("criaturas")
			c.queue_free()
	Criatura._na_vez.clear()

func _povoar() -> void:
	var p := jog.global_position
	var vivas := 0
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if not c.de_missao and c.global_position.distance_to(p) > SOME_M:
			c.queue_free()
		elif not c.morta:
			vivas += 1
	if vivas >= MAX_VIVAS or is_instance_valid(hud.o_chefe):
		return
	var minuto := int(jogado / 60.0)
	for i in 3:
		var a := _sorte.randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * GRUPO_M * _sorte.randf_range(0.75, 1.0)
		var cel := Vector2i(floori(q.x / 160.0), floori(q.z / 160.0))
		if _encontros.has(cel) and minuto - int(_encontros[cel]) < 20:
			continue
		_encontros[cel] = minuto
		if _sorte.randf() > 0.55 or Graus.luz_forte(Vector2(q.x, q.z), estado):
			continue
		_um_grupo(q)
	for f in fogos.lista:                  # quem guarda os Lumes apagados e as vilas
		if f.aceso or f.onde.distance_to(p) > GRUPO_M or f.tipo not in ["lume_menor", "praca"]:
			continue
		var k := "guarda%s" % str(f.id)
		if not _encontros.has(k):
			_encontros[k] = minuto
			var l := nascer("sem_nome", f.onde, 3, 5.0)
			if f.tipo == "praca" or nivel_em(f.onde) >= 3:
				l += nascer("vulto", f.onde + Vector3(6, 0, 4), 1, 1.0)
			_juntar(l)
	_lugares_com_gente(p, minuto)

func _um_grupo(q: Vector3) -> void:
	var g := Graus.em(Vector2(q.x, q.z), estado)
	var estrada := Graus.na_estrada(Vector2(q.x, q.z), 30.0)
	var bons := []
	for x: Array in GRUPOS:
		if chuva > 0.0 and (x[0].contains("cascavel") or x[0].contains("fatuo")):
			continue                        # cobra fica na toca, e o Fogo-Fatuo nao aparece
		if x[3] == "breu" and g < 2 or x[3] == "noite" and not estado.noite() or x[3] == "campo" and estrada:
			continue
		for i in x[2]:
			bons.append(x)
	if bons.is_empty():
		return
	var x: Array = bons[_sorte.randi() % bons.size()]
	var partes: PackedStringArray = x[0].split("+")
	var l := nascer(partes[0], q, int(x[1]), 3.5)
	if partes.size() > 1:
		l += nascer(partes[1], q + Vector3(5, 0, 5), 1 if partes[1] == "vulto" else 2, 3.0)
	elif partes[0] == "sem_nome" and estado.noite():
		l += nascer("vulto", q + Vector3(5, 0, 5), 1, 1.0)
	_juntar(l)

## Acampamentos tem bandoleiros; cavernas e ruinas, quem mora no escuro. Voltam em tres dias.
func _lugares_com_gente(p: Vector3, minuto: int) -> void:
	for i in Dados.mundo.lugares.size():
		var l: Array = Dados.mundo.lugares[i]
		if l[2] not in LUGARES or absf(l[0] - p.x) > GRUPO_M or absf(l[1] - p.z) > GRUPO_M or int(l[3]) != 0:
			continue
		var k := "lugar%d" % i
		if _encontros.has(k) or estado.vencidos.has(k) and estado.dia - int(estado.vencidos[k]) < 3 or i == Secundarias.CAMPO_DE_ROSALVO:
			continue
		_encontros[k] = minuto
		var o := Vector3(l[0], 0, l[1])
		var g: Array[Criatura] = []
		match l[2]:
			"acampamento":
				if not estado.marcas.get("anistia", false):
					g = nascer("bandoleiro", o, 3, 5.0)
			"ruina":
				g = nascer("sem_nome", o, 3, 8.0) + nascer("cascavel", o + Vector3(7, 0, -5), 2, 2.0)
			"caverna":
				g = nascer("vulto", o, 3, 11.0)
				if i != Secundarias.CAVERNA_DO_ARRANCA and estado.noite():
					g += nascer("arranca", o, 1, 12.0)
		_juntar(g)
		for c in g:
			c.set_meta("lugar", k)

func _juntar(l: Array[Criatura]) -> void:
	for c in l:
		c.grupo = l

func nascer(especie: String, onde: Vector3, quantos: int, raio := 4.0) -> Array[Criatura]:
	var l: Array[Criatura] = []
	for i in quantos:
		var a := i * TAU / quantos + _sorte.randf() * 0.8
		var x := onde.x + cos(a) * raio
		var z := onde.z + sin(a) * raio
		var y := mundo.altura(x, z)
		if is_nan(y) or y < 1.0 or mundo.na_agua(x, z):
			continue
		l.append(_por_criatura(especie, Vector3(x, y + 0.2, z), nivel_em(onde)))
	for c in l:
		c.grupo = l
	return l

func nascer_um(especie: String, onde: Vector3, nivel: int) -> Criatura:
	return _por_criatura(especie, onde if fechado else Vector3(onde.x, mundo.altura(onde.x, onde.z) + 0.3, onde.z), nivel)

func _por_criatura(especie: String, p: Vector3, nivel: int) -> Criatura:
	var c := Especies.criar(especie, nivel)
	c.position = p
	c.morreu_uma.connect(_morreu_uma)
	c.foi_embora.connect(_foi_embora)
	add_child(c)
	c._rumo = _sorte.randf() * TAU
	return c

func _morreu_uma(c: Criatura) -> void:
	ganhar(Ficha.xp_de_criatura(c.dados.faixa, c.nivel, jog.ficha.nivel))
	som.em("desfaz" if c.do_breu() else "cai", c.global_position)
	achados.deixar(c)
	jog.acoes.morreu_uma(c)
	missoes.evento("matou", c)
	_venceu_lugar(c)

func _foi_embora(c: Criatura) -> void:
	ganhar(Ficha.xp_de_criatura(c.dados.faixa, c.nivel, jog.ficha.nivel))
	if c.dados.natureza == "bicho":
		achados.deixar(c, 0.5)
	missoes.evento("espantou", c)
	_venceu_lugar(c)

func _venceu_lugar(c: Criatura) -> void:
	var k: String = c.get_meta("lugar", "")
	if not k:
		return
	for o: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if o != c and not o.morta and o.get_meta("lugar", "") == k:
			return
	estado.vencidos[k] = estado.dia
	ganhar(12 * nivel_em(c.global_position))
	hud.avisar("Lugar vencido", "", 2.4)

# ---------------------------------------------------------------- lugar, bussola e caderno
func _onde_estou() -> void:
	var p := jog.global_position
	for i in Dados.mundo.lugares.size():
		var l: Array = Dados.mundo.lugares[i]
		if l[2] in ["ruina", "caverna", "acampamento", "marco"] and not estado.vistos.has("l%d" % i) and Vector2(l[0] - p.x, l[1] - p.z).length() < 45.0:
			estado.vistos["l%d" % i] = true
			ganhar(5 * nivel_em(p))
			hud.lugar({"ruina": "Uma ruína", "caverna": "Uma caverna", "acampamento": "Um acampamento", "marco": "Um marco de estrada"}[l[2]])
	for v: Dictionary in Dados.mundo.povoados:
		if Vector2(v.x - p.x, v.z - p.z).length() < v.raio * 1.15:
			hud.lugar(v.n)
			if not estado.vistos.has(v.n):
				estado.vistos[v.n] = true
				ganhar(5 * nivel_em(p))
			return
	hud.lugar(Dados.mundo.regioes[Dados.regiao_em(p)])

## Um lugar perto que ainda nao esta no mapa, ou -1.
func lugar_por_ver(p: Vector3) -> int:
	var melhor := -1
	var m := INF
	for i in Dados.mundo.lugares.size():
		var l: Array = Dados.mundo.lugares[i]
		var d := Vector2(l[0] - p.x, l[1] - p.z).length()
		if l[2] in ["ruina", "caverna"] and not estado.vistos.has("l%d" % i) and d < m:
			m = d
			melhor = i
	return melhor

func marcas_de_missao() -> Array:
	return missoes.marcas() if missoes.jogo else []

func missoes_do_caderno() -> Array:
	return missoes.anotadas()

func conversa(nome: String) -> Dictionary:
	return missoes.conversa(nome)

func marcas_da_bussola() -> Array:
	var l := []
	if fechado:
		return l
	var p := jog.global_position
	var perto: Fogos.Fogo = null
	var m := 1500.0
	for f in fogos.lista:
		if f.tipo == "lume_menor":
			var d := f.onde.distance_to(p)
			if d < m and d > 14.0:
				m = d
				perto = f
	if perto:
		l.append({tipo = "fogo", nome = "Lume menor" if perto.aceso else "Lume apagado", onde = perto.onde})
	for v: Dictionary in Dados.mundo.povoados:
		var d := Vector2(v.x - p.x, v.z - p.z).length()
		if (estado.vistos.has(v.n) or v.n == "Candelária") and d > v.raio * 1.2 and d < 4000.0:
			l.append({tipo = "povoado", nome = v.n, onde = Vector3(v.x, 0, v.z)})
	if not estado.trouxa.is_empty():
		l.append({tipo = "trouxa", nome = "Trouxa", onde = _da_trouxa()})
	for z in Zonas.de("toco"):
		l.append({tipo = "toco", nome = "Toco de cera", onde = z.a})
	if estado.marcas.has("marca_x"):
		l.append({tipo = "marca", nome = "Destino", onde = Vector3(estado.marcas.marca_x, 0, estado.marcas.marca_z)})
	var q := missoes.marcada()
	for x: Dictionary in missoes.marcas():
		if x.id == q:
			l.append({tipo = "missao", nome = x.nome, onde = x.onde})
	return l

## Faz alguma coisa daqui a pouco, sem parar o jogo.
func daqui_a(seg: float, faz: Callable) -> void:
	_agendadas.append([seg, faz])

# ---------------------------------------------------------------- guardar
func retrato() -> Dictionary:
	return {ficha = jog.ficha.salvar(), mochila = jog.mochila.salvar(), estado = estado.salvar(), onde = [jog.global_position.x, jog.global_position.z, jog._rumo], jogado = jogado, estoque = _estoque,
		resumo = "%s, %s nível %d, dia %d" % [jog.ficha.nome, jog.ficha.nome_da_classe(), jog.ficha.nivel, estado.dia]}

func salvar(nome: String) -> bool:
	if fechado or jog.estado == Jogador.MORTO:
		return false
	var ok := Salvo.gravar(nome, retrato())
	hud.avisar("Jogo salvo" if ok else "Não consegui salvar", "" if ok else "Verifique o espaço em disco", 2.0)
	return ok

func salvar_sozinho() -> void:
	_salvar_em = 300.0
	if fechado or not conduz or jog.estado == Jogador.MORTO or not is_inside_tree():
		return
	Salvo.automatico(retrato())
	hud.salvou()

func retomar(d: Dictionary) -> void:
	jogado = d.get("jogado", 0.0)
	_estoque = d.get("estoque", {})
	missoes.abrir(self)
	moradores.rever_vilas()
	por_em(d.onde[0], d.onde[1], d.onde[2])
	if estado.marcas.has("burro"):
		_criar_burro(jog.global_position + Vector3(5, 0, 5))

func comecar_do_zero() -> void:
	estado.hora = 0.76
	missoes.abrir(self)
	missoes.ir("batismo", 1)

## Pula a cripta: comeca na praca, com a primeira missao em aberto.
func comecar_na_praca() -> void:
	missoes.abrir(self)
	estado.marcas.missoes["batismo"] = Missoes.FEITA
	estado.marcas.missoes["legua"] = 1
	var c := Dados.povoado("Candelária")
	por_em(c.praca[0] + 16, c.praca[1] + 14, 0.8)
