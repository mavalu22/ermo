class_name Titulo
extends Control
## A primeira tela: continuar, comecar, carregar, opcoes.

signal novo
signal carregar(nome: String)

var opcoes: Opcoes
var _v: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Estilo.tema()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	inicio()

func _limpa() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var f := ColorRect.new()
	f.color = Color("#0d0a09")
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var b := Brasa.new()
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(b)

## A chama da candeia, desenhada e viva, ao fundo.
class Brasa extends Control:
	var t := 0.0
	var luz := GradientTexture2D.new()
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var g := Gradient.new()
		g.set_color(0, Color(1.0, .58, .18, .50))
		g.add_point(.28, Color(.95, .42, .12, .22))
		g.add_point(.62, Color(.70, .24, .08, .06))
		g.set_color(g.get_point_count() - 1, Color(.4, .1, .05, 0))
		luz.gradient = g
		luz.width = 512
		luz.height = 512
		luz.fill = GradientTexture2D.FILL_RADIAL
		luz.fill_from = Vector2(.5, .5)
		luz.fill_to = Vector2(1, .5)
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()
	func _draw() -> void:
		var c := Vector2(size.x * .72, size.y * .56)
		var s := 1.0 + .05 * sin(t * 7.0) + .04 * sin(t * 11.3)
		var r := size.y * .78 * s
		draw_texture_rect(luz, Rect2(c + Vector2(-r, -r - 60), Vector2(r, r) * 2), false)
		for par in [[1.0, Color(1.0, .45, .10, .80)], [.66, Color(1.0, .70, .25, .90)], [.34, Color(1.0, .95, .78)]]:
			var h: float = 170.0 * par[0] * s
			var w: float = 46.0 * par[0]
			var p := PackedVector2Array()
			for i in 25:
				var a := i / 24.0
				p.append(c + Vector2(sin(a * PI) * w * (1.0 - a * .35) + sin(t * 5.0 + a * 4.0) * 5.0 * a * par[0], -a * h))
			for i in range(24, -1, -1):
				var a := i / 24.0
				p.append(c + Vector2(-sin(a * PI) * w * (1.0 - a * .35) + sin(t * 5.0 + a * 4.0) * 5.0 * a * par[0] - .5, -a * h))
			draw_colored_polygon(p, par[1])
		draw_rect(Rect2(c + Vector2(-3, -6), Vector2(6, 18)), Color("#2a1c12"))
		draw_rect(Rect2(c + Vector2(-34, 12), Vector2(68, 9)), Color("#b98a35"))
		draw_rect(Rect2(c + Vector2(-50, 21), Vector2(100, 44)), Color("#8a6526"))
		for i in 18:
			var f := fmod(t * .16 + i * .137, 1.0)
			draw_circle(c + Vector2(sin(i * 2.4 + t * .6) * 120.0 * f, -120.0 - f * 420.0), 2.2 * (1.0 - f), Color(1.0, .6, .2, .7 * (1.0 - f)))

func inicio() -> void:
	_limpa()
	_v = VBoxContainer.new()
	_v.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_v.position = Vector2(150, get_viewport_rect().size.y * .17)
	_v.custom_minimum_size.x = 460
	_v.add_theme_constant_override("separation", 10)
	add_child(_v)
	_v.add_child(Estilo.titulo("Ermo", 120))
	_v.add_child(Estilo.nota("Campos do Lume Velho", Estilo.OURO, 24))
	Telas._espaco(_v, 26)
	var l := Salvo.lista()
	if not l.is_empty():
		_v.add_child(Estilo.botao("Continuar", func() -> void: carregar.emit(l[0].nome)))
		_v.add_child(Estilo.nota(l[0].resumo))
	_v.add_child(Estilo.botao("Começar", func() -> void: novo.emit()))
	if l.size() > 1:
		_v.add_child(Estilo.botao("Carregar", _lista))
	_v.add_child(Estilo.botao("Opções", _opcoes))
	_v.add_child(Estilo.botao("Teclas", _teclas))
	_v.add_child(Estilo.botao("Sair", func() -> void: get_tree().quit()))

func _lista() -> void:
	_limpa()
	var v := Telas._cartao(self, 760)
	v.add_child(Estilo.titulo("Carregar", 34))
	for s: Dictionary in Salvo.lista():
		var d := Time.get_datetime_dict_from_unix_time(int(s.quando) + int(Time.get_time_zone_from_system().bias) * 60)
		v.add_child(Estilo.botao("%s  (%s, %02d/%02d às %02d:%02d)" % [s.resumo, "manual" if s.nome == "manual" else "automático", d.day, d.month, d.hour, d.minute], func() -> void: carregar.emit(s.nome)))
	v.add_child(Estilo.botao("Voltar", inicio))

func _opcoes() -> void:
	_limpa()
	Telas.opcoes(Telas._cartao(self, 900), opcoes, null, inicio)

func _teclas() -> void:
	_limpa()
	var v := Telas._cartao(self, 1000)
	v.add_child(Estilo.titulo("Teclas", 34))
	v.add_child(Estilo.nota(Telas.TECLAS, Estilo.CREME, 20))
	v.add_child(Estilo.botao("Voltar", inicio))

## Enquanto o mundo carrega.
func carregando() -> void:
	_limpa()
	var l := Estilo.titulo("Acendendo a candeia...", 34)
	l.position = Vector2(150, get_viewport_rect().size.y - 160)
	add_child(l)
