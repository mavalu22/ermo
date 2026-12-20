class_name Breu
extends Node3D
## Liga o grau do lugar ao que se ve e ao que se gasta: ceu, nevoa, candeia, oleo e Esquecimento.

signal mudou_de_grau(de: int, para: int)
signal acabou_o_oleo

## quanto da cor do Breu entra em cada grau, e ate onde se enxerga (metros)
const PESO := [0.0, 0.55, 0.80, 0.92, 1.0]
const VISTA := [0.0, 230.0, 95.0, 40.0, 16.0]

var jog: Jogador
var mundo: Mundo
var estado: Estado
var grau := 0
var chovendo := false
var _nublado := 0.0
var parado := false                         ## conversando ou num menu: nao gasta
var forcado := -1                           ## grau de um lugar fechado, ou -1
var alcance := 12.0
var luz := OmniLight3D.new()
var _vez := 0.0
var _mistura := 0.0
var _vista := 9000.0
var _acabou := false
var _t := 0.0

func _ready() -> void:
	luz.light_color = Color("#ffb066")
	luz.omni_attenuation = 1.1
	luz.shadow_enabled = true
	luz.shadow_caster_mask = 0xFFFFF & ~2          # o corpo do jogador nao faz sombra na propria luz
	luz.light_energy = 0.0
	add_child(luz)

func passo(dt: float) -> void:
	_t += dt
	if forcado < 0:
		estado.passar(dt)
	var f := jog.ficha
	_vez -= dt
	if _vez <= 0.0:
		_vez = 0.25
		var g := forcado if forcado >= 0 else Graus.em(Vector2(jog.global_position.x, jog.global_position.z), estado)
		if g != grau:
			var antes := grau
			grau = g
			mudou_de_grau.emit(antes, g)
	var abriga := Zonas.abrigo(jog.global_position)
	jog.na_luz = grau == 0 or abriga
	var antes_do_oleo := f.oleo
	if not abriga and forcado < 0 and not parado:
		Graus.cobrar(f, grau, dt * gasto, _economia(), jog.acoes.em_punho)
	f.fumaca = maxf(0.0, f.fumaca - (antes_do_oleo - f.oleo))
	if f.oleo <= 0.0 and grau > 0 and not _acabou:
		_acabou = true
		acabou_o_oleo.emit()
	elif f.oleo > 0.0:
		_acabou = false
	var ate := Graus.alcance(f, grau, jog.acoes.em_punho, jog.acoes.abafada)
	if chovendo and forcado < 0 and f.pecas_do("Lida de Roça") < 2:
		ate = maxf(minf(ate, 2.0), ate - 2.0)
	alcance = lerpf(alcance, ate, 1.0 - exp(-dt * 4.0))
	jog.alcance_agora = alcance
	_candeia(dt)
	_ceu(dt)
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		c.na_candeia = c.global_position.distance_to(jog.global_position) < alcance

static var gasto := 1.0                     ## muda com a dificuldade
static var brilho := 1.0                    ## ajuste da tela, nas opcoes: muda a imagem, nao a regra

## Tudo o que poupa oleo se soma. Montado gasta metade a mais, salvo o Vaqueiro.
func _economia() -> float:
	var f := jog.ficha
	var e := 0.0
	if Graus.na_estrada(Vector2(jog.global_position.x, jog.global_position.z)):
		e += f.comeu("oleo_estrada")
	if jog.acoes.abafada and f.classe == "mateiro":
		e += 0.5
	if jog.feitio("Bordão de Estrada") and jog.em_combate <= 0.0 and grau in [1, 2]:
		e += 0.10
	if f.pecas_do("Lida de Roça") >= 4 and grau == 1 and jog.em_combate <= 0.0 and Vector2(jog.velocity.x, jog.velocity.z).length() > 5.0:
		e += 0.15
	if jog.montado() and f.classe != "vaqueiro":
		e -= 0.5
	return e

func _candeia(dt: float) -> void:
	var escuro := maxf(_mistura, mundo.ceu.atual.noite)
	var mao := jog.boneco.na_mao("mao_e") if jog.acoes.em_punho else null
	var p := jog.global_position + Vector3(0, 1.05, 0) - jog.boneco.global_basis.x * 0.42 - jog.boneco.global_basis.z * 0.10
	if mao:
		p = mao.global_position + Vector3(0, 0.25, 0)
	luz.global_position = luz.global_position.lerp(p, 1.0 - exp(-dt * 20.0)) if luz.global_position.distance_to(p) < 3.0 else p
	luz.omni_range = alcance * 1.25
	var fraca := jog.ficha.oleo < 20.0 and grau > 0
	var treme := 1.0 + 0.05 * sin(_t * 11.0) + 0.04 * sin(_t * 23.7) - (0.22 * maxf(0.0, sin(_t * 5.3) * sin(_t * 17.0)) if fraca else 0.0)
	luz.light_energy = 3.4 * smoothstep(0.02, 0.5, escuro) * treme * (0.35 if jog.ficha.oleo <= 0.0 and grau > 0 else 1.0)
	luz.visible = luz.light_energy > 0.02

func _ceu(dt: float) -> void:
	var c := mundo.ceu
	_mistura = lerpf(_mistura, PESO[grau], 1.0 - exp(-dt * 1.6))
	var hora := c.da_hora(estado.hora)
	var b := c.escuridao(estado.noite())
	var alvo := c.misturar(hora, b, _mistura)
	_nublado = move_toward(_nublado, 1.0 if chovendo else 0.0, dt * 0.25)
	if _nublado > 0.0:                      # ceu fechado: menos sol, menos cor, menos distancia
		alvo.expo *= lerpf(1.0, 0.66, _nublado)
		alvo.cor_sol = (alvo.cor_sol as Color).lerp((alvo.amb as Color) * 1.3, _nublado * 0.80)
		for k: String in ["horiz", "alto"]:
			if alvo.has(k):
				var q: Color = alvo[k]
				alvo[k] = q.lerp(Color(0.40, 0.43, 0.47) * maxf(q.get_luminance() * 1.6, 0.03), _nublado * 0.85)
	_vista = lerpf(_vista, VISTA[grau] if grau > 0 else lerpf(1.0 / hora.nevoa, 900.0, _nublado), 1.0 - exp(-dt * 1.2))
	alvo.nevoa = 1.0 / maxf(_vista, 4.0) if _mistura > 0.02 or _nublado > 0.0 else hora.nevoa
	alvo.cor = lerpf(1.0, 0.38, _mistura) * lerpf(1.0, 0.72, _nublado)
	if _mistura > 0.02:
		alvo.expo *= lerpf(1.0, brilho, _mistura)
	c.por(alvo)
