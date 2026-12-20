class_name Comando
extends RefCounted
## O que se quer fazer neste quadro. Vem do teclado, do controle ou de um teste.

var mover := Vector2.ZERO                   ## x para a direita, y para a frente
var correr := false
var abaixar := false
var bloquear := false
var pesado_segura := false
var pedidos := {}                           ## acao -> segundos que ainda vale: um toque adiantado nao se perde

const GUARDA := 0.28
const SEGURA := 0.38                        ## tempo de segurar um botao que tem duas funcoes
const DUAS := {"candeia": "abafar", "consumivel": "proximo"}   ## toque -> o que faz quem segura
var _ha := {}
const TECLAS := {
	frente = [KEY_W], tras = [KEY_S], esquerda = [KEY_A], direita = [KEY_D],
	esquivar = [KEY_SPACE], pular = [KEY_CTRL], abaixar = [KEY_X], interagir = [KEY_E], classe = [KEY_F],
	cabaca = [KEY_R], consumivel = [KEY_Q], avivar = [KEY_V], candeia = [KEY_C], montaria = [KEY_H], mapa = [KEY_M], mochila = [KEY_I], caderno = [KEY_J],
	acao1 = [KEY_1], acao2 = [KEY_2], acao3 = [KEY_3], acao4 = [KEY_4], acao5 = [KEY_5], acao6 = [KEY_6], menu = [KEY_ESCAPE],
}
const BOTOES := {
	leve = [MOUSE_BUTTON_LEFT, JOY_BUTTON_RIGHT_SHOULDER], bloquear = [MOUSE_BUTTON_RIGHT, JOY_BUTTON_LEFT_SHOULDER], travar = [MOUSE_BUTTON_MIDDLE, JOY_BUTTON_RIGHT_STICK],
	trocar = [MOUSE_BUTTON_WHEEL_DOWN, JOY_BUTTON_DPAD_RIGHT],
}
const CONTROLE := {esquivar = JOY_BUTTON_B, pular = JOY_BUTTON_A, interagir = JOY_BUTTON_X, classe = JOY_BUTTON_Y, cabaca = JOY_BUTTON_DPAD_UP, consumivel = JOY_BUTTON_DPAD_DOWN, candeia = JOY_BUTTON_DPAD_LEFT, menu = JOY_BUTTON_START, mapa = JOY_BUTTON_BACK}

## Registra as acoes no Godot, para poderem ser trocadas depois nas opcoes.
static func registrar() -> void:
	for a: String in TECLAS:
		_acao(a)
		for k: Key in TECLAS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	for a: String in BOTOES:
		_acao(a)
		var m := InputEventMouseButton.new()
		m.button_index = BOTOES[a][0]
		InputMap.action_add_event(a, m)
		_joy(a, BOTOES[a][1])
	for a: String in CONTROLE:
		_joy(a, CONTROLE[a])
	for par in [["frente", JOY_AXIS_LEFT_Y, -1.0], ["tras", JOY_AXIS_LEFT_Y, 1.0], ["esquerda", JOY_AXIS_LEFT_X, -1.0], ["direita", JOY_AXIS_LEFT_X, 1.0], ["olhar_esquerda", JOY_AXIS_RIGHT_X, -1.0], ["olhar_direita", JOY_AXIS_RIGHT_X, 1.0], ["olhar_cima", JOY_AXIS_RIGHT_Y, -1.0], ["olhar_baixo", JOY_AXIS_RIGHT_Y, 1.0], ["pesado", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["acoes", JOY_AXIS_TRIGGER_LEFT, 1.0]]:
		_acao(par[0])
		var e := InputEventJoypadMotion.new()
		e.axis = par[1]
		e.axis_value = par[2]
		InputMap.action_add_event(par[0], e)

static func _acao(a: String) -> void:
	if not InputMap.has_action(a):
		InputMap.add_action(a, 0.25)

static func _joy(a: String, b: JoyButton) -> void:
	_acao(a)
	var e := InputEventJoypadButton.new()
	e.button_index = b
	InputMap.action_add_event(a, e)

func ler(dt: float) -> void:
	mover = Input.get_vector("esquerda", "direita", "tras", "frente")
	correr = Input.is_action_pressed("esquivar")
	bloquear = Input.is_action_pressed("bloquear")
	if Input.is_action_just_pressed("abaixar"):
		abaixar = not abaixar
	var shift := Input.is_key_pressed(KEY_SHIFT)
	pesado_segura = Input.is_action_pressed("pesado") or (shift and Input.is_action_pressed("leve"))
	if Input.is_action_just_pressed("leve"):
		pedir("pesado" if shift else "leve")
	if Input.is_action_just_pressed("pesado"):
		pedir("pesado")
	for a: String in DUAS:
		if Input.is_action_just_pressed(a):
			_ha[a] = 0.0
		elif _ha.has(a) and Input.is_action_pressed(a):
			_ha[a] += dt
			if _ha[a] >= SEGURA:
				_ha[a] = -0.2 if a == "consumivel" else -INF
				pedir(DUAS[a])
		elif _ha.has(a):
			if _ha[a] >= 0.0 and _ha[a] < SEGURA:
				pedir(a)
			_ha.erase(a)
	for a: String in ["esquivar", "cabaca", "interagir", "travar", "trocar", "pular", "classe", "avivar", "montaria", "acao1", "acao2", "acao3", "acao4", "acao5", "acao6"]:
		if Input.is_action_just_pressed(a):
			pedir(a)
	passar(dt)

## Esquece tudo: um menu abriu.
func largar() -> void:
	mover = Vector2.ZERO
	correr = false
	bloquear = false
	pesado_segura = false
	pedidos.clear()
	_ha.clear()

func pedir(a: String) -> void:
	pedidos[a] = GUARDA

func passar(dt: float) -> void:
	for a: String in pedidos.keys():
		pedidos[a] -= dt
		if pedidos[a] < 0.0:
			pedidos.erase(a)

## Consome o pedido, se houver.
func quer(a: String) -> bool:
	return pedidos.erase(a)
