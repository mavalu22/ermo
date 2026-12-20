class_name Hud
extends Control
## O que aparece na tela durante o jogo. Tudo desenhado por codigo, na proporcao de 1920 x 1080.

const CREME := Color("#f3e9d2")
const OURO := Color("#e8b54a")
const FUNDO := Color(0.05, 0.04, 0.04, 0.62)
const VIDA := Color("#b23b2e")
const FOLEGO := Color("#86a844")
const BRASA := Color("#e98a34")

var jogo: Jogo
var titulo := SystemFont.new()
var texto := SystemFont.new()
var forte := SystemFont.new()
var _atraso_vida := 1.0
var _avisos: Array = []                     ## {texto, menor, t, dura}
var _numeros: Array = []                    ## {onde, texto, cor, t, grande}
var _lugar := {texto = "", t = 99.0}
var _quieto := 0.0
var _clarao := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	titulo.font_names = PackedStringArray(["Constantia", "Georgia", "serif"])
	titulo.font_weight = 600
	texto.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "sans-serif"])
	forte.font_names = texto.font_names
	forte.font_weight = 650

func avisar(t: String, menor := "", dura := 3.6) -> void:
	_avisos.append({texto = t, menor = menor, t = 0.0, dura = dura})

func lugar(t: String) -> void:
	if t != _lugar.texto or _lugar.t > 60.0:
		_lugar = {texto = t, t = 0.0}

func numero(onde: Vector3, v: float, critico: bool) -> void:
	_numeros.append({onde = onde + Vector3(randf_range(-.25, .25), 1.7, 0), texto = str(roundi(v)), cor = OURO if critico else CREME, t = 0.0, grande = critico})

func _process(dt: float) -> void:
	_lugar.t += dt
	for l in [_avisos, _numeros]:
		for a: Dictionary in l:
			a.t += dt
	if not _avisos.is_empty() and _avisos[0].t > _avisos[0].dura:
		_avisos.pop_front()
	elif _avisos.size() > 1:
		for i in range(1, _avisos.size()):
			_avisos[i].t = 0.0
	_numeros = _numeros.filter(func(n: Dictionary) -> bool: return n.t < 0.9)
	if jogo and jogo.jog:
		var v := jogo.jog.ficha.vida / jogo.jog.ficha.vida_max()
		_atraso_vida = v if v > _atraso_vida else move_toward(_atraso_vida, v, dt * 0.35)
		var f := jogo.jog.ficha
		var cheio := f.vida >= f.vida_max() and f.folego >= f.folego_max() and f.brasa >= f.brasa_max() and jogo.jog.em_combate <= 0.0
		_quieto = _quieto + dt if cheio else 0.0
	queue_redraw()

func _escreve(fonte: Font, p: Vector2, t: String, tam: int, cor: Color, alinha := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0) -> void:
	var q := p
	if alinha == HORIZONTAL_ALIGNMENT_CENTER:
		q.x -= larg * 0.5
	elif alinha == HORIZONTAL_ALIGNMENT_RIGHT:
		q.x -= larg
	draw_string_outline(fonte, q, t, alinha, larg, tam, 5, Color(0, 0, 0, 0.55 * cor.a))
	draw_string(fonte, q, t, alinha, larg, tam, cor)

func _barra(p: Vector2, tam: Vector2, v: float, cor: Color, a: float, atras := -1.0) -> void:
	draw_rect(Rect2(p - Vector2(2, 2), tam + Vector2(4, 4)), Color(0.05, 0.04, 0.04, 0.70 * a))
	if atras > v:
		draw_rect(Rect2(p, Vector2(tam.x * atras, tam.y)), Color(0.95, 0.85, 0.65, 0.55 * a))
	var w := tam.x * clampf(v, 0, 1)
	draw_rect(Rect2(p, Vector2(w, tam.y)), Color(cor, a))
	draw_rect(Rect2(p, Vector2(w, tam.y * 0.4)), Color(1, 1, 1, 0.14 * a))
	draw_rect(Rect2(p - Vector2(2, 2), tam + Vector2(4, 4)), Color(0.93, 0.87, 0.74, 0.30 * a), false, 1.0)

func _draw() -> void:
	if jogo == null or jogo.jog == null:
		return
	var t := size
	_esquecimento(t)
	_recursos(t)
	_candeia(t)
	_acoes(t)
	_bussola(t)
	_alvo(t)
	_textos(t)

