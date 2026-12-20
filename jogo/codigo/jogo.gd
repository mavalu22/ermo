class_name Jogo
extends Node3D
## Junta tudo: mundo, jogador, Breu, fogos, criaturas e tela.

const GRUPO_M := 95.0                       ## a que distancia um grupo aparece
const SOME_M := 190.0
const MAX_VIVAS := 18

var mundo := Mundo.new()
var estado := Estado.new()
var jog: Jogador
var camera := CameraOmbro.new()
var breu := Breu.new()
var fogos := Fogos.new()
var solidos := Solidos.new()
var hud := Hud.new()
var tempo_morto := 0.0
var _vez := 0.0
var _encontros := {}                        ## celula de 160 m -> dia em que foi usada
var _fogo_perto: Fogos.Fogo
var _sorte := RandomNumberGenerator.new()

func montar(ficha: Ficha, e: Estado = null) -> void:
	Comando.registrar()
	if e:
		estado = e
	add_child(mundo)
	Graus.preparar()
	Boneco.preparar(mundo.mat_objeto)
	mundo.rever_luzes(estado)
	fogos.abrir(mundo, estado)
	add_child(fogos)
	solidos.abrir(mundo.pecas, mundo.matas, get_world_3d().space)
	add_child(solidos)
	add_child(camera)
	jog = Jogador.new(ficha)
	jog.camera = camera
	add_child(jog)
	camera.quem = jog
	camera.camera.make_current()
	breu.jog = jog
	breu.mundo = mundo
	breu.estado = estado
	add_child(breu)
	var tela := CanvasLayer.new()
	add_child(tela)
	hud.jogo = self
	tela.add_child(hud)
	jog.acertou.connect(func(c: Node3D, d: float, cr: bool) -> void: hud.numero(c.global_position, d, cr))
	jog.morreu.connect(func() -> void: tempo_morto = 0.0)
	breu.mudou_de_grau.connect(_mudou_de_grau)
	breu.acabou_o_oleo.connect(func() -> void: hud.avisar("O óleo acabou", "Volte à luz antes que o Breu esqueça você"))
	fogos.acendeu.connect(_acendeu)
	mundo.terreno.collision.mode = Terrain3DCollision.DYNAMIC_GAME
	mundo.terreno.collision.radius = 96
	_sorte.randomize()

func por_em(x: float, z: float, olhando: float) -> void:
	jog.global_position = Vector3(x, mundo.altura(x, z) + 0.3, z)
	jog.velocity = Vector3.ZERO
	jog._rumo = olhando
	jog.boneco.rotation.y = olhando
	camera.assentar(olhando)
	camera.seguir(0.016)
	mundo.seguir(camera.camera, true)
	solidos.seguir(jog.global_position, true)
	if estado.ultimo_fogo == Vector3.ZERO:
		estado.ultimo_fogo = jog.global_position

func _process(dt: float) -> void:
	if jog == null:
		return
	camera.seguir(dt)
	mundo.seguir(camera.camera)
	fogos.seguir(camera.camera.global_position, dt)

func _physics_process(dt: float) -> void:
	if jog == null:
		return
	breu.passo(dt)
	solidos.seguir(jog.global_position)
	var chao := mundo.altura(jog.global_position.x, jog.global_position.z)
	if jog.global_position.y < chao - 1.5 and mundo.piso_livre(jog.global_position):
		jog.global_position.y = chao + 0.2
		jog.velocity.y = 0.0
	if jog.estado == Jogador.MORTO:
		tempo_morto += dt
		if tempo_morto > 3.6:
			_renascer()
		return
	_vez -= dt
	if _vez <= 0.0:
		_vez = 0.4
		_fogo_perto = fogos.mais_perto(jog.global_position)
		_povoar()
		_onde_estou()
	if _fogo_perto and jog.comando.quer("interagir"):
		_usar_fogo(_fogo_perto)

# ---------------------------------------------------------------- fogos
func convite() -> String:
	var f := _fogo_perto
	if f == null or f.tipo == "acampamento" or jog.estado != Jogador.LIVRE:
		return ""
	if f.aceso:
		return "Descansar junto ao fogo"
	if f.tipo == "grande_lume":
		return ""
	if _guardas(f.onde) > 0:
		return "Há gente demais no escuro para acender"
	if jog.ficha.oleo < fogos.custo(f):
		return "Falta óleo: pede %d medidas" % int(fogos.custo(f))
	return "Acender (%d medidas)" % int(fogos.custo(f))

func _guardas(p: Vector3) -> int:
	return get_tree().get_nodes_in_group("criaturas").filter(func(c: Criatura) -> bool: return not c.morta and c.global_position.distance_to(p) < 22.0).size()

func _usar_fogo(f: Fogos.Fogo) -> void:
	if f.aceso and f.tipo != "acampamento":
		fogos.descansar(f, jog.ficha)
		hud.avisar("Você descansa junto ao fogo", "Vida, cabaça e candeia cheias" if f.tipo != "praca" else "Vida e cabaça cheias")
		_limpar_criaturas()
		_encontros.clear()
	elif not f.aceso and f.tipo != "grande_lume" and _guardas(f.onde) == 0:
		fogos.acender(f, jog.ficha)

