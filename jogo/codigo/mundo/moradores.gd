class_name Moradores
extends Node3D
## Gente com nome, que conversa e vende, e gente de passagem. So existe quem esta perto.

const PERTO := 75.0
const PASSAGEM := 46.0
const MAX_PASSAGEM := 16
const MODELOS := ["morador1", "moradora1", "moradora2", "morador3", "morador2", "moradora4", "morador4"]

var estado: Estado
var mundo: Mundo
var jog: Jogador
var com_nome := {}                          ## nome -> Boneco
var _lugares := {}                          ## nome -> [posicao, giro, fica de pe onde foi posto?]
var _fora := {}                             ## quem saiu do lugar por causa de uma missao
var _passagem := {}                         ## indice -> {b, dados}
var _vez := 0.0
var _t := 0.0

func abrir(m: Mundo, e: Estado, j: Jogador) -> void:
	mundo = m
	estado = e
	jog = j
	for n: String in Gente.LISTA:
		var o := Gente.onde(n)
		_lugares[n] = [Vector3(o[0].x, 0, o[0].y), o[1]]

## Poe alguem no mundo por conta de uma missao. Devolve o corpo.
func por(nome: String, onde: Vector3, olhando: float) -> Boneco:
	tirar(nome)
	_fora.erase(nome)
	_lugares[nome] = [onde, olhando, true]
	return _criar(nome)

func tirar(nome: String) -> void:
	_fora[nome] = true
	if com_nome.has(nome):
		if is_instance_valid(com_nome[nome]):
			com_nome[nome].queue_free()
		com_nome.erase(nome)
	if not Gente.LISTA.has(nome):
		_lugares.erase(nome)

## Volta para o lugar de sempre.
func voltar(nome: String) -> void:
	tirar(nome)
	_fora.erase(nome)
	var o := Gente.onde(nome)
	_lugares[nome] = [Vector3(o[0].x, 0, o[0].y), o[1]]

func tem(nome: String) -> bool:
	return _lugares.has(nome) and not _fora.has(nome)

func onde_esta(nome: String) -> Vector3:
	if com_nome.has(nome):
		return com_nome[nome].global_position
	return _lugares[nome][0] if _lugares.has(nome) else jog.global_position

## Quem atende em cada vila: um mascate quando ela so esta acesa, gente de oficio quando volta a ser habitada.
func rever_vilas() -> void:
	for v: String in Gente.DAS_VILAS:
		var e := estado.vila(v)
		var mascate := "Mascate de " + v
		var oficio: String = Gente.DAS_VILAS[v][0]
		var p := Dados.povoado(v)
		var f := Vector3(p.praca[0] + cos(p.praca[2]) * -6.0, 0, p.praca[1] + sin(p.praca[2]) * 6.0)
		if e == Estado.ACESA and not _lugares.has(mascate):
			_fora.erase(mascate)
			_lugares[mascate] = [f, p.praca[2]]
		elif e == Estado.HABITADA and not _lugares.has(oficio):
			tirar(mascate)
			_fora.erase(oficio)
			_lugares[oficio] = [f, p.praca[2]]

func passo(dt: float) -> void:
	_t += dt
	_vez -= dt
	if _vez <= 0.0:
		_vez = 0.6
		_rever()
	var p := jog.global_position
	for n: String in com_nome:
		var b: Boneco = com_nome[n]
		var d := p - b.global_position
		var casa: float = _lugares[n][1]
		var quer := atan2(-d.x, -d.z) if d.length() < 5.0 and b.gesto != "sentar" else casa
		b.rotation.y = lerp_angle(b.rotation.y, quer, 1.0 - exp(-dt * 3.0))
	for i: int in _passagem:
		_andar(_passagem[i], dt)

func _rever() -> void:
	var p := jog.global_position
	for n: String in _lugares:
		var o: Vector3 = _lugares[n][0]
		var d := Vector2(o.x - p.x, o.z - p.z).length()
		if d < PERTO and not com_nome.has(n) and not _fora.has(n):
			_criar(n)
		elif d > PERTO * 1.3 and com_nome.has(n):
			com_nome[n].queue_free()
			com_nome.erase(n)
	for i: int in _passagem.keys():
		var w: Dictionary = _passagem[i]
		if w.b.global_position.distance_to(p) > PASSAGEM * 1.5 or not _habitado(w.casa):
			w.b.queue_free()
			_passagem.erase(i)
	if _passagem.size() >= MAX_PASSAGEM:
		return
	var l: Array = Dados.mundo.andantes
	for i in l.size():
		if _passagem.size() >= MAX_PASSAGEM:
			break
		if _passagem.has(i) or absf(l[i][0] - p.x) > PASSAGEM or absf(l[i][1] - p.z) > PASSAGEM:
			continue
		var casa := Vector2(l[i][0], l[i][1])
		if not _habitado(casa):
			continue
		var a: Array = l[i]
		var b := Boneco.new(MODELOS[(int(a[7]) + i) % MODELOS.size()])
		b.cores(_cor(a[8]), _cor(a[9]), Color(Boneco.PELES[i % 6]))
		add_child(b)
		_passagem[i] = {b = b, a = a, casa = casa}

func _criar(n: String) -> Boneco:
	var o: Vector3 = _lugares[n][0]
	var g := Gente.dados(n)
	var b := Boneco.new(g.modelo)
	b.cores(Color(g.cores[0]), Color(g.cores[1]), Color(Boneco.PELES[g.pele]))
	b.scale = Vector3.ONE * g.get("escala", 1.0)
	add_child(b)
	b.global_position = Vector3(o.x, mundo.altura(o.x, o.z) if o.y < 900.0 else o.y, o.z)
	b.rotation.y = _lugares[n][1]
	com_nome[n] = b
	if n in ["Um tropeiro dormindo", "Um Sem-Nome sentado", "A moça do poço"]:
		if n != "A moça do poço":
			b.tocar("sentar", true)
	else:
		_corpo(b)
	return b

func _habitado(p: Vector2) -> bool:
	for v: Dictionary in Dados.mundo.povoados:
		if Vector2(v.x, v.z).distance_to(p) < v.raio * 1.6:
			return v.t == "cidade" or estado.vila(v.n) == Estado.HABITADA
	return false

static func _cor(u: float) -> Color:
	var n := int(u)
	return Color8(n & 255, n >> 8 & 255, n >> 16 & 255)

## Vao e voltam num pedaco de rua. a: x, z, rumo, escala, semente, comprimento, velocidade
func _andar(w: Dictionary, _dt: float) -> void:
	var a: Array = w.a
	var b: Boneco = w.b
	var k := fposmod(_t * a[6] / a[5] + a[4], 2.0)
	var ida := k < 1.0
	var u: float = (k if ida else 2.0 - k) * a[5] - a[5] * 0.5
	var x: float = a[0] + sin(a[2]) * u
	var z: float = a[1] + cos(a[2]) * u
	b.global_position = Vector3(x, mundo.altura(x, z), z)
	b.rotation.y = a[2] + (PI if ida else 0.0)
	b.vel = Vector3(0, 0, -a[6])

func _corpo(b: Boneco) -> void:
	var s := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var f := CapsuleShape3D.new()
	f.radius = 0.3
	f.height = 1.7
	c.shape = f
	c.position.y = 0.85
	s.add_child(c)
	b.add_child(s)

func mais_perto(p: Vector3, longe := 2.6) -> String:
	var melhor := ""
	var m := longe
	for n: String in com_nome:
		var d: float = com_nome[n].global_position.distance_to(p)
		if d < m:
			m = d
			melhor = n
	return melhor