func _esquecimento(t: Vector2) -> void:
	var e := jogo.jog.ficha.esquecimento / 100.0
	var ferido := clampf(1.0 - jogo.jog.ficha.vida / jogo.jog.ficha.vida_max() * 3.0, 0, 1)
	for par in [[e, Color(0.03, 0.02, 0.05)], [ferido * 0.7, Color(0.35, 0.02, 0.01)]]:
		if par[0] < 0.02:
			continue
		var b: float = t.y * 0.34
		var c0 := Color(par[1], 0.0)
		var c1 := Color(par[1], minf(par[0] * 1.1, 0.95))
		draw_polygon([Vector2.ZERO, Vector2(t.x, 0), Vector2(t.x - b, b), Vector2(b, b)], [c1, c1, c0, c0])
		draw_polygon([Vector2(0, t.y), t, t - Vector2(b, b), Vector2(b, t.y - b)], [c1, c1, c0, c0])
		draw_polygon([Vector2.ZERO, Vector2(b, b), Vector2(b, t.y - b), Vector2(0, t.y)], [c1, c0, c0, c1])
		draw_polygon([Vector2(t.x, 0), t, t - Vector2(b, b), Vector2(t.x - b, b)], [c1, c1, c0, c0])

func _recursos(t: Vector2) -> void:
	var f := jogo.jog.ficha
	var a := clampf(1.0 - (_quieto - 5.0), 0.0, 1.0)
	if a <= 0.0:
		return
	var x := 40.0
	_escreve(forte, Vector2(x, t.y - 142), "Vida", 17, Color(CREME, a))
	_escreve(forte, Vector2(x + 340, t.y - 142), "%d / %d" % [ceili(f.vida), roundi(f.vida_max())], 17, Color(CREME, a), HORIZONTAL_ALIGNMENT_RIGHT, 160)
	_barra(Vector2(x, t.y - 132), Vector2(340, 16), f.vida / f.vida_max(), VIDA, a, _atraso_vida)
	_escreve(forte, Vector2(x, t.y - 94), "Fôlego", 15, Color(CREME, a))
	_barra(Vector2(x, t.y - 86), Vector2(280, 11), f.folego / f.folego_max(), FOLEGO, a)
	_escreve(forte, Vector2(x, t.y - 52), "Brasa", 15, Color(CREME, a))
	_escreve(forte, Vector2(x + 280, t.y - 52), "%d / %d" % [int(f.brasa), roundi(f.brasa_max())], 15, Color(CREME, a), HORIZONTAL_ALIGNMENT_RIGHT, 160)
	_barra(Vector2(x, t.y - 44), Vector2(280, 11), f.brasa / f.brasa_max(), BRASA, a)

func _candeia(t: Vector2) -> void:
	var f := jogo.jog.ficha
	var g := jogo.breu.grau
	var c := Vector2(t.x * 0.295, t.y - 118)
	var q := f.oleo / f.reservatorio()
	var latao := Color("#b98a35")
	var viva := f.oleo > 0.0 or g == 0
	var pisca := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.011) if f.oleo < 20.0 and g > 0 else 1.0
	draw_circle(c + Vector2(0, 4), 46, Color(1.0, 0.6, 0.2, (0.13 if viva else 0.03) * pisca))
	draw_arc(c + Vector2(0, -40), 9, 0, TAU, 20, latao, 3.0, true)
	draw_polygon([c + Vector2(-13, -30), c + Vector2(13, -30), c + Vector2(25, -14), c + Vector2(-25, -14)], [latao])
	var vidro := Rect2(c + Vector2(-21, -14), Vector2(42, 44))
	draw_rect(vidro, Color(0.10, 0.07, 0.05, 0.85))
	draw_rect(Rect2(vidro.position + Vector2(0, 44 * (1 - q)), Vector2(42, 44 * q)), Color(0.93, 0.56, 0.18, 0.80))
	if viva:
		var h := 15.0 * pisca
		draw_polygon([c + Vector2(0, 8 - h * 1.5), c + Vector2(6, 8 - h * .4), c + Vector2(4, 8), c + Vector2(-4, 8), c + Vector2(-6, 8 - h * .4)], [Color(1.0, 0.93, 0.70)])
	draw_rect(vidro, latao, false, 3.0)
	draw_rect(Rect2(c + Vector2(-29, 30), Vector2(58, 8)), latao)
	_escreve(titulo, c + Vector2(0, 64), "%d medidas" % ceili(f.oleo), 22, CREME if f.oleo >= 20.0 or g == 0 else Color("#ff9a6a"), HORIZONTAL_ALIGNMENT_CENTER, 240)
	var nota: String = Graus.NOMES[g]
	if g > 0:
		var m: float = f.oleo / Graus.OLEO_POR_MINUTO[g]
		nota += ", %d min" % floori(m) if m >= 1.0 else ", %d s" % int(m * 60.0)
	_escreve(texto, c + Vector2(0, 86), nota, 16, OURO if g > 0 else Color("#cfe0a8"), HORIZONTAL_ALIGNMENT_CENTER, 240)

