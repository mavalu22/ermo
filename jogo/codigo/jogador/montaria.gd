class_name Montaria
extends Node3D
## O burro: espera, vem quando chamam, leva nas costas e refuga na beira do Breu Grosso.

signal recusou                              ## parou na beira do escuro

const VELOCIDADE := 11.0
const ALFORJE := 80.0

var mundo: Mundo
var corpo := Bicho.new("burro")
var velocidade := VELOCIDADE
var assento := 0.44
var rumo := 0.0
var levando: Jogador
var refugou := false
var foge := 0.0                             ## segundos ate voltar depois de fugir
var _vem: Node3D
var _vez := 0.0

func _ready() -> void:
	corpo.cores(Color("#8b7b6b"), Color("#57493e"), Color("#cfc4b0"))
	add_child(corpo)

func subiram(j: Jogador) -> void:
	levando = j
	_vem = null
	refugou = false

func apearam(caindo: bool) -> void:
	var quem_caiu := levando
	levando = null
	if caindo:                              # foge, e so volta no proximo fogo; com o Apito, em 30 s
		foge = 30.0 if quem_caiu != null and quem_caiu.ficha.usa("Apito de Tropa") else INF

func chamar(quem: Node3D) -> void:
	_vem = quem

## Segue o jogador quadro a quadro enquanto leva.
func levar(j: Jogador, _dt: float) -> void:
	global_position = j.global_position
	rumo = j.boneco.rotation.y
	corpo.rotation.y = rumo
	corpo.vel = Vector3(0, 0, -Vector2(j.velocity.x, j.velocity.z).length())
	j.boneco.vel_da_sela = -corpo.vel.z

## A cada passo: olha adiante para ver se o escuro engrossa.
func olhar_adiante(estado: Estado, dt: float) -> void:
	_vez -= dt
	if levando == null or _vez > 0.0:
		return
	_vez = 0.2
	var quer := levando._direcao()
	var p := global_position + (quer.normalized() if quer.length() > 0.1 else levando.frente()) * 4.0
	var g := Graus.em(Vector2(p.x, p.z), estado)
	var limite := 4 if levando.ficha.classe == "vaqueiro" else 3
	var agora := g >= limite and Graus.em(Vector2(global_position.x, global_position.z), estado) < limite
	if agora and not refugou:
		recusou.emit()
	refugou = agora

func _physics_process(dt: float) -> void:
	if foge > 0.0:
		foge -= dt
		visible = false
		return
	visible = true
	if levando:
		return
	corpo.vel = Vector3.ZERO
	if is_instance_valid(_vem):
		var d := _vem.global_position - global_position
		d.y = 0
		if d.length() < 2.6:
			_vem = null
		else:
			if d.length() > 90.0:           # chega perto primeiro, fora da vista
				global_position = _vem.global_position - d.normalized() * 60.0
			rumo = lerp_angle(rumo, atan2(-d.x, -d.z), 1.0 - exp(-dt * 4.0))
			corpo.rotation.y = rumo
			var v := minf(VELOCIDADE, d.length() * 1.4)
			global_position += Vector3(-sin(rumo), 0, -cos(rumo)) * v * dt
			corpo.vel = Vector3(0, 0, -v)
	elif not corpo.gesto and randf() < 0.002:
		corpo.tocar("pastar")
	if mundo:
		global_position.y = mundo.altura(global_position.x, global_position.z)
