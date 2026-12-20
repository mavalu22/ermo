class_name Teclado
extends Node
## Joga o comeco so com teclas e cliques de verdade, desde a tela de titulo. Uso: --teclado (sem janela).

var principal: Node
var falhas := 0
var feitos := 0

func certo(nome: String, ok: bool, extra: Variant = "") -> void:
	feitos += 1
	falhas += int(not ok)
	print("%s %s %s" % ["  ok " if ok else "FALHA", nome, "" if ok else extra])

func _q(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _tecla(k: Key, segura := 2) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await _q(segura)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await _q(2)

func _mouse(b: MouseButton, segura := 2, onde := Vector2.ZERO) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.position = onde
	e.global_position = onde
	e.pressed = true
	Input.parse_input_event(e)
	await _q(segura)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await _q(2)

## Clica no botao que tem este texto, onde ele estiver na tela.
func _botao(raiz: Node, texto: String) -> bool:
	for b: Button in raiz.find_children("*", "Button", true, false):
		if b.text.contains(texto) and b.is_visible_in_tree() and not b.disabled:
			b.grab_focus()
			await _q(1)
			await _tecla(KEY_ENTER)
			return true
	return false

func comecar(p: Node) -> void:
	principal = p
	for s: Dictionary in Salvo.lista():        # nunca mexe no que a pessoa salvou
		if s.nome.begins_with("_"):
			Salvo.apagar(s.nome)
	await _q(10)
	certo("título na tela", principal.titulo != null)
	var tela: Rect2 = principal.titulo.get_viewport_rect()
	for b: Button in principal.titulo.find_children("*", "Button", true, false):
		certo("cabe na tela: " + b.text.left(20), tela.encloses(b.get_global_rect()), b.get_global_rect())
	certo("botão Opções", await _botao(principal.titulo, "Opções"))
	await _q(3)
	certo("volta das opções", await _botao(principal.titulo, "Voltar"))
	await _q(3)
	certo("botão Começar", await _botao(principal.titulo, "Começar"))
	await _q(40)
	var j: Jogo = principal.jogo
	certo("jogo aberto na cripta", j != null and j.fechado)
	if j == null:
		return _fim()
	j.conduz = true
	var jog := j.jog
	certo("começa de mãos vazias", jog.maos_vazias)
	var p0 := jog.global_position
	await _tecla(KEY_W, 30)
	certo("W anda", jog.global_position.distance_to(p0) > 1.0, jog.global_position.distance_to(p0))
	var g := j.camera.giro
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(200, 0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.parse_input_event(mm)
	await _q(3)
	certo("o mouse vira a câmera", absf(j.camera.giro - g) > 0.1 or DisplayServer.get_name() == "headless", j.camera.giro - g)
	var n: Vector3 = (j.missoes.cadernos[0] as Principais)._interior.nichos[1]
	jog.global_position = n + Vector3(0.5, 0.1, 0)
	await _q(20)
	certo("convite do arco", j.convite().contains("arco"), j.convite())
	await _tecla(KEY_E)
	await _q(3)
	certo("E abre a escolha", j.menu.visible and j.menu.aba == "Classe")
	certo("pega o arco", await _botao(j.menu, "Pegar"))
	await _q(10)
	jog = j.jog
	certo("virou Mateiro com o arco na mão", jog.ficha.classe == "mateiro" and not jog.maos_vazias and jog.ficha.arma().familia == "arco")
	await _tecla(KEY_ESCAPE)
	await _q(3)
	certo("Esc pausa", j.menu.visible and j.menu.aba == "Pausa" and get_tree().paused)
	await _tecla(KEY_ESCAPE)
	await _q(3)
	certo("Esc volta", not j.menu.visible and not get_tree().paused)
	for par: Array in [[KEY_I, "Mochila"], [KEY_M, "Mapa"], [KEY_J, "Caderno"]]:
		await _tecla(par[0])
		await _q(2)
		certo("tecla abre " + par[1], j.menu.visible and j.menu.aba == par[1], j.menu.aba)
		await _tecla(par[0])
		await _q(2)
		certo("e fecha", not j.menu.visible)
	var fl := jog.mochila.quantos("Flecha de Caça")
	await _mouse(MOUSE_BUTTON_LEFT, 3)
	await _q(80)
	certo("clique atira uma flecha", jog.mochila.quantos("Flecha de Caça") == fl - 1, jog.mochila.quantos("Flecha de Caça") - fl)
	var pos := jog.global_position
	await _tecla(KEY_SPACE, 3)
	await _q(30)
	certo("Espaço esquiva", jog.global_position.distance_to(pos) > 1.0, jog.global_position.distance_to(pos))
	await _tecla(KEY_F)
	await _q(3)
	certo("F abafa a candeia do Mateiro", jog.acoes.abafada)
	await _tecla(KEY_F)
	await _tecla(KEY_C)
	await _q(3)
	certo("C põe a candeia em punho", jog.acoes.em_punho)
	await _tecla(KEY_C, 40)
	certo("segurar C abafa", jog.acoes.abafada and not jog.acoes.em_punho, [jog.acoes.abafada, jog.acoes.em_punho])
	await _tecla(KEY_C, 40)
	var br := jog.ficha.brasa
	await _tecla(KEY_1)
	await _q(60)
	certo("1 faz o Clarão", jog.acoes.recargas.has("Clarão") and jog.ficha.brasa <= br)
	var rolar := InputEventMouseButton.new()
	rolar.button_index = MOUSE_BUTTON_WHEEL_DOWN
	rolar.pressed = true
	Input.parse_input_event(rolar)
	await _q(3)
	rolar = rolar.duplicate()
	rolar.pressed = false
	Input.parse_input_event(rolar)
	await _q(3)
	certo("a roda troca de arma", jog.ficha.arma().familia == "facao", jog.ficha.arma())
	jog.ficha.vida = 40
	await _tecla(KEY_R)
	await _q(110)
	certo("R bebe da cabaça", jog.ficha.vida > 80 and jog.ficha.goles == 2, [jog.ficha.vida, jog.ficha.goles])
	await _tecla(KEY_X)
	await _q(2)
	certo("X abaixa", jog.comando.abaixar)
	await _tecla(KEY_X)
	var y := jog.global_position.y
	await _tecla(KEY_CTRL, 2)
	await _q(8)
	certo("Ctrl pula", jog.global_position.y > y + 0.3, jog.global_position.y - y)
	await _q(40)
	await _tecla(KEY_ESCAPE)
	await _q(2)
	certo("sai para o título", await _botao(j.menu, "Sair para o título"))
	await _q(20)
	certo("título de novo", principal.titulo != null and principal.jogo == null)
	_fim()

func _fim() -> void:
	print("teclado: %d verificacoes, %d falhas" % [feitos, falhas])
	print("PRONTO" if falhas == 0 else "COM FALHAS")
	get_tree().quit(0 if falhas == 0 else 1)
