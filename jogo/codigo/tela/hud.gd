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
var titulo: Font = Estilo.fonte_de_titulo()
var texto := SystemFont.new()
var forte := SystemFont.new()
var _atraso_vida := 1.0
var _avisos: Array = []                     ## {texto, menor, t, dura}
var _numeros: Array = []                    ## {onde, texto, cor, t, grande}
var _lugar := {texto = "", t = 99.0}
var _quieto := 0.0
var _clarao := 0.0
var letra := 1.0                            ## tamanho das falas e avisos, nas opcoes
var contagem: Callable                      ## texto de uma missao com tempo
var o_chefe: Criatura
var _ganhos: Array = []                     ## {texto, t}
var _falas: Array = []                      ## {quem, texto, t, dura}
var _lembrete := {texto = "", t = 99.0}
var _ja_lembrou := {}
var _nega := {texto = "", t = 99.0}
var _salvo := 99.0
var _preto := 0.0
var _vint := {v = -1, t = 99.0}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "sans-serif"])
	forte.font_names = texto.font_names
	forte.font_weight = 650

## `tema`: um aviso novo do mesmo assunto toma o lugar do que ainda esperava na fila.
func avisar(t: String, menor := "", dura := 3.6, tema := "") -> void:
	if tema:
		_avisos = _avisos.filter(func(a: Dictionary) -> bool: return a.tema != tema)
	while _avisos.size() > 2:
		_avisos.remove_at(1)
	_avisos.append({texto = t, menor = menor, t = 0.0, dura = dura, tema = tema})

func ganhou(nome: String, q: int) -> void:
	_ganhos.append({texto = nome + ("  +%d" % q if q > 0 else ""), t = 0.0})
	if _ganhos.size() > 6:
		_ganhos.pop_front()

## Fala curta de quem esta junto, sem parar o jogo.
func fala(quem: String, t: String) -> void:
	_falas.append({quem = quem, texto = t, t = 0.0, dura = 2.6 + t.length() * 0.055})

## Um lembrete de botao, uma vez so cada um.
func lembrar(t: String) -> void:
	if not _ja_lembrou.has(t):
		_ja_lembrou[t] = true
		_lembrete = {texto = t, t = 0.0}

func negar(t: String) -> void:
	_nega = {texto = t, t = 0.0}

func chefe(c: Criatura) -> void:
	o_chefe = c

func salvou() -> void:
	_salvo = 0.0

func escurecer() -> void:
	_preto = 1.0

func lugar(t: String) -> void:
	if t != _lugar.texto or _lugar.t > 60.0:
		_lugar = {texto = t, t = 0.0}

func numero(onde: Vector3, v: float, critico: bool) -> void:
	_numeros.append({onde = onde + Vector3(randf_range(-.25, .25), 1.7, 0), texto = str(roundi(v)), cor = OURO if critico else CREME, t = 0.0, grande = critico})