func _acoes(t: Vector2) -> void:
	var f := jogo.jog.ficha
	var x := t.x * 0.5 - 40.0
	var y := t.y - 104.0
	for i in 4:
		_casa(Vector2(x + i * 74, y), str(i + 1), "", false)
	draw_circle(Vector2(x + 4 * 74 + 32, y + 32), 33, FUNDO)
	draw_arc(Vector2(x + 4 * 74 + 32, y + 32), 33, 0, TAU, 40, Color(OURO, .85), 2.0, true)
	_escreve(forte, Vector2(x + 4 * 74 + 26, y + 14), "F", 15, OURO)
	var r := Vector2(x + 5 * 74 + 30, y)
	_casa(r, "R", str(f.goles), f.goles == 0)
	var c := r + Vector2(32, 34)
	var cor := Color("#d8c49a", 1.0 if f.goles > 0 else 0.35)
	draw_circle(c + Vector2(0, 8), 12, cor)
	draw_circle(c + Vector2(0, -8), 7, cor)
	draw_rect(Rect2(c + Vector2(-2.5, -21), Vector2(5, 8)), cor)

func _casa(p: Vector2, tecla: String, quanto: String, vazia: bool) -> void:
	var r := Rect2(p, Vector2(64, 64))
	draw_rect(r, FUNDO)
	draw_rect(r, Color(0.93, 0.87, 0.74, 0.20 if vazia else 0.42), false, 1.5)
	_escreve(forte, p + Vector2(6, 17), tecla, 14, OURO)
	if quanto:
		_escreve(forte, p + Vector2(58, 58), quanto, 17, CREME, HORIZONTAL_ALIGNMENT_RIGHT, 40)

func _bussola(t: Vector2) -> void:
	if jogo.jog.ficha.esquecimento >= 100.0:
		return
	var meio := t.x * 0.5
	var w := 300.0
	var y := 54.0
	draw_line(Vector2(meio - w, y + 12), Vector2(meio + w, y + 12), Color(CREME, .55), 2.0)
	var g := jogo.camera.giro
	var pos := jogo.jog.global_position
	for par in [["N", 0.0], ["O", PI / 2], ["S", PI], ["L", -PI / 2]]:
		_marca(meio, w, y, g, par[1], par[0], 20 if par[0] == "N" else 16, Color(CREME, .95 if par[0] == "N" else .7))
	for m: Dictionary in jogo.marcas_da_bussola():
		var d: Vector3 = m.onde - pos
		var q := angle_difference(g, atan2(-d.x, -d.z))
		if absf(q) > 1.0:
			continue
		var p := Vector2(meio - q / 1.0 * w, y)
		var a := 1.0 - smoothstep(0.75, 1.0, absf(q))
		if m.tipo == "fogo":
			draw_polygon([p + Vector2(0, -14), p + Vector2(6, -2), p + Vector2(3, 6), p + Vector2(-3, 6), p + Vector2(-6, -2)], [Color(OURO, a)])
		elif m.tipo == "trouxa":
			draw_circle(p, 6, Color("#c9b38a", a))
		else:
			draw_polygon([p + Vector2(-8, 6), p + Vector2(-8, -2), p + Vector2(0, -9), p + Vector2(8, -2), p + Vector2(8, 6)], [Color(CREME, a)])
		var l := Vector2(d.x, d.z).length()
		_escreve(forte, p + Vector2(0, 32), m.nome + ("  %d m" % roundi(l) if l < 1000 else "  %.1f km" % (l / 1000.0)), 14, Color(CREME, a * .92), HORIZONTAL_ALIGNMENT_CENTER, 260)

func _marca(meio: float, w: float, y: float, giro: float, para: float, s: String, tam: int, cor: Color) -> void:
	var q := angle_difference(giro, para)
	if absf(q) < 1.0:
		_escreve(forte, Vector2(meio - q * w, y + 4), s, tam, Color(cor, cor.a * (1.0 - smoothstep(0.8, 1.0, absf(q)))), HORIZONTAL_ALIGNMENT_CENTER, 40)

