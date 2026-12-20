class_name TelaDeMapa
extends Control
## O mapa comeca coberto e se abre com os Lumes. Arrasta, aproxima com a roda, marca com o botao direito.

var jogo: Jogo
var centro := Vector2.ZERO                  ## metros no meio da tela
var escala := 0.16                          ## pontos de tela por metro
var _mapa: Texture2D
var _veu: ImageTexture
var _arrasta := false
var _titulo: Font

func _ready() -> void:
	clip_contents = true
	_mapa = load("res://gerado/mundo/mapa.png")
	_titulo = Estilo.fonte_de_titulo()
	var p := jogo.jog.global_position
	centro = Vector2(p.x, p.z)
	_cobrir()

## O veu: 256 pontos de lado. Aberto onde ha Lume, regiao acesa, povoado visto e em volta do jogador.
func _cobrir() -> void:
	const N := 256
	var im := Image.create_empty(N, N, false, Image.FORMAT_LA8)
	var e := jogo.estado
	var abre: Array = []                    # x, z, raio
	for f in jogo.fogos.lista:
		if f.tipo == "lume_menor" and f.aceso:
			abre.append([f.onde.x, f.onde.z, 800.0])
	for v: Dictionary in Dados.mundo.povoados:
		if e.vistos.has(v.n) or v.n == "Candelária":
			abre.append([v.x, v.z, v.raio + 260.0])
	abre.append([jogo.jog.global_position.x, jogo.jog.global_position.z, 260.0])
	for j in N:
		for i in N:
			var x := (i + .5) / N * Dados.LADO - Dados.MEIO
			var z := (j + .5) / N * Dados.LADO - Dados.MEIO
			var a := 0.0 if e.grandes.has(Dados.regioes[Dados.indice(x, z)]) else 1.0
			for q: Array in abre:
				a = minf(a, smoothstep(q[2] * .8, q[2] * 1.15, Vector2(x - q[0], z - q[1]).length()))
			im.set_pixel(i, j, Color(.07, .07, .07, a * .93))
	_veu = ImageTexture.create_from_image(im)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_arrasta = e.pressed
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var antes: Vector2 = _metros(e.position)
			escala = clampf(escala * (1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.2), .05, 1.2)
			centro += antes - _metros(e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			var m := _metros(e.position)
			jogo.estado.marcas.erase("marca_x") if jogo.estado.marcas.has("marca_x") and Vector2(jogo.estado.marcas.marca_x, jogo.estado.marcas.marca_z).distance_to(m) < 14.0 / escala else jogo.estado.marcas.merge({marca_x = m.x, marca_z = m.y}, true)
		queue_redraw()
	elif e is InputEventMouseMotion and _arrasta:
		centro -= e.relative / escala
		queue_redraw()

func _tela(p: Vector2) -> Vector2:
	return (p - centro) * escala + size * .5

func _metros(p: Vector2) -> Vector2:
	return (p - size * .5) / escala + centro

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1b1714"))
	var r := Rect2(_tela(Vector2(-Dados.MEIO, -Dados.MEIO)), Vector2.ONE * Dados.LADO * escala)
	draw_texture_rect(_mapa, r, false)
	draw_texture_rect(_veu, r, false)
	var e := jogo.estado
	for i in Dados.mundo.lugares.size():
		var l: Array = Dados.mundo.lugares[i]
		if l[2] in ["ruina", "caverna", "acampamento", "marco"] and e.vistos.has("l%d" % i):
			var p := _tela(Vector2(l[0], l[1]))
			draw_circle(p, 5, Color("#2a211a"))
			draw_circle(p, 3.5, {"ruina": Color("#b9ab92"), "caverna": Color("#6d5a4a"), "acampamento": Color("#c8693c"), "marco": Color("#d9c27a")}[l[2]])
	for f in jogo.fogos.lista:
		if f.tipo in ["lume_menor", "grande_lume"] and (f.aceso or f.tipo == "grande_lume" or _visto(f.onde)):
			_chama(_tela(Vector2(f.onde.x, f.onde.z)), 11.0 if f.tipo == "lume_menor" else 18.0, f.aceso)
			if f.tipo == "grande_lume" and escala > .1:
				_nome(_tela(Vector2(f.onde.x, f.onde.z)) + Vector2(0, -24), f.nome, 16, Estilo.OURO if f.aceso else Estilo.APAGADO)
	for v: Dictionary in Dados.mundo.povoados:
		if not (e.vistos.has(v.n) or v.t == "cidade" or e.grandes.has(int(v.r))):
			continue
		var p := _tela(Vector2(v.x, v.z))
		var vivo: bool = v.t == "cidade" or e.vila(v.n) == Estado.HABITADA
		var t := 9.0 if v.t == "cidade" else 6.0
		draw_rect(Rect2(p - Vector2(t, t), Vector2(t, t) * 2), Color("#2a211a"))
		draw_rect(Rect2(p - Vector2(t - 2, t - 2), Vector2(t - 2, t - 2) * 2), Estilo.CREME if vivo else Estilo.OURO if e.vila(v.n) == Estado.ACESA else Color("#8b8274"))
		if escala > .09 or v.t == "cidade":
			_nome(p + Vector2(0, t + 20), v.n, 22 if v.t == "cidade" else 16, Estilo.CREME if vivo else Color("#b8ab94"))
	for f in jogo.fogos.lista:
		if not f.aceso and e.vistos.has("f%s" % str(f.id)):
			_chama(_tela(Vector2(f.onde.x, f.onde.z)), 10.0, false)
	for m: Dictionary in jogo.marcas_de_missao():
		var p := _tela(Vector2(m.onde.x, m.onde.z))
		draw_arc(p, 13, 0, TAU, 24, Estilo.OURO, 3.0, true)
		_nome(p + Vector2(0, -18), m.nome, 17, Estilo.OURO)
	if e.marcas.has("marca_x"):
		var m := Vector2(e.marcas.marca_x, e.marcas.marca_z)
		var rota := PackedVector2Array()
		for q in _rota(m):
			rota.append(_tela(q))
		draw_polyline(rota, Color(0.1, 0.06, 0.04, .7), 6.0, true)
		draw_polyline(rota, Color("#ff9d6a"), 2.5, true)
		draw_circle(_tela(m), 6, Color("#e0533a"))
		_nome(_tela(m) + Vector2(0, -12), _conta_da_ida(m), 16, Color("#ffb59a"))
	if not e.trouxa.is_empty():
		draw_circle(_tela(Vector2(e.trouxa.onde[0], e.trouxa.onde[2])), 6, Color("#c9b38a"))
	var g := jogo.jog.boneco.rotation.y
	var eu := _tela(Vector2(jogo.jog.global_position.x, jogo.jog.global_position.z))
	var f2 := Vector2(-sin(g), -cos(g))
	var l2 := Vector2(-f2.y, f2.x)
	draw_colored_polygon([eu + f2 * 15, eu - f2 * 9 + l2 * 9, eu - f2 * 4, eu - f2 * 9 - l2 * 9], Color("#2a211a"))
	draw_colored_polygon([eu + f2 * 12, eu - f2 * 6.5 + l2 * 6.5, eu - f2 * 2.5, eu - f2 * 6.5 - l2 * 6.5], Color("#ffd35c"))

func _visto(p: Vector3) -> bool:
	return Vector2(p.x - jogo.jog.global_position.x, p.z - jogo.jog.global_position.z).length() < 900.0 or Graus.lume_perto(Vector2(p.x, p.z), jogo.estado, 800.0)

func _chama(p: Vector2, t: float, acesa: bool) -> void:
	var c := PackedVector2Array([p + Vector2(0, -t), p + Vector2(t * .52, -t * .1), p + Vector2(t * .34, t * .55), p + Vector2(-t * .34, t * .55), p + Vector2(-t * .52, -t * .1)])
	draw_colored_polygon(c, Color("#ffb03a") if acesa else Color("#4b443c"))
	c.append(c[0])
	draw_polyline(c, Color("#2a211a") if acesa else Color("#b0a48e"), 1.5, true)

func _nome(p: Vector2, t: String, tam: int, cor: Color) -> void:
	var w := _titulo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string_outline(_titulo, p - Vector2(w * .5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color("#1b1714"))
	draw_string(_titulo, p - Vector2(w * .5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

## Pela estrada, se ela nao der volta demais; senao, direto.
func _rota(m: Vector2) -> PackedVector2Array:
	var de := Vector2(jogo.jog.global_position.x, jogo.jog.global_position.z)
	var l := Trilha.caminho(Vector3(de.x, 0, de.y), Vector3(m.x, 0, m.y))
	return l if Trilha.comprimento(l) < de.distance_to(m) * 1.8 + 250.0 else PackedVector2Array([de, m])

## O comprimento da ida e o oleo que ela pede, passo a passo pelos graus do caminho.
func _conta_da_ida(m: Vector2) -> String:
	var l := _rota(m)
	var d := Trilha.comprimento(l)
	var oleo := 0.0
	var n := clampi(int(d / 60.0), 1, 200)
	for i in n:
		oleo += Graus.OLEO_POR_MINUTO[Graus.em(_plano(Trilha.a_metros(l, d * (i + .5) / n)), jogo.estado)] / 60.0 * (d / n / Jogador.CORRER)
	return "%s, %d medidas de óleo" % [Estilo.distancia(d), ceili(oleo)]

static func _plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