func _process(dt: float) -> void:
	_lugar.t += dt
	_lembrete.t += dt
	_nega.t += dt
	_salvo += dt
	_vint.t += dt
	_preto = maxf(0.0, _preto - dt * 0.9)
	if not _falas.is_empty():
		_falas[0].t += dt
		if _falas[0].t > _falas[0].dura:
			_falas.pop_front()
	if jogo and jogo.jog and jogo.jog.ficha.vintens != _vint.v:
		_vint = {v = jogo.jog.ficha.vintens, t = 0.0}
	_ganhos = _ganhos.filter(func(g: Dictionary) -> bool: return g.t < 4.0)
	for l in [_avisos, _numeros, _ganhos]:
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
	_revelados(t)
	_alvo(t)
	_missao(t)
	_do_canto(t)
	_textos(t)
	if _preto > 0.0:
		draw_rect(Rect2(Vector2.ZERO, t), Color(0, 0, 0, smoothstep(0.0, 0.5, _preto)))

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
	var ac := jogo.jog.acoes
	var n := Habilidades.vagas(f)
	var x := t.x * 0.5 - 40.0 - (n - 4) * 74
	var y := t.y - 104.0
	for i in n:
		var nome: String = f.acoes[i]
		var p := Vector2(x + i * 74, y)
		_casa(p, str(i + 1), "", not nome)
		if not nome:
			continue
		var pode := ac.porque_nao(nome) == ""
		_icone(p + Vector2(32, 36), nome, 1.0 if pode else 0.38)
		_recarga(p + Vector2(32, 32), ac.recargas.get(nome, 0.0), Habilidades.info(nome).recarga, 30.0)
		_escreve(texto, p + Vector2(32, 80), nome, 12, Color(CREME, .85 if pode else .45), HORIZONTAL_ALIGNMENT_CENTER, 74)
	var c := Vector2(x + n * 74 + 32, y + 32)
	draw_circle(c, 33, FUNDO)
	draw_arc(c, 33, 0, TAU, 40, Color(OURO, .85), 2.0, true)
	_icone(c + Vector2(0, 3), {"vaqueiro": "Laço", "mateiro": "Abafar", "acendedor": "Pavio"}.get(f.classe, ""), 1.0 if ac.recargas.get("Laço", 0.0) <= 0.0 else 0.38)
	_recarga(c, ac.recargas.get("Laço", 0.0), 8.0, 30.0)
	_escreve(forte, c + Vector2(0, -39), "F", 15, OURO, HORIZONTAL_ALIGNMENT_CENTER, 30)
	if f.classe == "acendedor":
		_escreve(forte, c + Vector2(26, 26), "%d/3" % Zonas.de("pavio").size(), 14, CREME, HORIZONTAL_ALIGNMENT_RIGHT, 40)
	var r := Vector2(x + (n + 1) * 74 + 30, y)
	_casa(r, "R", str(f.goles), f.goles == 0)
	var k := r + Vector2(32, 34)
	var cor := Color("#d8c49a", 1.0 if f.goles > 0 else 0.35)
	draw_circle(k + Vector2(0, 8), 12, cor)
	draw_circle(k + Vector2(0, -8), 7, cor)
	draw_rect(Rect2(k + Vector2(-2.5, -21), Vector2(5, 8)), cor)
	var m := jogo.jog.mochila
	var q: String = m.rapidos[jogo.jog.rapido % m.rapidos.size()]
	var qp := r + Vector2(74, 0)
	_casa(qp, "Q", str(m.quantos(q)) if q else "", not q or m.quantos(q) == 0)
	if q:
		_icone(qp + Vector2(32, 34), Tabelas.item(q).get("tipo", "preparo"), 1.0 if m.quantos(q) > 0 else 0.35)
		_escreve(texto, qp + Vector2(32, 80), q, 12, Color(CREME, .85), HORIZONTAL_ALIGNMENT_CENTER, 110)

func _recarga(c: Vector2, resta: float, total: float, r: float) -> void:
	if resta <= 0.0 or total <= 0.0:
		return
	var pts := PackedVector2Array([c])
	var k := clampf(resta / total, 0, 1)
	for i in 25:
		var a := -PI / 2 - TAU * k * i / 24.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	if k > 0.02:
		draw_colored_polygon(pts, Color(0, 0, 0, .55))
	_escreve(forte, c + Vector2(0, 7), str(ceili(resta)), 20, CREME, HORIZONTAL_ALIGNMENT_CENTER, 60)