func _alvo(t: Vector2) -> void:
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c.morta:
			continue
		var p := c.global_position + Vector3.UP * 2.05
		var cam := jogo.camera.camera
		if cam.is_position_behind(p) or p.distance_to(cam.global_position) > 40.0:
			continue
		var s := _na_tela(p)
		if c.avisando() and c._golpe.forte:
			var k := clampf(c.boneco.momento() / Pose.GESTOS[c._golpe.gesto][1], 0, 1)
			draw_arc(s + Vector2(0, -26), 15, -PI / 2, -PI / 2 + TAU * k, 28, Color("#ff7a3c"), 4.0, true)
		elif c.estado == Criatura.DESCONFIADA:
			_escreve(titulo, s + Vector2(0, -14), "?", 30, OURO, HORIZONTAL_ALIGNMENT_CENTER, 40)
		if c != jogo.jog.alvo and c.vida < c.vida_max:
			_barra(s + Vector2(-34, -8), Vector2(68, 5), c.vida / c.vida_max, VIDA, 0.9)
	var a := jogo.jog.alvo
	if is_instance_valid(a) and not a.morta:
		var x := t.x * 0.5
		_escreve(forte, Vector2(x, 128), "%s, nível %d" % [a.dados.nome, a.nivel], 18, CREME, HORIZONTAL_ALIGNMENT_CENTER, 500)
		_barra(Vector2(x - 170, 138), Vector2(340, 9), a.vida / a.vida_max, VIDA, 1.0)
		_barra(Vector2(x - 170, 153), Vector2(340, 4), a.postura / a.postura_max, OURO, 1.0)
		var m := _na_tela(a.global_position + Vector3.UP * 1.1)
		draw_circle(m, 4.0, Color(CREME, .9))
		draw_arc(m, 9.0, 0, TAU, 24, Color(CREME, .6), 1.5, true)

func _na_tela(p: Vector3) -> Vector2:
	var v := jogo.camera.camera.unproject_position(p)
	var tela := get_viewport().get_visible_rect().size
	return v * size / tela

func _textos(t: Vector2) -> void:
	for n: Dictionary in _numeros:
		if jogo.camera.camera.is_position_behind(n.onde):
			continue
		var p: Vector2 = _na_tela(n.onde) + Vector2(0, -46.0 * n.t)
		_escreve(titulo, p, n.texto, 34 if n.grande else 24, Color(n.cor, 1.0 - smoothstep(.5, .9, n.t)), HORIZONTAL_ALIGNMENT_CENTER, 160)
	if _lugar.t < 5.0:
		var a := smoothstep(0.0, .6, _lugar.t) * (1.0 - smoothstep(4.0, 5.0, _lugar.t))
		_escreve(titulo, Vector2(40, 66), _lugar.texto, 36, Color(CREME, a))
	if not _avisos.is_empty():
		var v: Dictionary = _avisos[0]
		var a := smoothstep(0.0, .3, v.t) * (1.0 - smoothstep(v.dura - .6, v.dura, v.t))
		_escreve(titulo, Vector2(t.x * .5, t.y * .27), v.texto, 34, Color(CREME, a), HORIZONTAL_ALIGNMENT_CENTER, 1200)
		_escreve(texto, Vector2(t.x * .5, t.y * .27 + 32), v.menor, 20, Color(OURO, a), HORIZONTAL_ALIGNMENT_CENTER, 1200)
	var i := jogo.convite()
	if i:
		var w := texto.get_string_size(i, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var p := Vector2(t.x * .5 - w * .5, t.y * .70)
		draw_rect(Rect2(p + Vector2(-58, -28), Vector2(w + 78, 42)), FUNDO)
		draw_rect(Rect2(p + Vector2(-48, -20), Vector2(26, 26)), Color(CREME, .9))
		_escreve(forte, p + Vector2(-35, 1), "E", 18, Color("#2a211a"), HORIZONTAL_ALIGNMENT_CENTER, 26)
		_escreve(texto, p, i, 20, CREME)
	if jogo.jog.estado == Jogador.MORTO:
		draw_rect(Rect2(Vector2.ZERO, t), Color(0.02, 0.01, 0.02, clampf(jogo.tempo_morto * .55, 0, .88)))
		_escreve(titulo, t * .5, "A candeia baixou", 54, Color(CREME, clampf(jogo.tempo_morto - .8, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, 1200)
