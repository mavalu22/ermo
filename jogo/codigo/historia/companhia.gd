class_name Companhia
extends Node3D
## Gente ou gado que anda atras do jogador, seguindo a luz da candeia.

signal perdeu_se                            ## ficou para tras no escuro

var jogo: Jogo
var boneco: Boneco
var nome := ""
var vel := 5.6
var perto := 2.6
var pela_luz := false                       ## gado: so segue se a candeia estiver acesa e descoberta
var alcance := 400.0
var parado := false
var destino := Vector3.INF                  ## quando ha destino, caminha ate ele em vez de seguir
var vida := 100.0
var _rumo := 0.0
var _v := 0.0
var _sem_luz := 0.0
var _lado := randf_range(-1.0, 1.0)

func _init(j: Jogo, b: Boneco, n := "") -> void:
	jogo = j
	boneco = b
	nome = n
	add_child(b)

func segue() -> bool:
	if parado:
		return false
	if not pela_luz:
		return true
	var d := jogo.jog.global_position.distance_to(global_position)
	return d < alcance and not jogo.jog.acoes.abafada and (jogo.jog.ficha.oleo > 0.0 or jogo.breu.grau == 0)

func passo(dt: float) -> void:
	var alvo := destino if destino != Vector3.INF else jogo.jog.global_position
	if destino == Vector3.INF and not pela_luz:   # ao lado, para nao tampar a camera
		alvo += jogo.camera.direita() * -2.3 - jogo.camera.frente() * 0.4
	var d := alvo - global_position
	d.y = 0
	var quer := 0.0
	if destino != Vector3.INF and d.length() > 0.6 or destino == Vector3.INF and segue() and d.length() > (perto if pela_luz else 0.8):
		quer = minf(vel, maxf(1.2, (d.length() - perto * 0.6) * 1.6))
		var dir := d.normalized() + d.normalized().cross(Vector3.UP) * _lado * clampf(d.length() * 0.05, 0.0, 0.35)
		_rumo = lerp_angle(_rumo, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * 5.0))
	if pela_luz and destino == Vector3.INF and not segue():
		_sem_luz += dt
		if _sem_luz > 4.0:
			_sem_luz = -INF
			perdeu_se.emit()
	elif _sem_luz > 0.0:
		_sem_luz = 0.0
	_v = move_toward(_v, quer, dt * 9.0)
	global_position += Vector3(-sin(_rumo), 0, -cos(_rumo)) * _v * dt
	if destino == Vector3.INF and d.length() > 70.0 and not pela_luz:      # nunca fica perdido de vez
		global_position = jogo.jog.global_position - jogo.jog.frente() * 6.0
	global_position.y = jogo.mundo.altura(global_position.x, global_position.z) if global_position.y < 900.0 else global_position.y
	boneco.rotation.y = _rumo
	boneco.vel = Vector3(0, 0, -_v)