## Desenhos simples, um por acao: se le pela forma, nao so pela cor.
func _icone(c: Vector2, nome: String, a: float) -> void:
	var o := Color(OURO, a)
	var w := Color(CREME, a)
	var v := Color("#e0693a", a)
	match nome:
		"Clarão":
			for i in 8:
				var d := Vector2.from_angle(i * PI / 4)
				draw_line(c + d * 9, c + d * 18, o, 3.0, true)
			draw_circle(c, 7, w)
		"Lâmina Acesa", "Ferro de Marcar":
			draw_line(c + Vector2(-12, 14), c + Vector2(12, -14), w, 4.0, true)
			draw_line(c + Vector2(-13, 6), c + Vector2(-4, 15), w, 3.0, true)
			_labareda(c + Vector2(13, -8), 9, v)
		"Revelar":
			draw_arc(c, 15, PI * 1.15, PI * 1.85, 16, w, 3.0, true)
			draw_arc(c + Vector2(0, -12), 15, PI * .15, PI * .85, 16, w, 3.0, true)
			draw_circle(c + Vector2(0, -6), 5, o)
		"Tição", "Estocada de Acender":
			draw_line(c + Vector2(-14, 12), c + Vector2(3, -2), w, 4.0, true)
			_labareda(c + Vector2(8, 2), 14, v)
		"Pirilampo", "Isca de Luz":
			draw_circle(c, 6, Color("#d9ff9a", a))
			draw_arc(c, 13, 0, TAU, 24, Color("#d9ff9a", a * .6), 2.0, true)
		"Rastilho", "Cordão de Luz":
			for i in 4:
				_labareda(c + Vector2(-15 + i * 10, 10), 11 + (i % 2) * 4, v)
		"Puxar a Chama":
			_labareda(c + Vector2(0, 12), 22, v)
			draw_arc(c, 18, 0, TAU, 28, o, 2.0, true)
		"Arapuca":
			draw_arc(c + Vector2(0, 6), 15, 0, TAU, 24, w, 2.5, true)
			for i in 6:
				var d := Vector2.from_angle(i * PI / 3)
				draw_line(c + Vector2(0, 6) + d * 15, c + Vector2(0, 6) + d * 7, o, 2.5, true)
		"Laço":
			draw_arc(c + Vector2(4, -5), 11, 0, TAU, 24, w, 3.0, true)
			draw_line(c + Vector2(-4, 3), c + Vector2(-15, 15), w, 3.0, true)
		"Abafar":
			draw_arc(c + Vector2(0, 6), 14, PI, TAU, 20, w, 4.0, true)
			draw_line(c + Vector2(-17, 8), c + Vector2(17, 8), w, 4.0, true)
			if jogo.jog.acoes.abafada:
				draw_arc(c, 24, 0, TAU, 30, o, 3.0, true)
		"Pavio":
			draw_line(c + Vector2(0, 17), c + Vector2(0, -3), w, 4.0, true)
			_labareda(c + Vector2(0, -2), 16, v)
		"Aboio", "Cantiga de Ninar", "Toada de Mutirão":
			draw_circle(c + Vector2(-6, 10), 5, w)
			draw_line(c + Vector2(-1, 10), c + Vector2(-1, -12), w, 2.5, true)
			draw_line(c + Vector2(-1, -12), c + Vector2(9, -7), w, 2.5, true)
			if jogo.jog.acoes.sustenta == nome:
				draw_arc(c, 24, 0, TAU, 30, o, 3.0, true)
		"Chá de Arnica", "Baga de Mamona", "preparo":
			draw_circle(c + Vector2(0, 6), 11, Color("#8fae5a", a))
			draw_rect(Rect2(c + Vector2(-4, -14), Vector2(8, 12)), w)
		"oleo":
			draw_circle(c + Vector2(0, 5), 12, o)
			draw_rect(Rect2(c + Vector2(-3, -15), Vector2(6, 11)), w)
		"comida":
			draw_arc(c, 14, 0, PI, 20, w, 5.0, true)
			draw_line(c + Vector2(-16, 0), c + Vector2(16, 0), w, 3.0, true)
		"engenho":
			draw_circle(c, 11, v)
			draw_line(c + Vector2(6, -9), c + Vector2(12, -17), w, 3.0, true)
		"":
			pass
		_:                                  # golpe de arma
			draw_line(c + Vector2(-14, 14), c + Vector2(13, -13), w, 4.0, true)
			draw_arc(c, 18, -PI * .75, 0.2, 20, o, 2.5, true)

func _labareda(p: Vector2, h: float, cor: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -h), p + Vector2(h * .34, -h * .35), p + Vector2(h * .22, 0), p + Vector2(-h * .22, 0), p + Vector2(-h * .34, -h * .35)]), cor)

func _casa(p: Vector2, tecla: String, quanto: String, vazia: bool) -> void:
	var r := Rect2(p, Vector2(64, 64))
	draw_rect(r, FUNDO)
	draw_rect(r, Color(0.93, 0.87, 0.74, 0.20 if vazia else 0.42), false, 1.5)
	_escreve(forte, p + Vector2(6, 17), tecla, 14, OURO)
	if quanto:
		_escreve(forte, p + Vector2(58, 58), quanto, 17, CREME, HORIZONTAL_ALIGNMENT_RIGHT, 40)

