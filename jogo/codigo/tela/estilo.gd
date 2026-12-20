class_name Estilo
extends RefCounted
## A aparencia dos menus: madeira escura, papel e latao.

const CREME := Color("#f3e9d2")
const OURO := Color("#e8b54a")
const APAGADO := Color("#a89a82")
const PAINEL := Color(0.075, 0.058, 0.048, 0.95)
const LINHA := Color(0.93, 0.80, 0.52, 0.28)
static var _tema: Theme

static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "sans-serif"])
	t.default_font = f
	t.default_font_size = 19
	t.set_color("font_color", "Label", CREME)
	t.set_color("default_color", "RichTextLabel", CREME)
	for n in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = {"normal": Color(1, .9, .7, .045), "hover": Color(1, .85, .5, .16), "pressed": Color(1, .75, .3, .30), "disabled": Color(1, 1, 1, .02), "focus": Color(0, 0, 0, 0)}[n]
		s.set_corner_radius_all(3)
		s.content_margin_left = 14
		s.content_margin_right = 14
		s.content_margin_top = 7
		s.content_margin_bottom = 7
		if n == "focus":
			s.draw_center = false
			s.set_border_width_all(2)
			s.border_color = OURO
		t.set_stylebox(n, "Button", s)
	t.set_color("font_color", "Button", CREME)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", OURO)
	t.set_color("font_disabled_color", "Button", Color(APAGADO, .55))
	var p := StyleBoxFlat.new()
	p.bg_color = PAINEL
	p.border_color = LINHA
	p.set_border_width_all(1)
	p.set_corner_radius_all(4)
	p.set_content_margin_all(26)
	t.set_stylebox("panel", "PanelContainer", p)
	_tema = t
	return t

static var _letra: Font

## Com algarismos alinhados: nos antigos desta fonte, 110 parece IIO.
static func fonte_de_titulo() -> Font:
	if _letra == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Constantia", "Georgia", "serif"])
		f.font_weight = 600
		var v := FontVariation.new()
		v.base_font = f
		v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
		_letra = v
	return _letra

## Numero com virgula.
static func num(v: float, casas := 1) -> String:
	return String.num(v, casas).replace(".", ",")

static func distancia(m: float) -> String:
	return "%d m" % roundi(m) if m < 1000.0 else num(m / 1000.0) + " km"

static func titulo(texto: String, tam := 34) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fonte_de_titulo())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", CREME)
	return l

static func nota(texto: String, cor := APAGADO, tam := 17) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

## Uma linha so, que nao quebra.
static func etiqueta(texto: String, cor := APAGADO, tam := 17) -> Label:
	var l := nota(texto, cor, tam)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

static func botao(texto: String, quando: Callable, ligado := true) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not ligado
	b.pressed.connect(quando)
	return b