func _acendeu(tipo: String, nome: String, onde: Vector3) -> void:
	var n := nivel_em(onde)
	if tipo == "lume_menor":
		jog.ficha.fagulhas += 1
		_ganhar(20 * n)
		hud.avisar("Lume aceso", "Uma Fagulha, e o Breu recua quinhentos metros")
	elif tipo == "praca":
		hud.avisar(nome.trim_prefix("Fogo de praça de ") + " tem luz de novo", "A vila pode ser habitada")
	estado.ultimo_fogo = onde + Vector3(2.4, 0.2, 2.4)
	jog.ficha.oleo = maxf(jog.ficha.oleo, jog.ficha.reservatorio() * (1.0 if tipo != "praca" else 0.5))
	camera.tremer(0.7)
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):        # os Esquecidos por perto veem o fogo e descansam
		if c.dados.natureza == "esquecido" and not c.morta and c.global_position.distance_to(onde) < Graus.LUME_M:
			c._morrer()

func _ganhar(q: int) -> void:
	var antes := jog.ficha.nivel
	jog.ficha.ganhar_xp(q)
	if jog.ficha.nivel > antes:
		hud.avisar("Nível %d" % jog.ficha.nivel, "Distribua os pontos junto a um fogo aceso")

func _renascer() -> void:
	if breu.grau > 0:
		var metade := jog.ficha.vintens / 2
		estado.trouxa = {onde = [jog.global_position.x, jog.global_position.y, jog.global_position.z], vintens = metade}
		jog.ficha.vintens -= metade
	_limpar_criaturas()
	_encontros.clear()
	var p := estado.ultimo_fogo
	jog.renascer(p)
	por_em(p.x, p.z, jog._rumo)

## So avisa quando a passagem importa: da luz para o escuro, do escuro para a luz, e ao piorar.
func _mudou_de_grau(de: int, para: int) -> void:
	if de == 0:
		hud.avisar(Graus.NOMES[para], "A candeia começa a gastar óleo", 2.6)
	elif para == 0:
		hud.avisar("De volta à luz", "", 2.0)
	elif para > de:
		hud.avisar(Graus.NOMES[para], "O óleo gasta mais depressa", 2.2)

# ---------------------------------------------------------------- criaturas
const NIVEIS := [[1, 5], [6, 9], [35, 39], [10, 13], [14, 18], [30, 34], [19, 23], [24, 29]]

static func nivel_em(p: Vector3) -> int:
	var n: Array = NIVEIS[Dados.regiao_em(p)]
	var c: Dictionary = Dados.povoado("Candelária")
	if n[0] == 1:                          # nos Campos, o nivel cresce com a distancia da capital
		return clampi(1 + int(Vector2(p.x - c.x, p.z - c.z).length() / 650.0), 1, 5)
	return (n[0] + n[1]) / 2

func _limpar_criaturas() -> void:
	for c: Node in get_tree().get_nodes_in_group("criaturas"):
		c.queue_free()
	Criatura._na_vez.clear()

func _povoar() -> void:
	var p := jog.global_position
	var vivas := 0
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c.global_position.distance_to(p) > SOME_M:
			c.queue_free()
		elif not c.morta:
			vivas += 1
	if vivas >= MAX_VIVAS:
		return
	for i in 3:
		var a := _sorte.randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * GRUPO_M * _sorte.randf_range(0.75, 1.0)
		var cel := Vector2i(floori(q.x / 160.0), floori(q.z / 160.0))
		if _encontros.has(cel):
			continue
		_encontros[cel] = estado.dia
		var g := Graus.em(Vector2(q.x, q.z), estado)
		if g < 2 or _sorte.randf() > 0.55:
			continue
		nascer("sem_nome", q, _sorte.randi_range(2, 3))
	for f in fogos.lista:                  # quem guarda os Lumes apagados
		if f.tipo == "lume_menor" and not f.aceso and f.onde.distance_to(p) < GRUPO_M:
			var k := "lume%d" % f.id
			if not _encontros.has(k):
				_encontros[k] = estado.dia
				nascer("sem_nome", f.onde, 3, 5.0)

func nascer(especie: String, onde: Vector3, quantos: int, raio := 4.0) -> Array[Criatura]:
	var l: Array[Criatura] = []
	for i in quantos:
		var a := i * TAU / quantos + _sorte.randf() * 0.8
		var x := onde.x + cos(a) * raio
		var z := onde.z + sin(a) * raio
		var y := mundo.altura(x, z)
		if y < 1.0 or mundo.na_agua(x, z):
			continue
		var c := Criatura.new(especie, nivel_em(onde))
		c.position = Vector3(x, y + 0.2, z)
		c.rotation.y = 0.0
		c._rumo = _sorte.randf() * TAU
		c.morreu_uma.connect(_morreu_uma)
		add_child(c)
		l.append(c)
	return l

func _morreu_uma(c: Criatura) -> void:
	_ganhar(Ficha.xp_de_criatura(c.dados.faixa, c.nivel, jog.ficha.nivel))

# ---------------------------------------------------------------- lugar e bussola
func _onde_estou() -> void:
	var p := jog.global_position
	for v: Dictionary in Dados.mundo.povoados:
		if Vector2(v.x - p.x, v.z - p.z).length() < v.raio * 1.15:
			hud.lugar(v.n)
			estado.vistos[v.n] = true
			return
	hud.lugar(Dados.mundo.regioes[Dados.regiao_em(p)])

func marcas_da_bussola() -> Array:
	var l := []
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
		var o := Vector3(v.x, 0, v.z)
		if estado.vistos.has(v.n) and Vector2(v.x - p.x, v.z - p.z).length() > v.raio * 1.2 and Vector2(v.x - p.x, v.z - p.z).length() < 4000.0:
			l.append({tipo = "povoado", nome = v.n, onde = o})
	if not estado.trouxa.is_empty():
		l.append({tipo = "trouxa", nome = "Trouxa", onde = Vector3(estado.trouxa.onde[0], estado.trouxa.onde[1], estado.trouxa.onde[2])})
	return l