## Baus, coisas de missao e criaturas por perto, enquanto dura o Revelar ou com Ler o Chao.
func _revelados(_t: Vector2) -> void:
	var ac := jogo.jog.acoes
	var cam := jogo.camera.camera
	var eu := jogo.jog.global_position
	var ler := Habilidades.valor(jogo.jog.ficha, "Ler o Chão", [20.0, 35.0, 50.0]) if jogo.jog.em_combate <= 0.0 else 0.0
	var r := ac.alcance_de_revelar() if ac.revela > 0.0 else 0.0
	if maxf(r, ler) <= 0.0:
		return
	for x in jogo.achados.vivos:
		var d: float = x.no.global_position.distance_to(eu)
		if (d < r or x.tipo == "colheita" and d < ler) and not cam.is_position_behind(x.no.global_position):
			var s := _na_tela(x.no.global_position + Vector3.UP * .5)
			draw_arc(s, 12, 0, TAU, 20, Color(OURO, .8), 2.0, true)
			if d < 12.0:
				_escreve(texto, s + Vector2(0, 30), "Baú" if x.tipo == "bau" else x.itens.keys()[0] if not x.itens.is_empty() else "", 14, CREME, HORIZONTAL_ALIGNMENT_CENTER, 200)
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		var d := c.global_position.distance_to(eu)
		if not c.morta and (d < r or d < ler and Habilidades.grau(jogo.jog.ficha, "Ler o Chão") >= 3) and not cam.is_position_behind(c.global_position):
			draw_arc(_na_tela(c.global_position + Vector3.UP * c.altura * .5), 18, 0, TAU, 24, Color("#ff9a6a", .7), 2.0, true)

## Em cima, a esquerda: o nome do lugar por uns segundos; depois, a missao marcada.
func _missao(_t: Vector2) -> void:
	if _lugar.t < 5.0 or jogo.missoes.jogo == null:
		return
	var id := jogo.missoes.marcada()
	if not id:
		return
	var c := jogo.missoes.de(id)
	if c == null:
		return
	_escreve(titulo, Vector2(40, 60), c.lista()[id].nome, 22, Color(OURO, .95))
	var y := 84.0
	for l: String in _quebrar(c.agora(id), 17, 420.0):
		_escreve(texto, Vector2(40, y), l, 17, Color(CREME, .92))
		y += 22.0
	if contagem.is_valid():
		var q: String = contagem.call()
		if q:
			_escreve(titulo, Vector2(40, y + 14), q, 24, Color("#ff9a6a"))

func _quebrar(t: String, tam: int, larg: float) -> Array:
	var l := []
	for p in t.split("\n"):
		var linha := ""
		for w in p.split(" "):
			var nova := (linha + " " + w).strip_edges()
			if texto.get_string_size(nova, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg and linha:
				l.append(linha)
				linha = w
			else:
				linha = nova
		l.append(linha)
	return l

## Embaixo, a direita: arma e vintens quando mudam, o que se pegou, o estado do corpo.
func _do_canto(t: Vector2) -> void:
	var f := jogo.jog.ficha
	var x := t.x - 40.0
	var a := 1.0 - smoothstep(3.5, 4.5, _vint.t)
	if a > 0.0:
		_escreve(titulo, Vector2(x, t.y - 44), "%d vinténs" % f.vintens, 22, Color(OURO, a), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if f.arma().familia == "arco":
		var q := jogo.jog.flecha()
		_escreve(forte, Vector2(x, t.y - 76), "%s: %d" % [q, jogo.jog.mochila.quantos(q)] if q not in ["", "pelota"] else "Sem flechas" if q == "" else "Pelotas de barro", 16, CREME, HORIZONTAL_ALIGNMENT_RIGHT, 320)
	var y := t.y - 110.0
	for g: Dictionary in _ganhos:
		_escreve(forte, Vector2(x, y), g.texto, 18, Color(CREME, 1.0 - smoothstep(3.0, 4.0, g.t)), HORIZONTAL_ALIGNMENT_RIGHT, 420)
		y -= 26.0
	var est := []
	for e: String in jogo.jog.efeitos.ativos:
		est.append("%s %d s" % [{"Aberto": "Guarda aberta", "Calado": "Sem voz"}.get(e, e), ceili(jogo.jog.efeitos.ativos[e].resta)])
	if f.sumindo:
		est.append("Sumindo")
	if jogo.jog.acoes.lamina > 0.0:
		est.append("Lâmina Acesa %d s" % ceili(jogo.jog.acoes.lamina))
	if not f.comida.is_empty():
		est.append("%s %d min" % [f.comida.nome, ceili(f.comida.resta / 60.0)])
	if f.pontos_atributo + f.pontos_oficio > 0 and jogo.jog.em_combate <= 0.0:
		est.append("Pontos para distribuir junto a um fogo")
	for i in est.size():
		_escreve(forte, Vector2(40, t.y - 172 - i * 22), est[i], 15, Color("#ffcf8a"))
	if _salvo < 2.5:
		_escreve(texto, Vector2(x, 60), "Salvo", 16, Color(CREME, 1.0 - smoothstep(1.5, 2.5, _salvo)), HORIZONTAL_ALIGNMENT_RIGHT, 200)
	if f.arma().familia == "arco" and jogo.jog.alvo == null and jogo.jog.estado in [Jogador.ARCO, Jogador.LIVRE]:
		var c := t * .5
		draw_arc(c, 5.0 + 12.0 * (1.0 - clampf(jogo.jog._tensao / Jogador.TENSAO_CHEIA, 0, 1)) * float(jogo.jog.estado == Jogador.ARCO), 0, TAU, 20, Color(CREME, .85), 1.6, true)

func _bussola(t: Vector2) -> void:
	if jogo.jog.ficha.sumindo or jogo.fechado:
		return
	var meio := t.x * 0.5
	var w := 300.0
	var y := 54.0
	draw_line(Vector2(meio - w, y + 12), Vector2(meio + w, y + 12), Color(CREME, .55), 2.0)
	var g := jogo.camera.giro
	var pos := jogo.jog.global_position
	for par in [["N", 0.0], ["O", PI / 2], ["S", PI], ["L", -PI / 2]]:
		_marca(meio, w, y, g, par[1], par[0], 20 if par[0] == "N" else 16, Color(CREME, .95 if par[0] == "N" else .7))
	var ocupado: Array = []                 # nomes que ja tem lugar: a missao escolhe primeiro
	var marcas := jogo.marcas_da_bussola()
	marcas.reverse()
	for m: Dictionary in marcas:
		var d: Vector3 = m.onde - pos
		var q := angle_difference(g, atan2(-d.x, -d.z))
		if absf(q) > 1.0:
			continue
		var p := Vector2(meio - q / 1.0 * w, y)
		var a := 1.0 - smoothstep(0.75, 1.0, absf(q))
		if m.tipo == "fogo":
			draw_polygon([p + Vector2(0, -14), p + Vector2(6, -2), p + Vector2(3, 6), p + Vector2(-3, 6), p + Vector2(-6, -2)], [Color(OURO, a)])
		elif m.tipo in ["trouxa", "toco"]:
			draw_circle(p, 6, Color("#c9b38a", a))
		elif m.tipo == "missao":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -12), p + Vector2(8, -2), p + Vector2(0, 8), p + Vector2(-8, -2)]), Color(OURO, a))
		elif m.tipo == "marca":
			draw_circle(p, 6, Color("#e0533a", a))
		else:
			draw_polygon([p + Vector2(-8, 6), p + Vector2(-8, -2), p + Vector2(0, -9), p + Vector2(8, -2), p + Vector2(8, 6)], [Color(CREME, a)])
		var l := Vector2(d.x, d.z).length()
		if ocupado.any(func(o: float) -> bool: return absf(o - p.x) < 150.0):
			continue
		ocupado.append(p.x)
		_escreve(forte, p + Vector2(0, 32), m.nome + "  " + Estilo.distancia(l), 14, Color(CREME, a * .92), HORIZONTAL_ALIGNMENT_CENTER, 260)

func _marca(meio: float, w: float, y: float, giro: float, para: float, s: String, tam: int, cor: Color) -> void:
	var q := angle_difference(giro, para)
	if absf(q) < 1.0:
		_escreve(forte, Vector2(meio - q * w, y + 4), s, tam, Color(cor, cor.a * (1.0 - smoothstep(0.8, 1.0, absf(q)))), HORIZONTAL_ALIGNMENT_CENTER, 40)

func _alvo(t: Vector2) -> void:
	for c: Criatura in get_tree().get_nodes_in_group("criaturas"):
		if c.morta:
			continue
		var p := c.global_position + Vector3.UP * (c.altura + 0.3)
		var cam := jogo.camera.camera
		if cam.is_position_behind(p) or p.distance_to(cam.global_position) > 40.0:
			continue
		var s := _na_tela(p)
		if c.avisando() and c._golpe.forte:
			var k := c.aviso_em()
			draw_arc(s + Vector2(0, -26), 15, -PI / 2, -PI / 2 + TAU * k, 28, Color("#ff7a3c"), 4.0, true)
		elif c.estado == Criatura.DESCONFIADA:
			_escreve(titulo, s + Vector2(0, -14), "?", 30, OURO, HORIZONTAL_ALIGNMENT_CENTER, 40)
		if c != jogo.jog.alvo and c != o_chefe and c.vida < c.vida_max:
			_barra(s + Vector2(-34, -8), Vector2(68, 5), c.vida / c.vida_max, VIDA, 0.9)
	var a := jogo.jog.alvo
	if is_instance_valid(o_chefe) and not o_chefe.morta:
		var w := 760.0
		var y := t.y - 232.0
		_escreve(titulo, Vector2(t.x * .5, y - 12), o_chefe.dados.nome, 28, CREME, HORIZONTAL_ALIGNMENT_CENTER, 800)
		_barra(Vector2((t.x - w) * .5, y), Vector2(w, 14), o_chefe.vida / o_chefe.vida_max, VIDA, 1.0)
		_barra(Vector2((t.x - w) * .5, y + 20), Vector2(w, 5), o_chefe.postura / o_chefe.postura_max, OURO, 1.0)
	if is_instance_valid(a) and not a.morta and a != o_chefe:
		var x := t.x * 0.5
		_escreve(forte, Vector2(x, 128), "%s, nível %d" % [a.dados.nome, a.nivel], 18, CREME, HORIZONTAL_ALIGNMENT_CENTER, 500)
		_barra(Vector2(x - 170, 138), Vector2(340, 9), a.vida / a.vida_max, VIDA, 1.0)
		_barra(Vector2(x - 170, 153), Vector2(340, 4), a.postura / a.postura_max, OURO, 1.0)
	if is_instance_valid(a) and not a.morta:
		var m := _na_tela(a.global_position + Vector3.UP * minf(1.1, a.altura * .6))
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
		_escreve(titulo, Vector2(t.x * .5, t.y * .27), v.texto, int(34 * letra), Color(CREME, a), HORIZONTAL_ALIGNMENT_CENTER, 1500)
		_escreve(texto, Vector2(t.x * .5, t.y * .27 + 32 * letra), v.menor, int(20 * letra), Color(OURO, a), HORIZONTAL_ALIGNMENT_CENTER, 1500)
	if not _falas.is_empty():
		var v: Dictionary = _falas[0]
		var a := smoothstep(0.0, .25, v.t) * (1.0 - smoothstep(v.dura - .4, v.dura, v.t))
		_escreve(forte, Vector2(t.x * .5, t.y * .775), v.quem, int(17 * letra), Color(OURO, a), HORIZONTAL_ALIGNMENT_CENTER, 800)
		var y: float = t.y * .775 + 27 * letra
		for l: String in _quebrar(v.texto, int(22 * letra), 900.0):
			_escreve(texto, Vector2(t.x * .5, y), l, int(22 * letra), Color(CREME, a), HORIZONTAL_ALIGNMENT_CENTER, 1100)
			y += 28 * letra
	elif _lembrete.t < 7.0:
		_escreve(texto, Vector2(t.x * .5, t.y * .78), _lembrete.texto, int(20 * letra), Color("#ffe2a0", smoothstep(0.0, .4, _lembrete.t) * (1.0 - smoothstep(6.2, 7.0, _lembrete.t))), HORIZONTAL_ALIGNMENT_CENTER, 1300)
	if _nega.t < 1.8:
		_escreve(forte, Vector2(t.x * .5, t.y - 128), _nega.texto, 18, Color("#ffb59a", 1.0 - smoothstep(1.2, 1.8, _nega.t)), HORIZONTAL_ALIGNMENT_CENTER, 700)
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
